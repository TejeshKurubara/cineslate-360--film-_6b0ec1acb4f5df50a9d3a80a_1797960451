/**
 * @description Permanent bulk-safe crew double-booking prevention service for Assignment__c.
 *
 * Security rationale for `without sharing` + `WITH SYSTEM_MODE`:
 * - Internal trigger validation service only (no user-facing @AuraEnabled endpoints).
 * - Must detect cross-production crew overlaps even when Private Production sharing hides
 *   another production's Assignment__c from the acting user (including System.runAs contexts).
 * - Queries only Crew_Member__c, Start_Time__c, and End_Time__c and emits a generic error
 *   message so confidential Production or Shoot Day details are never disclosed.
 *
 * Concurrency handling:
 * - Acquires FOR UPDATE row locks on affected Crew_Member__c parent records before running
 *   the bounded overlap SOQL query so overlapping save transactions serialize.
 */
public without sharing class AssignmentService {
    private class TimeWindow {
        Datetime startTime;
        Datetime endTime;

        TimeWindow(Datetime startDt, Datetime endDt) {
            this.startTime = startDt;
            this.endTime = endDt;
        }

        Boolean overlaps(Datetime otherStart, Datetime otherEnd) {
            return this.startTime < otherEnd && this.endTime > otherStart;
        }
    }

    /**
     * @description Validates Assignment__c scheduling windows and prevents crew double-booking
     *              across persisted DB rows, same-transaction inserts/updates, cross-production
     *              schedules, and overnight shifts, while allowing back-to-back shifts and
     *              non-blocking statuses (Cancelled, No-Show).
     * @param assignments Candidate Assignment__c records (Trigger.new).
     * @param oldMap Previous Assignment__c state map (Trigger.oldMap or null on insert).
     */
    public static void validateAssignments(List<Assignment__c> assignments, Map<Id, Assignment__c> oldMap) {
        if (assignments == null || assignments.isEmpty()) {
            return;
        }

        List<Integer> changedCandidateIndices = new List<Integer>();
        List<Assignment__c> activeUnchangedSiblings = new List<Assignment__c>();
        Set<Id> crewIdsToCheck = new Set<Id>();
        Datetime minStart = null;
        Datetime maxEnd = null;

        for (Integer idx = 0; idx < assignments.size(); idx++) {
            Assignment__c asn = assignments[idx];
            if (asn == null) {
                continue;
            }

            // Reject invalid DateTime spans immediately so malformed intervals never pollute clash checks.
            if (asn.Start_Time__c != null && asn.End_Time__c != null && asn.End_Time__c <= asn.Start_Time__c) {
                asn.End_Time__c.addError(CineSlateConstants.ERR_ASN_END_BEFORE_START);
                continue;
            }

            if (
                asn.Crew_Member__c == null ||
                asn.Start_Time__c == null ||
                asn.End_Time__c == null ||
                !CineSlateConstants.isAssignmentBlocking(asn.Status__c)
            ) {
                continue;
            }

            Assignment__c oldAsn = (oldMap == null || asn.Id == null) ? null : oldMap.get(asn.Id);
            Boolean schedulingChanged =
                oldAsn == null ||
                oldAsn.Crew_Member__c != asn.Crew_Member__c ||
                oldAsn.Start_Time__c != asn.Start_Time__c ||
                oldAsn.End_Time__c != asn.End_Time__c ||
                oldAsn.Status__c != asn.Status__c;

            if (!schedulingChanged) {
                activeUnchangedSiblings.add(asn);
                continue;
            }

            changedCandidateIndices.add(idx);
            crewIdsToCheck.add(asn.Crew_Member__c);
            if (minStart == null || asn.Start_Time__c < minStart) {
                minStart = asn.Start_Time__c;
            }
            if (maxEnd == null || asn.End_Time__c > maxEnd) {
                maxEnd = asn.End_Time__c;
            }
        }

        if (changedCandidateIndices.isEmpty()) {
            return;
        }

        Set<Id> triggerRecordIds = (oldMap == null) ? new Set<Id>() : oldMap.keySet();

        // Lock parent Crew_Member__c records first to serialize concurrent scheduling transactions per crew.
        List<Crew_Member__c> lockedCrew = [
            SELECT Id
            FROM Crew_Member__c
            WHERE Id IN :crewIdsToCheck
            WITH SYSTEM_MODE
            FOR UPDATE
        ];
        if (lockedCrew.isEmpty()) {
            return;
        }

        Map<Id, List<TimeWindow>> existingByCrew = queryBoundedExistingWindows(
            crewIdsToCheck,
            triggerRecordIds,
            minStart,
            maxEnd
        );

        Map<Id, List<TimeWindow>> batchByCrew = seedUnchangedBatchWindows(
            activeUnchangedSiblings,
            crewIdsToCheck
        );

        for (Integer idx : changedCandidateIndices) {
            Assignment__c candidate = assignments[idx];
            if (
                hasSortedOverlap(existingByCrew.get(candidate.Crew_Member__c), candidate.Start_Time__c, candidate.End_Time__c) ||
                hasAnyOverlap(batchByCrew.get(candidate.Crew_Member__c), candidate.Start_Time__c, candidate.End_Time__c)
            ) {
                candidate.addError(CineSlateConstants.ERR_CREW_DOUBLE_BOOKED);
                continue;
            }
            addWindow(batchByCrew, candidate.Crew_Member__c, candidate.Start_Time__c, candidate.End_Time__c);
        }
    }

    private static Map<Id, List<TimeWindow>> queryBoundedExistingWindows(
        Set<Id> crewIds,
        Set<Id> excludeIds,
        Datetime minStart,
        Datetime maxEnd
    ) {
        Map<Id, List<TimeWindow>> windowsByCrew = new Map<Id, List<TimeWindow>>();
        for (Assignment__c existingAsn : [
            SELECT Id, Crew_Member__c, Start_Time__c, End_Time__c
            FROM Assignment__c
            WHERE Crew_Member__c IN :crewIds
              AND Status__c NOT IN :CineSlateConstants.NON_BLOCKING_ASSIGNMENT_STATUSES
              AND Id NOT IN :excludeIds
              AND Start_Time__c != null
              AND End_Time__c != null
              AND Start_Time__c < :maxEnd
              AND End_Time__c > :minStart
            WITH SYSTEM_MODE
            ORDER BY Start_Time__c ASC
        ]) {
            addWindow(
                windowsByCrew,
                existingAsn.Crew_Member__c,
                existingAsn.Start_Time__c,
                existingAsn.End_Time__c
            );
        }
        return windowsByCrew;
    }

    private static Map<Id, List<TimeWindow>> seedUnchangedBatchWindows(
        List<Assignment__c> unchangedSiblings,
        Set<Id> relevantCrewIds
    ) {
        Map<Id, List<TimeWindow>> windowsByCrew = new Map<Id, List<TimeWindow>>();
        for (Assignment__c sibling : unchangedSiblings) {
            if (relevantCrewIds.contains(sibling.Crew_Member__c)) {
                addWindow(windowsByCrew, sibling.Crew_Member__c, sibling.Start_Time__c, sibling.End_Time__c);
            }
        }
        return windowsByCrew;
    }

    private static void addWindow(
        Map<Id, List<TimeWindow>> windowsByCrew,
        Id crewId,
        Datetime startDt,
        Datetime endDt
    ) {
        if (!windowsByCrew.containsKey(crewId)) {
            windowsByCrew.put(crewId, new List<TimeWindow>());
        }
        windowsByCrew.get(crewId).add(new TimeWindow(startDt, endDt));
    }

    private static Boolean hasSortedOverlap(List<TimeWindow> sortedWindows, Datetime startDt, Datetime endDt) {
        if (sortedWindows == null || sortedWindows.isEmpty()) {
            return false;
        }
        for (TimeWindow w : sortedWindows) {
            if (w.startTime >= endDt) {
                break;
            }
            if (w.overlaps(startDt, endDt)) {
                return true;
            }
        }
        return false;
    }

    private static Boolean hasAnyOverlap(List<TimeWindow> windows, Datetime startDt, Datetime endDt) {
        if (windows == null || windows.isEmpty()) {
            return false;
        }
        for (TimeWindow w : windows) {
            if (w.overlaps(startDt, endDt)) {
                return true;
            }
        }
        return false;
    }
}
