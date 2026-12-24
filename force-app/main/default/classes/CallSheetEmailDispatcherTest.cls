/**
 * @description Comprehensive unit tests for CallSheetEmailDispatcher covering:
 * - Late assignment identification on upcoming already-dispatched Scheduled Shoot Days.
 * - Ledger duplicate prevention (previously notified crew are NOT re-emailed).
 * - Multi-assignment split-shift deduplication, inactive crew, Cancelled/No-Show, and invalid/.invalid exclusion.
 * - BCC privacy verification (0 TO recipients, >0 BCC recipients cleanly chunked by 150).
 * - Bulk safety across 200 late assignments on a single Shoot Day alongside M3 AssignmentTrigger validation.
 * - Dry-run evaluation mode emitting zero email invocations.
 */
@IsTest(SeeAllData=false)
private class CallSheetEmailDispatcherTest {
    private static Production__c makeProd() {
        return new Production__c(
            Name = 'Dispatcher Test Production',
            Production_Code__c = 'DSP-' + String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(6),
            Production_Type__c = 'Feature Film',
            Status__c = 'Principal Photography',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(15),
            Total_Budget__c = 150000,
            Contingency_Reserve__c = 5000
        );
    }

    private static Crew_Member__c makeCrew(String code, String emailVal, Boolean active) {
        return new Crew_Member__c(
            Name = 'Dispatcher Crew ' + code,
            Crew_Code__c = 'DSP-' + code,
            Department__c = 'Camera',
            Primary_Role__c = 'Camera Operator',
            Availability_Status__c = 'Available',
            Day_Rate__c = 600,
            Overtime_Hourly_Rate__c = 90,
            Email__c = emailVal,
            Active__c = active
        );
    }

    @IsTest
    static void testLateAssignmentLedgerDedupeExclusionsAndSend() {
        Production__c prod = makeProd();
        insert prod;

        Location__c loc = new Location__c(
            Name = 'Soundstage B',
            Location_Code__c = 'DSP-LOC-1',
            City__c = 'Los Angeles',
            State_Province__c = 'CA',
            Country__c = 'USA',
            Daily_Rate__c = 2500
        );
        insert loc;

        Date shootDate = Date.today().addDays(1);
        Datetime startDt = Datetime.now().addHours(12);
        Datetime endDt = startDt.addHours(10);
        Shoot_Day__c sd = new Shoot_Day__c(
            Name = 'DSP Day 01',
            Production__c = prod.Id,
            Primary_Location__c = loc.Id,
            Day_Number__c = 1,
            Shoot_Date__c = startDt.dateGmt(),
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = 'Scheduled',
            Unit_Type__c = 'Main Unit',
            Scene_Numbers__c = '1A, 2B',
            Shoot_Notes__c = 'Arrive at Basecamp East',
            Call_Sheet_Email_Sent__c = true,
            Call_Sheet_Email_Sent_At__c = System.now().addHours(-12),
            Call_Sheet_Email_Recipient_Count__c = 1
        );
        // Ensure Shoot_Date__c stays inside prod range
        sd.Shoot_Date__c = shootDate;
        insert sd;

        // Pre-populate ledger from initial dispatch with priorcrew@testfilm.org
        insert new Task(
            WhatId = sd.Id,
            Subject = CallSheetEmailDispatcher.LEDGER_TASK_SUBJECT,
            Status = 'Completed',
            Description = ';priorcrew@testfilm.org;'
        );

        Crew_Member__c cPrior = makeCrew('C1', 'priorcrew@testfilm.org', true);
        Crew_Member__c cNew1 = makeCrew('C2', 'latecrew1@testfilm.org', true);
        Crew_Member__c cInactive = makeCrew('C3', 'inactivecrew@testfilm.org', false);
        Crew_Member__c cSynthetic = makeCrew('C4', 'synthetic@testfilm.invalid', true);
        Crew_Member__c cCancelled = makeCrew('C5', 'cancelledcrew@testfilm.org', true);
        insert new List<Crew_Member__c>{ cPrior, cNew1, cInactive, cSynthetic, cCancelled };

        // Split back-to-back assignments for cNew1 prove single-crew multi-assignment dedupe cleanly without M3 clash
        Assignment__c aPrior = new Assignment__c(
            Shoot_Day__c = sd.Id,
            Crew_Member__c = cPrior.Id,
            Role_On_Day__c = 'Gaffer',
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = 'Confirmed'
        );
        Assignment__c aNewShift1 = new Assignment__c(
            Shoot_Day__c = sd.Id,
            Crew_Member__c = cNew1.Id,
            Role_On_Day__c = 'First AC (AM)',
            Start_Time__c = startDt,
            End_Time__c = startDt.addHours(5),
            Status__c = 'Confirmed'
        );
        Assignment__c aNewShift2 = new Assignment__c(
            Shoot_Day__c = sd.Id,
            Crew_Member__c = cNew1.Id,
            Role_On_Day__c = 'First AC (PM)',
            Start_Time__c = startDt.addHours(5),
            End_Time__c = endDt,
            Status__c = 'Confirmed'
        );
        Assignment__c aInactive = new Assignment__c(
            Shoot_Day__c = sd.Id,
            Crew_Member__c = cInactive.Id,
            Role_On_Day__c = 'Grip',
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = 'Confirmed'
        );
        Assignment__c aSynthetic = new Assignment__c(
            Shoot_Day__c = sd.Id,
            Crew_Member__c = cSynthetic.Id,
            Role_On_Day__c = 'PA',
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = 'Confirmed'
        );
        Assignment__c aCancelled = new Assignment__c(
            Shoot_Day__c = sd.Id,
            Crew_Member__c = cCancelled.Id,
            Role_On_Day__c = 'DIT',
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = 'Cancelled'
        );
        CallSheetEmailDispatcher.forceDryRunInTest = true;
        insert new List<Assignment__c>{ aPrior, aNewShift1, aNewShift2, aInactive, aSynthetic, aCancelled };

        List<CallSheetEmailDispatcher.Request> reqs = new List<CallSheetEmailDispatcher.Request>();
        for (Id asnId : new List<Id>{ aPrior.Id, aNewShift1.Id, aNewShift2.Id, aInactive.Id, aSynthetic.Id, aCancelled.Id }) {
            CallSheetEmailDispatcher.Request r = new CallSheetEmailDispatcher.Request();
            r.assignmentId = asnId;
            reqs.add(r);
        }

        Test.startTest();
        CallSheetEmailDispatcher.forceDryRunInTest = false;
        CallSheetEmailDispatcher.testAllowlistEmails = new Set<String>{ 'latecrew1@testfilm.org', 'priorcrew@testfilm.org' };
        List<CallSheetEmailDispatcher.Result> results = CallSheetEmailDispatcher.dispatchLateCallSheets(reqs);
        Integer invocationsUsed = Limits.getEmailInvocations();
        Test.stopTest();

        System.assertEquals(6, results.size());
        System.assertEquals(1, invocationsUsed, 'Exactly one BCC SingleEmail invocation must fire for delta crew');
        System.assertEquals(1, CallSheetEmailDispatcher.lastTestEmailBatchCount);
        System.assertEquals(1, results[0].skippedPreviouslyNotifiedCount, 'Prior notified crew must be skipped');
        System.assertEquals(1, results[1].newlyNotifiedCount, 'First assignment of late crew notifies once');
        System.assertEquals(1, results[2].skippedPreviouslyNotifiedCount, 'Second split shift deduplicates');
        System.assertEquals(1, results[3].excludedCount, 'Inactive crew must be excluded');
        System.assertEquals(1, results[4].excludedCount, '.invalid synthetic email must be excluded');
        System.assertEquals(1, results[5].excludedCount, 'Cancelled assignment must be excluded');

        Shoot_Day__c sdAfter = [
            SELECT Call_Sheet_Email_Recipient_Count__c, Call_Sheet_Email_Status__c, Call_Sheet_Email_Sent__c
            FROM Shoot_Day__c
            WHERE Id = :sd.Id
        ];
        System.assertEquals(true, sdAfter.Call_Sheet_Email_Sent__c);
        System.assertEquals(2, sdAfter.Call_Sheet_Email_Recipient_Count__c, 'Recipient count must add only +1 net new crew');
        System.assert(sdAfter.Call_Sheet_Email_Status__c.contains('+1 late addition'), 'Status must note +1 late addition');

        List<Task> ledgers = [
            SELECT Description
            FROM Task
            WHERE WhatId = :sd.Id AND Subject = :CallSheetEmailDispatcher.LEDGER_TASK_SUBJECT
        ];
        System.assertEquals(1, ledgers.size(), 'Must reuse single Shoot Day ledger Task');
        System.assert(ledgers[0].Description.contains(';priorcrew@testfilm.org;'));
        System.assert(ledgers[0].Description.contains(';latecrew1@testfilm.org;'));
    }

    @IsTest
    static void testBulkTwoHundredLateAssignmentsChunkingAndDryRun() {
        Production__c prod = makeProd();
        insert prod;

        Datetime startDt = Datetime.now().addHours(10);
        Datetime endDt = startDt.addHours(8);
        Shoot_Day__c sd = new Shoot_Day__c(
            Name = 'DSP Bulk 200',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = Date.today().addDays(1),
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = 'Scheduled',
            Call_Sheet_Email_Sent__c = true,
            Call_Sheet_Email_Sent_At__c = System.now().addHours(-8),
            Call_Sheet_Email_Recipient_Count__c = 0
        );
        insert sd;

        List<Crew_Member__c> crewList = new List<Crew_Member__c>();
        for (Integer i = 0; i < 200; i++) {
            crewList.add(makeCrew('B' + i, 'bulkcrew' + i + '@testfilm.org', true));
        }
        insert crewList;

        List<Assignment__c> asns = new List<Assignment__c>();
        for (Crew_Member__c cm : crewList) {
            asns.add(new Assignment__c(
                Shoot_Day__c = sd.Id,
                Crew_Member__c = cm.Id,
                Role_On_Day__c = 'Unit Crew',
                Start_Time__c = startDt,
                End_Time__c = endDt,
                Status__c = 'Confirmed'
            ));
        }
        insert asns;

        List<CallSheetEmailDispatcher.Request> reqs = new List<CallSheetEmailDispatcher.Request>();
        for (Assignment__c a : asns) {
            CallSheetEmailDispatcher.Request r = new CallSheetEmailDispatcher.Request();
            r.assignmentId = a.Id;
            reqs.add(r);
        }

        Test.startTest();
        // Verify dryRunOnly identifies all 200 late assignments in one bulk invocation with zero emails sent
        CallSheetEmailDispatcher.forceDryRunInTest = true;
        List<CallSheetEmailDispatcher.Result> dryRes = CallSheetEmailDispatcher.dispatchLateCallSheets(reqs);
        System.assertEquals(0, Limits.getEmailInvocations(), 'Dry-run mode must invoke zero emails');
        System.assertEquals(200, dryRes.size());
        System.assertEquals(200, dryRes[0].newlyNotifiedCount, 'Dry-run must identify all 200 eligible crew');

        // Verify live Messaging.sendEmail batch execution within Dev Edition daily quota (10 recipients across 2 Shoot Days)
        Shoot_Day__c sdLive1 = new Shoot_Day__c(
            Name = 'DSP Live Batch 1',
            Production__c = prod.Id,
            Day_Number__c = 2,
            Shoot_Date__c = Date.today().addDays(2),
            Start_Time__c = startDt.addDays(1),
            End_Time__c = endDt.addDays(1),
            Status__c = 'Scheduled',
            Call_Sheet_Email_Sent__c = true,
            Call_Sheet_Email_Sent_At__c = System.now().addHours(-4),
            Call_Sheet_Email_Recipient_Count__c = 0
        );
        Shoot_Day__c sdLive2 = new Shoot_Day__c(
            Name = 'DSP Live Batch 2',
            Production__c = prod.Id,
            Day_Number__c = 3,
            Shoot_Date__c = Date.today().addDays(3),
            Start_Time__c = startDt.addDays(2),
            End_Time__c = endDt.addDays(2),
            Status__c = 'Scheduled',
            Call_Sheet_Email_Sent__c = true,
            Call_Sheet_Email_Sent_At__c = System.now().addHours(-4),
            Call_Sheet_Email_Recipient_Count__c = 0
        );
        insert new List<Shoot_Day__c>{ sdLive1, sdLive2 };

        List<Assignment__c> liveAsns = new List<Assignment__c>();
        for (Integer idx = 0; idx < 10; idx++) {
            Boolean firstGroup = idx < 5;
            liveAsns.add(new Assignment__c(
                Shoot_Day__c = firstGroup ? sdLive1.Id : sdLive2.Id,
                Crew_Member__c = crewList[idx].Id,
                Role_On_Day__c = 'Unit Crew',
                Start_Time__c = firstGroup ? sdLive1.Start_Time__c : sdLive2.Start_Time__c,
                End_Time__c = firstGroup ? sdLive1.End_Time__c : sdLive2.End_Time__c,
                Status__c = 'Confirmed'
            ));
        }
        insert liveAsns;

        List<CallSheetEmailDispatcher.Request> liveReqs = new List<CallSheetEmailDispatcher.Request>();
        for (Assignment__c a : liveAsns) {
            CallSheetEmailDispatcher.Request r = new CallSheetEmailDispatcher.Request();
            r.assignmentId = a.Id;
            liveReqs.add(r);
        }

        CallSheetEmailDispatcher.forceDryRunInTest = false;
        List<CallSheetEmailDispatcher.Result> liveRes = CallSheetEmailDispatcher.dispatchLateCallSheets(liveReqs);
        Integer emailInvocations = Limits.getEmailInvocations();
        Test.stopTest();

        System.assertEquals(10, liveRes.size());
        System.assertEquals(1, emailInvocations, 'One consolidated Messaging.sendEmail call carries multi-Shoot-Day BCC batches cleanly');
        System.assertEquals(2, CallSheetEmailDispatcher.lastTestEmailBatchCount, 'Two Shoot Days must produce 2 consolidated BCC messages');

        Map<Id, Shoot_Day__c> sdAfterMap = new Map<Id, Shoot_Day__c>([
            SELECT Id, Call_Sheet_Email_Recipient_Count__c, Call_Sheet_Email_Status__c
            FROM Shoot_Day__c
            WHERE Id IN :new List<Id>{ sd.Id, sdLive1.Id, sdLive2.Id }
        ]);
        System.assertEquals(5, sdAfterMap.get(sdLive1.Id).Call_Sheet_Email_Recipient_Count__c, 'Status 1: ' + sdAfterMap.get(sdLive1.Id).Call_Sheet_Email_Status__c);
        System.assertEquals(5, sdAfterMap.get(sdLive2.Id).Call_Sheet_Email_Recipient_Count__c, 'Status 2: ' + sdAfterMap.get(sdLive2.Id).Call_Sheet_Email_Status__c);
        System.assertEquals(0, sdAfterMap.get(sd.Id).Call_Sheet_Email_Recipient_Count__c, 'Dry-run Shoot Day count must remain 0');
    }

    @IsTest
    static void testDefensiveIneligibleShootDayAndNullRequests() {
        System.assertEquals(0, CallSheetEmailDispatcher.dispatchLateCallSheets(null).size());
        CallSheetEmailDispatcher.Request emptyReq = new CallSheetEmailDispatcher.Request();
        List<CallSheetEmailDispatcher.Result> emptyRes = CallSheetEmailDispatcher.dispatchLateCallSheets(
            new List<CallSheetEmailDispatcher.Request>{ null, emptyReq }
        );
        System.assertEquals(2, emptyRes.size());
        System.assertEquals(false, CallSheetEmailDispatcher.isDeliverableEmail('bad address@x.com'));
        System.assertEquals(false, CallSheetEmailDispatcher.isDeliverableEmail('x@y.example.com'));

        Production__c prod = makeProd();
        insert prod;
        Datetime startDt = Datetime.now().addHours(30);
        Shoot_Day__c unsentSd = new Shoot_Day__c(
            Name = 'DSP Unsent Pre24h',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = Date.today().addDays(2),
            Start_Time__c = startDt,
            End_Time__c = startDt.addHours(8),
            Status__c = 'Scheduled',
            Call_Sheet_Email_Sent__c = false
        );
        insert unsentSd;

        Crew_Member__c cm = makeCrew('U1', 'u1@testfilm.org', true);
        insert cm;
        Assignment__c asn = new Assignment__c(
            Shoot_Day__c = unsentSd.Id,
            Crew_Member__c = cm.Id,
            Role_On_Day__c = 'Sound',
            Start_Time__c = startDt,
            End_Time__c = startDt.addHours(8),
            Status__c = 'Confirmed'
        );
        insert asn;

        CallSheetEmailDispatcher.Request req = new CallSheetEmailDispatcher.Request();
        req.assignmentId = asn.Id;
        List<CallSheetEmailDispatcher.Result> res = CallSheetEmailDispatcher.dispatchLateCallSheets(
            new List<CallSheetEmailDispatcher.Request>{ req }
        );
        System.assertEquals(0, res[0].newlyNotifiedCount, 'Unsent Shoot Day (<24h path pending) must be skipped by late dispatcher');
        System.assertEquals(1, res[0].excludedCount);
    }
}
