/**
 * @description Synchronous trigger for Shoot_Day__c delegating all logic to ShootDayTriggerHandler.
 */
trigger ShootDayTrigger on Shoot_Day__c (before insert, before update) {
    ShootDayTriggerHandler.run();
}
