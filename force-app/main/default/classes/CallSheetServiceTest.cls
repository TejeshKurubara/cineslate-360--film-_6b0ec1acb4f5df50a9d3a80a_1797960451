/**
 * @description Unit tests for ShootDayTrigger, ShootDayTriggerHandler, and CallSheetService.
 *              Covers valid Shoot Days, boundary dates, before-start/after-end rejections,
 *              overnight shifts, invalid DateTime spans, rescheduling with M2 Prep Flow
 *              coexistence, bulk 200-record handling, and defensive null guards.
 */
@IsTest(SeeAllData=false)
private class CallSheetServiceTest {
    @TestSetup
    static void setupProduction() {
        Date startD = Date.today().addDays(5);
        Date endD = Date.today().addDays(35);
        Production__c prod = CineSlateTestDataFactory.buildProduction('CSBase', startD, endD, UserInfo.getUserId());
        insert prod;
    }

    private static Production__c getBaseProd() {
        return [SELECT Id, Start_Date__c, End_Date__c FROM Production__c LIMIT 1];
    }

    @IsTest
    static void testBoundaryOvernightAndInvalidShootDays() {
        Production__c prod = getBaseProd();

        // Positive 1: Exact Start_Date__c boundary
        Shoot_Day__c startBound = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            1,
            prod.Start_Date__c,
            Datetime.newInstance(prod.Start_Date__c, Time.newInstance(7, 0, 0, 0)),
            Datetime.newInstance(prod.Start_Date__c, Time.newInstance(19, 0, 0, 0)),
            'Scheduled'
        );
        // Positive 2: Exact End_Date__c boundary + overnight shift crossing midnight
        Shoot_Day__c endBoundOvernight = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            2,
            prod.End_Date__c,
            Datetime.newInstance(prod.End_Date__c, Time.newInstance(21, 0, 0, 0)),
            Datetime.newInstance(prod.End_Date__c.addDays(1), Time.newInstance(4, 30, 0, 0)),
            'Scheduled'
        );
        // Negative 1: Shoot_Date__c before Production.Start_Date__c
        Date tooEarly = prod.Start_Date__c.addDays(-1);
        Shoot_Day__c beforeStart = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            3,
            tooEarly,
            Datetime.newInstance(tooEarly, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(tooEarly, Time.newInstance(18, 0, 0, 0)),
            'Scheduled'
        );
        // Negative 2: Shoot_Date__c after Production.End_Date__c
        Date tooLate = prod.End_Date__c.addDays(1);
        Shoot_Day__c afterEnd = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            4,
            tooLate,
            Datetime.newInstance(tooLate, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(tooLate, Time.newInstance(18, 0, 0, 0)),
            'Scheduled'
        );
        // Negative 3: Invalid DateTime window (End == Start)
        Date midDate = prod.Start_Date__c.addDays(5);
        Shoot_Day__c invalidWindow = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            5,
            midDate,
            Datetime.newInstance(midDate, Time.newInstance(12, 0, 0, 0)),
            Datetime.newInstance(midDate, Time.newInstance(12, 0, 0, 0)),
            'Scheduled'
        );

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(
            new List<Shoot_Day__c>{ startBound, endBoundOvernight, beforeStart, afterEnd, invalidWindow },
            false
        );
        Test.stopTest();

        System.assertEquals(true, results[0].isSuccess(), 'Start boundary Shoot Day must succeed');
        System.assertEquals(true, results[1].isSuccess(), 'End boundary overnight Shoot Day must succeed');
        System.assertEquals(false, results[2].isSuccess(), 'Shoot Date before Production Start must fail');
        System.assert(
            results[2].getErrors()[0].getMessage().contains(CineSlateConstants.ERR_SHOOT_DATE_BEFORE_PROD_START),
            'Unexpected before-start message: ' + results[2].getErrors()[0].getMessage()
        );
        System.assertEquals(false, results[3].isSuccess(), 'Shoot Date after Production End must fail');
        System.assert(
            results[3].getErrors()[0].getMessage().contains(CineSlateConstants.ERR_SHOOT_DATE_AFTER_PROD_END),
            'Unexpected after-end message: ' + results[3].getErrors()[0].getMessage()
        );
        System.assertEquals(false, results[4].isSuccess(), 'End_Time__c <= Start_Time__c must fail');
        System.assert(
            results[4].getErrors()[0].getMessage().contains(CineSlateConstants.ERR_SHOOT_END_BEFORE_START),
            'Unexpected invalid-window message: ' + results[4].getErrors()[0].getMessage()
        );
    }

    @IsTest
    static void testReschedulingNonDateUpdateAndPrepFlowCoexistence() {
        Production__c prod = getBaseProd();
        Date d1 = prod.Start_Date__c.addDays(4);

        Shoot_Day__c sd = CineSlateTestDataFactory.buildShootDay(
            prod.Id,
            1,
            d1,
            Datetime.newInstance(d1, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d1, Time.newInstance(18, 0, 0, 0)),
            'Scheduled'
        );
        sd.Call_Sheet_Reminder_Sent__c = true;
        sd.Call_Sheet_Reminder_Sent_At__c = Datetime.now().addHours(-2);
        insert sd;

        Test.startTest();
        // Update non-schedule notes without touching Shoot_Date__c -> 0 extra parent SOQL & flag kept
        Integer qBefore = Limits.getQueries();
        update new Shoot_Day__c(Id = sd.Id, Shoot_Notes__c = 'Updated stage call sheet notes');
        System.assertEquals(qBefore, Limits.getQueries(), 'Notes-only update must not query parent Production');
        System.assertEquals(true, [SELECT Call_Sheet_Reminder_Sent__c FROM Shoot_Day__c WHERE Id = :sd.Id].Call_Sheet_Reminder_Sent__c);

        // Reschedule within valid window -> CallSheetService passes & M2 Shoot_Day_Prep clears flag
        Date d2 = d1.addDays(2);
        update new Shoot_Day__c(
            Id = sd.Id,
            Shoot_Date__c = d2,
            Start_Time__c = Datetime.newInstance(d2, Time.newInstance(9, 0, 0, 0)),
            End_Time__c = Datetime.newInstance(d2, Time.newInstance(19, 0, 0, 0))
        );
        System.assertEquals(
            false,
            [SELECT Call_Sheet_Reminder_Sent__c FROM Shoot_Day__c WHERE Id = :sd.Id].Call_Sheet_Reminder_Sent__c,
            'Valid future reschedule must coexist with M2 Shoot_Day_Prep flag reset'
        );

        // Reschedule outside parent End_Date__c -> blocked
        Database.SaveResult badResched = Database.update(
            new Shoot_Day__c(Id = sd.Id, Shoot_Date__c = prod.End_Date__c.addDays(3)),
            false
        );
        System.assertEquals(false, badResched.isSuccess(), 'Rescheduling past Production End Date must fail');
        Test.stopTest();
    }

    @IsTest
    static void testBulk200ShootDaysAndPartialSuccess() {
        Production__c prod = CineSlateTestDataFactory.buildProduction(
            'BulkSDProd',
            Date.today(),
            Date.today().addDays(365),
            UserInfo.getUserId()
        );
        insert prod;

        List<Shoot_Day__c> batch = new List<Shoot_Day__c>();
        for (Integer i = 0; i < 200; i++) {
            Date sdDate = (i < 190) ? prod.Start_Date__c.addDays(i) : prod.End_Date__c.addDays(5);
            batch.add(
                CineSlateTestDataFactory.buildShootDay(
                    prod.Id,
                    i + 1,
                    sdDate,
                    Datetime.newInstance(sdDate, Time.newInstance(8, 0, 0, 0)),
                    Datetime.newInstance(sdDate, Time.newInstance(17, 0, 0, 0)),
                    'Scheduled'
                )
            );
        }

        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        List<Database.SaveResult> results = Database.insert(batch, false);
        Integer queriesAfter = Limits.getQueries();
        Test.stopTest();

        Integer ok = 0;
        Integer err = 0;
        for (Database.SaveResult sr : results) {
            if (sr.isSuccess()) ok++;
            else err++;
        }
        System.assertEquals(190, ok, 'All 190 valid Shoot Days in 200-row bulk batch must save');
        System.assertEquals(10, err, 'All 10 out-of-range Shoot Days must fail individually');
        System.assert(
            (queriesAfter - queriesBefore) <= 2,
            '200-row Shoot Day insert must execute minimal constant SOQL, used: ' + (queriesAfter - queriesBefore)
        );
    }

    @IsTest
    static void testDefensiveNullAndHandlerCoverage() {
        Production__c prod = getBaseProd();
        Date validDate = prod.Start_Date__c.addDays(1);

        Test.startTest();
        CallSheetService.validateShootDays(null, null);
        CallSheetService.validateShootDays(new List<Shoot_Day__c>{ null }, null);
        ShootDayTriggerHandler.run();

        // Missing Production guard
        Shoot_Day__c noProd = new Shoot_Day__c(Name = 'NoProd', Day_Number__c = 1, Shoot_Date__c = validDate);
        CallSheetService.validateShootDays(new List<Shoot_Day__c>{ noProd }, null);
        System.assert(noProd.getErrors()[0].getMessage().contains(CineSlateConstants.ERR_SHOOT_MISSING_PRODUCTION));

        // Invalid / non-existent Production Id guard
        Id deletedProdId = prod.Id;
        delete prod;
        Shoot_Day__c ghostProdSd = CineSlateTestDataFactory.buildShootDay(
            deletedProdId,
            1,
            validDate,
            Datetime.newInstance(validDate, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(validDate, Time.newInstance(17, 0, 0, 0)),
            'Scheduled'
        );
        ShootDayTriggerHandler.handleBeforeInsert(new List<Shoot_Day__c>{ ghostProdSd });
        System.assert(ghostProdSd.getErrors()[0].getMessage().contains(CineSlateConstants.ERR_SHOOT_INVALID_PRODUCTION));
        Test.stopTest();
    }
}
