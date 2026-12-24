/**
 * @description Synchronous trigger for Production__c delegating all logic to ProductionTriggerHandler.
 */
trigger ProductionTrigger on Production__c (before insert, before update) {
    ProductionTriggerHandler.run();
}
