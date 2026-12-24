/**
 * @description Bulk-safe invocable email dispatcher supporting Deliverable #4
 *              (CineSlate_Assignment_Late_Call_Sheet_Email Flow).
 *
 * Design guarantees:
 * - Processes bulk Assignment__c batches (up to 200+ rows) in one consolidated SOQL/DML cycle
 *   without causing duplicate Shoot_Day__c updates or hitting per-record email invocation limits.
 * - Targets ONLY upcoming Scheduled Shoot Days whose initial -24h email already dispatched
 *   (Call_Sheet_Email_Sent__c = true and Start_Time__c > NOW()).
 * - Excludes Cancelled/No-Show assignments, inactive crew, blank/invalid/.invalid/.example emails,
 *   duplicates across split shifts, and recipients already recorded in the Shoot Day's
 *   'CineSlate Call Sheet Email Ledger' Task so prior crew never receive duplicate call sheets.
 * - Dispatches via BCC only so crew email addresses remain private.
 * - Zero edits required to Milestone 3 AssignmentTrigger / AssignmentService validation.
 */
public with sharing class CallSheetEmailDispatcher {
    public static final String LEDGER_TASK_SUBJECT = 'CineSlate Call Sheet Email Ledger';
    @TestVisible
    private static final Integer MAX_BCC_PER_MESSAGE = 25;

    @TestVisible
    private static Set<String> testAllowlistEmails = null;
    @TestVisible
    private static Boolean forceDryRunInTest = false;
    @TestVisible
    private static Integer lastTestEmailBatchCount = 0;

    public class Request {
        @InvocableVariable(
            label='Assignment Id'
            description='Assignment__c record Id triggering late call-sheet evaluation.'
            required=true
        )
        public Id assignmentId;

        @InvocableVariable(
            label='Dry Run Only'
            description='When true, evaluates eligible delta recipients without invoking Messaging.sendEmail.'
            required=false
        )
        public Boolean dryRunOnly;
    }

    public class Result {
        @InvocableVariable(label='Shoot Day Id')
        public Id shootDayId;

        @InvocableVariable(label='Newly Notified Count')
        public Integer newlyNotifiedCount;

        @InvocableVariable(label='Skipped Previously Notified Count')
        public Integer skippedPreviouslyNotifiedCount;

        @InvocableVariable(label='Excluded Count')
        public Integer excludedCount;

        @InvocableVariable(label='Status Message')
        public String statusMessage;

        @InvocableVariable(label='Eligible Recipient Emails')
        public List<String> eligibleEmails;

        public Result() {
            this.newlyNotifiedCount = 0;
            this.skippedPreviouslyNotifiedCount = 0;
            this.excludedCount = 0;
            this.eligibleEmails = new List<String>();
            this.statusMessage = 'Skipped';
        }
    }

    @InvocableMethod(
        label='Dispatch Late Call-Sheet Emails'
        description='Evaluates newly eligible Assignment__c rows for already-emailed upcoming Scheduled Shoot Days and dispatches private BCC emails only to recipients absent from the Shoot Day ledger.'
    )
    public static List<Result> dispatchLateCallSheets(List<Request> requests) {
        List<Result> results = new List<Result>();
        if (requests == null || requests.isEmpty()) {
            return results;
        }

        Boolean globalDryRun = (Test.isRunningTest() && forceDryRunInTest);
        Set<Id> assignmentIds = new Set<Id>();
        for (Request req : requests) {
            results.add(new Result());
            if (req == null) {
                continue;
            }
            if (req.dryRunOnly == true) {
                globalDryRun = true;
            }
            if (req.assignmentId != null) {
                assignmentIds.add(req.assignmentId);
            }
        }

        if (assignmentIds.isEmpty()) {
            return results;
        }

        Map<Id, Assignment__c> queriedAssignments = new Map<Id, Assignment__c>([
            SELECT
                Id,
                Status__c,
                Shoot_Day__c,
                Crew_Member__c,
                Crew_Member__r.Active__c,
                Crew_Member__r.Email__c,
                Crew_Member__r.Email_Normalized__c,
                Shoot_Day__r.Id,
                Shoot_Day__r.Name,
                Shoot_Day__r.Day_Number__c,
                Shoot_Day__r.Shoot_Date__c,
                Shoot_Day__r.Start_Time__c,
                Shoot_Day__r.End_Time__c,
                Shoot_Day__r.Status__c,
                Shoot_Day__r.Unit_Type__c,
                Shoot_Day__r.Scene_Numbers__c,
                Shoot_Day__r.Weather_Backup_Plan__c,
                Shoot_Day__r.Shoot_Notes__c,
                Shoot_Day__r.Call_Sheet_Email_Sent__c,
                Shoot_Day__r.Call_Sheet_Email_Recipient_Count__c,
                Shoot_Day__r.Production__c,
                Shoot_Day__r.Production__r.Name,
                Shoot_Day__r.Primary_Location__c,
                Shoot_Day__r.Primary_Location__r.Name
            FROM Assignment__c
            WHERE Id IN :assignmentIds
            WITH SYSTEM_MODE
        ]);

        Set<Id> candidateShootDayIds = new Set<Id>();
        Datetime nowDt = System.now();
        for (Assignment__c asn : queriedAssignments.values()) {
            if (isShootDayLateDispatchEligible(asn.Shoot_Day__r, nowDt)) {
                candidateShootDayIds.add(asn.Shoot_Day__c);
            }
        }

        if (candidateShootDayIds.isEmpty()) {
            for (Integer i = 0; i < requests.size(); i++) {
                Request req = requests[i];
                if (req != null && req.assignmentId != null && queriedAssignments.containsKey(req.assignmentId)) {
                    Assignment__c asn = queriedAssignments.get(req.assignmentId);
                    results[i].shootDayId = asn.Shoot_Day__c;
                    results[i].excludedCount = 1;
                    results[i].statusMessage = 'Skipped - Shoot Day not an upcoming already-dispatched Scheduled shoot';
                }
            }
            return results;
        }

        Map<Id, Task> ledgerByShootDay = loadLatestLedgerTasks(candidateShootDayIds);
        Map<Id, Set<String>> existingSentByShootDay = new Map<Id, Set<String>>();
        for (Id sdId : candidateShootDayIds) {
            Set<String> parsed = parseLedgerEmails(
                ledgerByShootDay.containsKey(sdId) ? ledgerByShootDay.get(sdId).Description : null
            );
            existingSentByShootDay.put(sdId, parsed);
        }

        Map<Id, List<String>> deltaEmailsByShootDay = new Map<Id, List<String>>();
        Map<Id, Set<String>> seenBatchEmailsByShootDay = new Map<Id, Set<String>>();
        Map<Id, Shoot_Day__c> shootDayMap = new Map<Id, Shoot_Day__c>();
        Map<Id, Integer> reqStatusMap = new Map<Id, Integer>(); // 1=eligible, 2=alreadySentOrDup, 3=excluded

        for (Id asnId : assignmentIds) {
            Assignment__c asn = queriedAssignments.get(asnId);
            if (asn == null || !candidateShootDayIds.contains(asn.Shoot_Day__c)) {
                reqStatusMap.put(asnId, 3);
                continue;
            }
            shootDayMap.put(asn.Shoot_Day__c, asn.Shoot_Day__r);

            if (!isAssignmentAndCrewEligible(asn)) {
                reqStatusMap.put(asnId, 3);
                continue;
            }

            String candidateEmail = normalizeCandidateEmail(
                asn.Crew_Member__r.Email_Normalized__c,
                asn.Crew_Member__r.Email__c
            );
            if (!isDeliverableEmail(candidateEmail)) {
                reqStatusMap.put(asnId, 3);
                continue;
            }

            if (testAllowlistEmails != null && !testAllowlistEmails.contains(candidateEmail)) {
                reqStatusMap.put(asnId, 3);
                continue;
            }

            Set<String> alreadyNotified = existingSentByShootDay.get(asn.Shoot_Day__c);
            if (!seenBatchEmailsByShootDay.containsKey(asn.Shoot_Day__c)) {
                seenBatchEmailsByShootDay.put(asn.Shoot_Day__c, new Set<String>());
                deltaEmailsByShootDay.put(asn.Shoot_Day__c, new List<String>());
            }
            Set<String> batchSeen = seenBatchEmailsByShootDay.get(asn.Shoot_Day__c);

            if (alreadyNotified.contains(candidateEmail) || batchSeen.contains(candidateEmail)) {
                reqStatusMap.put(asnId, 2);
                continue;
            }

            batchSeen.add(candidateEmail);
            deltaEmailsByShootDay.get(asn.Shoot_Day__c).add(candidateEmail);
            reqStatusMap.put(asnId, 1);
        }

        Map<Id, List<String>> sentByShootDay = new Map<Id, List<String>>();
        Map<Id, String> errorByShootDay = new Map<Id, String>();

        if (!globalDryRun) {
            executeChunkedBccEmails(shootDayMap, deltaEmailsByShootDay, sentByShootDay, errorByShootDay);
            persistLedgerAndShootDayUpdates(
                shootDayMap,
                ledgerByShootDay,
                existingSentByShootDay,
                sentByShootDay,
                errorByShootDay
            );
        } else {
            for (Id sdId : deltaEmailsByShootDay.keySet()) {
                sentByShootDay.put(sdId, deltaEmailsByShootDay.get(sdId));
            }
        }

        for (Integer i = 0; i < requests.size(); i++) {
            Request req = requests[i];
            if (req == null || req.assignmentId == null || !queriedAssignments.containsKey(req.assignmentId)) {
                continue;
            }
            Assignment__c asn = queriedAssignments.get(req.assignmentId);
            Result res = results[i];
            res.shootDayId = asn.Shoot_Day__c;

            Integer outcomeCode = reqStatusMap.containsKey(asn.Id) ? reqStatusMap.get(asn.Id) : 3;
            List<String> sdSent = sentByShootDay.get(asn.Shoot_Day__c);
            if (sdSent != null) {
                res.eligibleEmails = new List<String>(sdSent);
            }

            if (outcomeCode == 1) {
                if (errorByShootDay.containsKey(asn.Shoot_Day__c)) {
                    res.newlyNotifiedCount = (sdSent != null) ? sdSent.size() : 0;
                    res.statusMessage = (globalDryRun ? 'Dry-Run' : 'Partial/Failed: ' + errorByShootDay.get(asn.Shoot_Day__c));
                } else {
                    res.newlyNotifiedCount = (sdSent != null) ? sdSent.size() : 0;
                    res.statusMessage = globalDryRun
                        ? 'Dry-Run Eligible (' + res.newlyNotifiedCount + ' new crew identified)'
                        : 'Sent (' + res.newlyNotifiedCount + ' late crew via BCC)';
                }
            } else if (outcomeCode == 2) {
                res.skippedPreviouslyNotifiedCount = 1;
                res.statusMessage = 'Skipped - Recipient already notified or deduplicated';
            } else {
                res.excludedCount = 1;
                res.statusMessage = 'Skipped - Cancelled/No-Show, inactive crew, or non-deliverable email';
            }
        }

        return results;
    }

    private static Boolean isShootDayLateDispatchEligible(Shoot_Day__c sd, Datetime nowDt) {
        return sd != null &&
            sd.Status__c == 'Scheduled' &&
            sd.Call_Sheet_Email_Sent__c == true &&
            sd.Start_Time__c != null &&
            sd.Start_Time__c > nowDt;
    }

    private static Boolean isAssignmentAndCrewEligible(Assignment__c asn) {
        return asn.Status__c != 'Cancelled' &&
            asn.Status__c != 'No-Show' &&
            asn.Crew_Member__c != null &&
            asn.Crew_Member__r.Active__c == true &&
            String.isNotBlank(asn.Crew_Member__r.Email__c);
    }

    @TestVisible
    private static String normalizeCandidateEmail(String normalizedField, String rawEmail) {
        String raw = String.isNotBlank(normalizedField) ? normalizedField : rawEmail;
        return String.isBlank(raw) ? '' : raw.trim().toLowerCase();
    }

    @TestVisible
    private static Boolean isDeliverableEmail(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        return email.contains('@') &&
            email.contains('.') &&
            !email.contains(' ') &&
            !email.contains('.invalid') &&
            !email.contains('.example') &&
            !email.contains('@example.');
    }

    private static Map<Id, Task> loadLatestLedgerTasks(Set<Id> shootDayIds) {
        Map<Id, Task> result = new Map<Id, Task>();
        for (Task t : [
            SELECT Id, WhatId, Description
            FROM Task
            WHERE WhatId IN :shootDayIds AND Subject = :LEDGER_TASK_SUBJECT
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
        ]) {
            if (!result.containsKey(t.WhatId)) {
                result.put(t.WhatId, t);
            }
        }
        return result;
    }

    private static Set<String> parseLedgerEmails(String descriptionText) {
        Set<String> tokens = new Set<String>();
        if (String.isBlank(descriptionText)) {
            return tokens;
        }
        for (String part : descriptionText.split(';')) {
            String trimmed = String.isBlank(part) ? '' : part.trim().toLowerCase();
            if (String.isNotBlank(trimmed)) {
                tokens.add(trimmed);
            }
        }
        return tokens;
    }

    private static void executeChunkedBccEmails(
        Map<Id, Shoot_Day__c> shootDayMap,
        Map<Id, List<String>> deltaEmailsByShootDay,
        Map<Id, List<String>> sentByShootDay,
        Map<Id, String> errorByShootDay
    ) {
        List<Messaging.SingleEmailMessage> messages = new List<Messaging.SingleEmailMessage>();
        List<Id> messageShootDayIds = new List<Id>();
        List<List<String>> messageChunks = new List<List<String>>();

        for (Id sdId : deltaEmailsByShootDay.keySet()) {
            List<String> recipients = deltaEmailsByShootDay.get(sdId);
            if (recipients == null || recipients.isEmpty()) {
                continue;
            }
            Shoot_Day__c sd = shootDayMap.get(sdId);
            String subjectLine = 'Call Sheet Update (Late Assignment): ' + sd.Name + ' on ' + String.valueOf(sd.Shoot_Date__c);
            String bodyText = buildEmailBody(sd);

            for (Integer idx = 0; idx < recipients.size(); idx += MAX_BCC_PER_MESSAGE) {
                Integer endIdx = Math.min(idx + MAX_BCC_PER_MESSAGE, recipients.size());
                List<String> chunk = new List<String>();
                for (Integer j = idx; j < endIdx; j++) {
                    chunk.add(recipients[j]);
                }
                Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
                msg.setBccAddresses(chunk);
                msg.setSubject(subjectLine);
                msg.setPlainTextBody(bodyText);
                msg.setSaveAsActivity(false);
                messages.add(msg);
                messageShootDayIds.add(sdId);
                messageChunks.add(chunk);
            }
        }

        if (messages.isEmpty()) {
            return;
        }

        if (Test.isRunningTest()) {
            lastTestEmailBatchCount = messages.size();
        }

        List<Messaging.SendEmailResult> sendResults = Messaging.sendEmail(messages, false);
        for (Integer i = 0; i < sendResults.size(); i++) {
            Id sdId = messageShootDayIds[i];
            Messaging.SendEmailResult sr = sendResults[i];
            if (sr.isSuccess()) {
                if (!sentByShootDay.containsKey(sdId)) {
                    sentByShootDay.put(sdId, new List<String>());
                }
                sentByShootDay.get(sdId).addAll(messageChunks[i]);
            } else {
                String errMsg = (sr.getErrors() != null && !sr.getErrors().isEmpty())
                    ? sr.getErrors()[0].getMessage()
                    : 'Unknown sendEmail failure';
                errorByShootDay.put(sdId, errMsg);
            }
        }
    }

    private static void persistLedgerAndShootDayUpdates(
        Map<Id, Shoot_Day__c> shootDayMap,
        Map<Id, Task> ledgerByShootDay,
        Map<Id, Set<String>> existingSentByShootDay,
        Map<Id, List<String>> sentByShootDay,
        Map<Id, String> errorByShootDay
    ) {
        List<Task> tasksToUpsert = new List<Task>();
        List<Shoot_Day__c> shootDaysToUpdate = new List<Shoot_Day__c>();
        Datetime sentTimestamp = System.now();

        Set<Id> affectedIds = new Set<Id>();
        affectedIds.addAll(sentByShootDay.keySet());
        affectedIds.addAll(errorByShootDay.keySet());

        for (Id sdId : affectedIds) {
            List<String> newlySent = sentByShootDay.get(sdId);
            Integer addedCount = (newlySent != null) ? newlySent.size() : 0;

            if (addedCount > 0) {
                Task existingTask = ledgerByShootDay.get(sdId);
                String combinedLedger = buildUpdatedLedger(
                    existingTask != null ? existingTask.Description : '',
                    existingSentByShootDay.get(sdId),
                    newlySent
                );
                if (existingTask != null) {
                    existingTask.Description = combinedLedger;
                    tasksToUpsert.add(existingTask);
                } else {
                    tasksToUpsert.add(
                        new Task(
                            WhatId = sdId,
                            Subject = LEDGER_TASK_SUBJECT,
                            Status = 'Completed',
                            Description = combinedLedger
                        )
                    );
                }
            }

            Shoot_Day__c sd = shootDayMap.get(sdId);
            Decimal priorCount = (sd.Call_Sheet_Email_Recipient_Count__c != null)
                ? sd.Call_Sheet_Email_Recipient_Count__c
                : 0;
            Decimal updatedCount = priorCount + addedCount;

            String statusNote;
            if (errorByShootDay.containsKey(sdId)) {
                statusNote = (addedCount > 0 || priorCount > 0)
                    ? ('Partial Dispatch (' + Integer.valueOf(updatedCount) + ' sent via BCC; error: ' + errorByShootDay.get(sdId) + ')').left(255)
                    : ('Failed: ' + errorByShootDay.get(sdId)).left(255);
            } else {
                statusNote = ('Sent (' + Integer.valueOf(updatedCount) + ' crew recipients via BCC; +' + addedCount + ' late addition)')
                    .left(255);
            }

            shootDaysToUpdate.add(
                new Shoot_Day__c(
                    Id = sdId,
                    Call_Sheet_Email_Sent__c = true,
                    Call_Sheet_Email_Sent_At__c = sentTimestamp,
                    Call_Sheet_Email_Recipient_Count__c = updatedCount,
                    Call_Sheet_Email_Status__c = statusNote
                )
            );
        }

        if (!tasksToUpsert.isEmpty()) {
            Database.upsert(tasksToUpsert, AccessLevel.SYSTEM_MODE);
        }
        if (!shootDaysToUpdate.isEmpty()) {
            Database.update(shootDaysToUpdate, AccessLevel.SYSTEM_MODE);
        }
    }

    private static String buildUpdatedLedger(String existingDesc, Set<String> alreadyNotified, List<String> newlySent) {
        String baseDesc = String.isBlank(existingDesc) ? '' : existingDesc;
        List<String> tokens = new List<String>();
        for (String email : newlySent) {
            if (alreadyNotified == null || !alreadyNotified.contains(email)) {
                tokens.add(';' + email + ';');
            }
        }
        String combined = baseDesc + String.join(tokens, '');
        return combined.length() > 32000 ? combined.left(32000) : combined;
    }

    private static String buildEmailBody(Shoot_Day__c sd) {
        String prodName = (sd.Production__r != null && String.isNotBlank(sd.Production__r.Name))
            ? sd.Production__r.Name
            : 'TBD';
        String locName = (sd.Primary_Location__r != null && String.isNotBlank(sd.Primary_Location__r.Name))
            ? sd.Primary_Location__r.Name
            : 'TBD';
        String baseUrl = URL.getOrgDomainUrl().toExternalForm();
        return 'Hello,\n\n' +
            'CineSlate 360 — Call Sheet Notification (New / Updated Shoot Assignment)\n\n' +
            'You have been assigned to an upcoming scheduled Shoot Day.\n\n' +
            'Production: ' + prodName + '\n' +
            'Shoot Day: ' + sd.Name + ' (Day #' + String.valueOf(sd.Day_Number__c) + ')\n' +
            'Shoot Date: ' + String.valueOf(sd.Shoot_Date__c) + '\n' +
            'Call Time (Org TZ - America/Los_Angeles): ' + String.valueOf(sd.Start_Time__c) + '\n' +
            'Expected End Time (Org TZ - America/Los_Angeles): ' + String.valueOf(sd.End_Time__c) + '\n' +
            'Shoot Location: ' + locName + '\n' +
            'Unit Type: ' + (String.isNotBlank(sd.Unit_Type__c) ? sd.Unit_Type__c : 'Main Unit') + '\n' +
            'Scenes Scheduled: ' + (String.isNotBlank(sd.Scene_Numbers__c) ? sd.Scene_Numbers__c : 'TBD') + '\n' +
            'Weather Backup Plan: ' + (String.isNotBlank(sd.Weather_Backup_Plan__c) ? sd.Weather_Backup_Plan__c : 'N/A') + '\n' +
            'Shoot Instructions / Call Sheet Notes: ' + (String.isNotBlank(sd.Shoot_Notes__c) ? sd.Shoot_Notes__c : 'N/A') + '\n\n' +
            'View Shoot Day Details in Salesforce:\n' + baseUrl + '/' + sd.Id + '\n\n' +
            'Regards,\nCineSlate 360 Production Command Center';
    }
}
