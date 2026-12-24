/**
 * @description Thin trigger dispatcher for Production__c synchronous validation contexts.
 */
public with sharing class ProductionTriggerHandler {
    /**
     * @description Routes active Trigger context events to ProductionService.
     */
    public static void run() {
        if (!Trigger.isExecuting || !Trigger.isBefore) {
            return;
        }
        if (Trigger.isInsert) {
            handleBeforeInsert((List<Production__c>) Trigger.new);
        } else if (Trigger.isUpdate) {
            handleBeforeUpdate((List<Production__c>) Trigger.new, (Map<Id, Production__c>) Trigger.oldMap);
        }
    }

    /**
     * @description Executes before-insert validation for Production__c records.
     * @param newList Newly inserted Production__c records.
     */
    @TestVisible
    private static void handleBeforeInsert(List<Production__c> newList) {
        ProductionService.validateProductionDates(newList);
    }

    /**
     * @description Executes before-update validation for Production__c records.
     * @param newList Updated Production__c records.
     * @param oldMap Previous Production__c state map.
     */
    @TestVisible
    private static void handleBeforeUpdate(List<Production__c> newList, Map<Id, Production__c> oldMap) {
        ProductionService.validateProductionDates(newList);
        ProductionService.validateParentDateChangesAgainstShootDays(newList, oldMap);
    }
}
