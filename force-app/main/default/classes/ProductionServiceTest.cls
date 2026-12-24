/**
 * @description Unit tests for ProductionTrigger, ProductionTriggerHandler, and ProductionService.
 *              Verifies valid dates, same-day productions, invalid range blocking, parent date narrowing
 *              protections against child Shoot Days, bulk safety, and handler defensive guards.
 */
@IsTest(SeeAllData=false)
private class ProductionServiceTest {
    @IsTest
    static void testValidSameDayAndInvalidProductionDates() {
        Date baseDate = Date.today().addDays(10);

        Production__c validProd = CineSlateTestDataFactory.buildProduction('Valid', baseDate, baseDate.addDays(20), UserInfo.getUserId());
        Production__c sameDayProd = CineSlateTestDataFactory.buildProduction('SameDay', baseDate, baseDate, UserInfo.getUserId());
        Production__c invalidProd = CineSlateTestDataFactory.buildProduction('Invalid', baseDate.addDays(5), baseDate, UserInfo.getUserId());

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(
            new List<Production__c>{ validProd, sameDayProd, invalidProd },
            false
        );
        Test.stopTest();

        System.assertEquals(true, results[0].isSuccess(), 'Valid production date range must insert');
        System.assertEquals(true, results[1].isSuccess(), 'Same-day production (Start == End) must insert');
        System.assertEquals(false, results[2].isSuccess(), 'End_Date__c < Start_Date__c must fail');
        System.assert(
            results[2].getErrors()[0].getMessage().contains(CineSlateConstants.ERR_PROD_END_BEFORE_START),
            'Expected ProductionService date error message, got: ' + results[2].getErrors()[0].getMessage()
        );
    }

    @IsTest
    static void testParentDateUpdateSafeguardAndBoundaryReschedule() {
        Date startD = Date.today().addDays(10);
        Date endD = Date.today().addDays(40);
        Production__c prod = CineSlateTestDataFactory.buildProduction('ParentGuard', startD, endD, UserInfo.getUserId());
        insert prod;

        Shoot_Day__c sdEarly = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            1,
            startD.addDays(5),
            Datetime.newInstance(startD.addDays(5), Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(startD.addDays(5), Time.newInstance(18, 0, 0, 0)),
            'Scheduled'
        );
        Shoot_Day__c sdLate = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            2,
            endD.addDays(-5),
            Datetime.newInstance(endD.addDays(-5), Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(endD.addDays(-5), Time.newInstance(18, 0, 0, 0)),
            'Scheduled'
        );
        insert new List<Shoot_Day__c>{ sdEarly, sdLate };

        Test.startTest();
        // Negative 1: Moving Start_Date__c past earliest Shoot Day must fail
        prod.Start_Date__c = startD.addDays(6);
        Database.SaveResult badStartRes = Database.update(prod, false);
        System.assertEquals(false, badStartRes.isSuccess(), 'Pushing Start Date past Shoot Day must fail');
        System.assert(
            badStartRes.getErrors()[0].getMessage().contains(CineSlateConstants.ERR_PROD_START_AFTER_SHOOT_DAY),
            'Unexpected start-date guard message: ' + badStartRes.getErrors()[0].getMessage()
        );

        // Negative 2: Pulling End_Date__c earlier than latest Shoot Day must fail
        prod.Start_Date__c = startD;
        prod.End_Date__c = endD.addDays(-6);
        Database.SaveResult badEndRes = Database.update(prod, false);
        System.assertEquals(false, badEndRes.isSuccess(), 'Shrinking End Date before Shoot Day must fail');
        System.assert(
            badEndRes.getErrors()[0].getMessage().contains(CineSlateConstants.ERR_PROD_END_BEFORE_SHOOT_DAY),
            'Unexpected end-date guard message: ' + badEndRes.getErrors()[0].getMessage()
        );

        // Negative 3: Direct inverted range update must fail
        prod.End_Date__c = startD.addDays(-1);
        Database.SaveResult invertedRes = Database.update(prod, false);
        System.assertEquals(false, invertedRes.isSuccess(), 'Inverted range update must fail');

        // Positive 1: Exact tight boundary matching min/max Shoot Days must succeed
        prod.Start_Date__c = startD.addDays(5);
        prod.End_Date__c = endD.addDays(-5);
        Database.SaveResult exactBoundRes = Database.update(prod, false);
        System.assertEquals(true, exactBoundRes.isSuccess(), 'Exact min/max Shoot Day boundary must succeed');

        // Positive 2: Non-date update must execute zero extra aggregate queries inside trigger
        Integer queriesBefore = Limits.getQueries();
        prod.Logline__c = 'Updated production logline without changing schedule dates.';
        update prod;
        Integer queriesAfter = Limits.getQueries();
        System.assertEquals(queriesBefore, queriesAfter, 'Non-date Production update must not query Shoot Days');
        Test.stopTest();
    }

    @IsTest
    static void testBulk200ProductionsAndPartialSuccess() {
        Date baseDate = Date.today().addDays(5);
        List<Production__c> bulkProds = new List<Production__c>();
        for (Integer i = 0; i < 200; i++) {
            Date pStart = baseDate.addDays(i);
            Date pEnd = (i < 190) ? pStart.addDays(30) : pStart.addDays(-2);
            bulkProds.add(CineSlateTestDataFactory.buildProduction('Bulk' + i, pStart, pEnd, UserInfo.getUserId()));
        }

        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        List<Database.SaveResult> insertResults = Database.insert(bulkProds, false);
        Integer queriesAfterInsert = Limits.getQueries();

        List<Production__c> validSaved = new List<Production__c>();
        Integer successCount = 0;
        Integer failCount = 0;
        for (Integer i = 0; i < insertResults.size(); i++) {
            if (insertResults[i].isSuccess()) {
                successCount++;
                bulkProds[i].End_Date__c = bulkProds[i].End_Date__c.addDays(5);
                validSaved.add(bulkProds[i]);
            } else {
                failCount++;
            }
        }
        System.assertEquals(190, successCount, 'All 190 valid bulk Productions must save');
        System.assertEquals(10, failCount, 'All 10 invalid bulk Productions must fail');
        System.assertEquals(0, queriesAfterInsert - queriesBefore, 'Production insert validation should run in 0 SOQL');

        List<Database.SaveResult> updResults = Database.update(validSaved, false);
        Integer queriesAfterUpdate = Limits.getQueries();
        Test.stopTest();

        for (Database.SaveResult r : updResults) {
            System.assertEquals(true, r.isSuccess(), 'Bulk Production date extension update must succeed');
        }
        System.assertEquals(1, queriesAfterUpdate - queriesAfterInsert, '190-row Production update must use exactly 1 AggregateResult SOQL');
    }

    @IsTest
    static void testDefensiveNullAndHandlerCoverage() {
        Test.startTest();
        ProductionService.validateProductionDates(null);
        ProductionService.validateProductionDates(new List<Production__c>{ null, new Production__c(Name = 'NoDates') });
        ProductionService.validateParentDateChangesAgainstShootDays(null, null);
        ProductionService.validateParentDateChangesAgainstShootDays(new List<Production__c>(), new Map<Id, Production__c>());

        ProductionTriggerHandler.run();

        Date d = Date.today();
        Production__c inMem = new Production__c(Start_Date__c = d.addDays(2), End_Date__c = d);
        ProductionTriggerHandler.handleBeforeInsert(new List<Production__c>{ inMem });
        System.assertEquals(1, inMem.getErrors().size(), 'In-memory handler insert check should attach error');

        Production__c oldRec = CineSlateTestDataFactory.buildProduction('Def', d, d.addDays(10), UserInfo.getUserId());
        insert oldRec;
        Production__c memNullDates = new Production__c(Id = oldRec.Id, Start_Date__c = null, End_Date__c = null);
        ProductionTriggerHandler.handleBeforeUpdate(
            new List<Production__c>{ memNullDates, null },
            new Map<Id, Production__c>{ oldRec.Id => oldRec }
        );
        Test.stopTest();
    }
}
