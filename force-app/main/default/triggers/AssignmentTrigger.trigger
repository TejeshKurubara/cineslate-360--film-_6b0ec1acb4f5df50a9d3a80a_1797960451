/**
 * @description Synchronous trigger for Assignment__c delegating permanent double-booking
 *              prevention to AssignmentTriggerHandler.
 */
trigger AssignmentTrigger on Assignment__c (before insert, before update) {
    AssignmentTriggerHandler.run();
}
