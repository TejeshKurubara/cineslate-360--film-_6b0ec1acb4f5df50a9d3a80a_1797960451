/**
 * @description Thin trigger dispatcher for Shoot_Day__c synchronous validation contexts.
 */
public with sharing class ShootDayTriggerHandler {
    /**
     * @description Routes active Trigger context events to CallSheetService.
     */
    public static void run() {
        if (!Trigger.isExecuting || !Trigger.isBefore) {
            return;
        }
        if (Trigger.isInsert) {
            handleBeforeInsert((List<Shoot_Day__c>) Trigger.new);
        } else if (Trigger.isUpdate) {
            handleBeforeUpdate((List<Shoot_Day__c>) Trigger.new, (Map<Id, Shoot_Day__c>) Trigger.oldMap);
        }
    }

    /**
     * @description Executes before-insert validation for Shoot_Day__c records.
     * @param newList Newly inserted Shoot_Day__c records.
     */
    @TestVisible
    private static void handleBeforeInsert(List<Shoot_Day__c> newList) {
        CallSheetService.validateShootDays(newList, null);
    }

    /**
     * @description Executes before-update validation for Shoot_Day__c records.
     * @param newList Updated Shoot_Day__c records.
     * @param oldMap Previous Shoot_Day__c state map.
     */
    @TestVisible
    private static void handleBeforeUpdate(List<Shoot_Day__c> newList, Map<Id, Shoot_Day__c> oldMap) {
        CallSheetService.validateShootDays(newList, oldMap);
    }
}
