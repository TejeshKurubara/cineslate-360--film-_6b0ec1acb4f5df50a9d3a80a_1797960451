/**
 * @description Bulk-safe domain validation service for Shoot_Day__c scheduling invariants.
 *              Enforces parent Production date bounds (supporting boundary dates) and valid
 *              DateTime windows (supporting overnight shoots), while preserving M2 flows.
 */
public with sharing class CallSheetService {
    /**
     * @description Validates Shoot_Day__c records for parent Production membership, valid
     *              DateTime window (End_Time__c > Start_Time__c), and Shoot_Date__c within
     *              parent Production__c [Start_Date__c, End_Date__c]. Skips parent SOQL when
     *              neither Production__c nor Shoot_Date__c changed on update.
     * @param shootDays Candidate Shoot_Day__c records (Trigger.new).
     * @param oldMap Previous Shoot_Day__c state map (Trigger.oldMap or null on insert).
     */
    public static void validateShootDays(List<Shoot_Day__c> shootDays, Map<Id, Shoot_Day__c> oldMap) {
        if (shootDays == null || shootDays.isEmpty()) {
            return;
        }

        List<Shoot_Day__c> dateCheckCandidates = new List<Shoot_Day__c>();
        Set<Id> productionIds = new Set<Id>();

        for (Shoot_Day__c sd : shootDays) {
            if (sd == null) {
                continue;
            }
            if (sd.Production__c == null) {
                sd.Production__c.addError(CineSlateConstants.ERR_SHOOT_MISSING_PRODUCTION);
                continue;
            }

            if (sd.Start_Time__c != null && sd.End_Time__c != null && sd.End_Time__c <= sd.Start_Time__c) {
                sd.End_Time__c.addError(CineSlateConstants.ERR_SHOOT_END_BEFORE_START);
            }

            Shoot_Day__c oldSd = (oldMap == null || sd.Id == null) ? null : oldMap.get(sd.Id);
            Boolean checkParentBounds =
                sd.Shoot_Date__c != null &&
                (oldSd == null || sd.Production__c != oldSd.Production__c || sd.Shoot_Date__c != oldSd.Shoot_Date__c);

            if (checkParentBounds) {
                dateCheckCandidates.add(sd);
                productionIds.add(sd.Production__c);
            }
        }

        if (productionIds.isEmpty()) {
            return;
        }

        Map<Id, Production__c> productionsById = new Map<Id, Production__c>([
            SELECT Id, Start_Date__c, End_Date__c
            FROM Production__c
            WHERE Id IN :productionIds
        ]);

        for (Shoot_Day__c sd : dateCheckCandidates) {
            Production__c parentProd = productionsById.get(sd.Production__c);
            if (parentProd == null) {
                sd.Production__c.addError(CineSlateConstants.ERR_SHOOT_INVALID_PRODUCTION);
                continue;
            }
            if (parentProd.Start_Date__c != null && sd.Shoot_Date__c < parentProd.Start_Date__c) {
                sd.Shoot_Date__c.addError(CineSlateConstants.ERR_SHOOT_DATE_BEFORE_PROD_START);
            } else if (parentProd.End_Date__c != null && sd.Shoot_Date__c > parentProd.End_Date__c) {
                sd.Shoot_Date__c.addError(CineSlateConstants.ERR_SHOOT_DATE_AFTER_PROD_END);
            }
        }
    }
}
