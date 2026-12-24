/**
 * @description Bulk-safe domain validation service for Production__c date integrity.
 *              Complements M1 validation rules and protects child Shoot_Day__c dates when
 *              an existing Production window is narrowed on update.
 */
public with sharing class ProductionService {
    /**
     * @description Validates Start_Date__c <= End_Date__c when both dates are supplied.
     *              Permits same-day productions (Start_Date__c == End_Date__c) and leaves
     *              missing core date enforcement aligned with M1 validation rules.
     * @param productions Candidate Production__c records from trigger context.
     */
    public static void validateProductionDates(List<Production__c> productions) {
        if (productions == null || productions.isEmpty()) {
            return;
        }
        for (Production__c prod : productions) {
            if (prod == null || prod.Start_Date__c == null || prod.End_Date__c == null) {
                continue;
            }
            if (prod.End_Date__c < prod.Start_Date__c) {
                prod.End_Date__c.addError(CineSlateConstants.ERR_PROD_END_BEFORE_START);
            }
        }
    }

    /**
     * @description Prevents Production__c date changes on update from stranding existing child
     *              Shoot_Day__c records outside the parent Production date range. Uses a single
     *              AggregateResult query across changed Productions for constant SOQL scaling.
     * @param updatedProductions Updated Production__c records (Trigger.new).
     * @param oldMap Previous Production__c state map (Trigger.oldMap).
     */
    public static void validateParentDateChangesAgainstShootDays(
        List<Production__c> updatedProductions,
        Map<Id, Production__c> oldMap
    ) {
        if (updatedProductions == null || updatedProductions.isEmpty() || oldMap == null) {
            return;
        }

        Map<Id, Production__c> changedProdsById = new Map<Id, Production__c>();
        for (Production__c prod : updatedProductions) {
            if (prod == null || prod.Id == null || prod.Start_Date__c == null || prod.End_Date__c == null) {
                continue;
            }
            if (prod.End_Date__c < prod.Start_Date__c) {
                continue;
            }
            Production__c oldProd = oldMap.get(prod.Id);
            if (oldProd == null) {
                continue;
            }
            if (prod.Start_Date__c != oldProd.Start_Date__c || prod.End_Date__c != oldProd.End_Date__c) {
                changedProdsById.put(prod.Id, prod);
            }
        }

        if (changedProdsById.isEmpty()) {
            return;
        }

        for (AggregateResult ar : [
            SELECT Production__c prodId, MIN(Shoot_Date__c) minDate, MAX(Shoot_Date__c) maxDate
            FROM Shoot_Day__c
            WHERE Production__c IN :changedProdsById.keySet()
            GROUP BY Production__c
        ]) {
            Id prodId = (Id) ar.get('prodId');
            Production__c targetProd = changedProdsById.get(prodId);
            if (targetProd == null) {
                continue;
            }
            Date minShootDate = (Date) ar.get('minDate');
            Date maxShootDate = (Date) ar.get('maxDate');

            if (minShootDate != null && targetProd.Start_Date__c > minShootDate) {
                targetProd.Start_Date__c.addError(CineSlateConstants.ERR_PROD_START_AFTER_SHOOT_DAY);
            }
            if (maxShootDate != null && targetProd.End_Date__c < maxShootDate) {
                targetProd.End_Date__c.addError(CineSlateConstants.ERR_PROD_END_BEFORE_SHOOT_DAY);
            }
        }
    }
}
