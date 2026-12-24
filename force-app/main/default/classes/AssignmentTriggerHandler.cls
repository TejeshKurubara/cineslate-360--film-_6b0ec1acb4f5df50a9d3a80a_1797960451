/**
 * @description Thin trigger dispatcher for Assignment__c synchronous validation contexts.
 */
public with sharing class AssignmentTriggerHandler {
    /**
     * @description Routes active Trigger context events to AssignmentService.
     */
    public static void run() {
        if (!Trigger.isExecuting || !Trigger.isBefore) {
            return;
        }
        if (Trigger.isInsert) {
            handleBeforeInsert((List<Assignment__c>) Trigger.new);
        } else if (Trigger.isUpdate) {
            handleBeforeUpdate((List<Assignment__c>) Trigger.new, (Map<Id, Assignment__c>) Trigger.oldMap);
        }
    }

    /**
     * @description Executes before-insert double-booking validation for Assignment__c records.
     * @param newList Newly inserted Assignment__c records.
     */
    @TestVisible
    private static void handleBeforeInsert(List<Assignment__c> newList) {
        AssignmentService.validateAssignments(newList, null);
    }

    /**
     * @description Executes before-update double-booking validation for Assignment__c records.
     * @param newList Updated Assignment__c records.
     * @param oldMap Previous Assignment__c state map.
     */
    @TestVisible
    private static void handleBeforeUpdate(List<Assignment__c> newList, Map<Id, Assignment__c> oldMap) {
        AssignmentService.validateAssignments(newList, oldMap);
    }
}
