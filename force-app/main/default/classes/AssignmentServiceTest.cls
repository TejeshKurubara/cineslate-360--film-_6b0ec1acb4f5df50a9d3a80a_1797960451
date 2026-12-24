/**
 * @description Comprehensive unit tests for AssignmentTrigger, AssignmentTriggerHandler,
 *              AssignmentService, and CineSlateConstants. Covers persisted and intra-batch conflicts,
 *              back-to-back & overnight schedules, multi-record updates, status revivals,
 *              200-record bulk safety, and private sharing cross-production enforcement.
 */
@IsTest(SeeAllData=false)
private class AssignmentServiceTest {
    @TestSetup
    static void setupSchedulingFixtures() {
        User adminU = CineSlateTestDataFactory.buildPlatformUser('adm');
        User schedU = CineSlateTestDataFactory.buildPlatformUser('sch');
        insert new List<User>{ adminU, schedU };

        CineSlateTestDataFactory.assignPermissionSet(adminU.Id, 'CineSlate_Production_Admin');
        CineSlateTestDataFactory.assignPermissionSet(schedU.Id, 'CineSlate_Scheduler_Coordinator');

        Date baseDate = Date.today().addDays(5);
        System.runAs(adminU) {
            Production__c prodA = CineSlateTestDataFactory.buildProduction('ProdA', baseDate, baseDate.addDays(40), adminU.Id);
            Production__c prodB = CineSlateTestDataFactory.buildProduction('ProdB', baseDate, baseDate.addDays(40), adminU.Id);
            insert new List<Production__c>{ prodA, prodB };

            // Share ONLY prodB with restricted schedU; keep prodA private
            CineSlateTestDataFactory.shareProduction(prodB.Id, schedU.Id, 'Edit');

            Crew_Member__c crew1 = CineSlateTestDataFactory.buildCrewMember('Alpha', true, adminU.Id);
            Crew_Member__c crew2 = CineSlateTestDataFactory.buildCrewMember('Beta', true, null);
            insert new List<Crew_Member__c>{ crew1, crew2 };

            Shoot_Day__c sdA1 = CineSlateTestDataFactory.buildShootDay(
                prodA.Id,
                1,
                baseDate.addDays(2),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(6, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(3), Time.newInstance(6, 0, 0, 0)),
                'Scheduled'
            );
            Shoot_Day__c sdA2 = CineSlateTestDataFactory.buildShootDay(
                prodA.Id,
                2,
                baseDate.addDays(3),
                Datetime.newInstance(baseDate.addDays(3), Time.newInstance(6, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(4), Time.newInstance(6, 0, 0, 0)),
                'Scheduled'
            );
            Shoot_Day__c sdB1 = CineSlateTestDataFactory.buildShootDay(
                prodB.Id,
                1,
                baseDate.addDays(2),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(6, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(3), Time.newInstance(6, 0, 0, 0)),
                'Scheduled'
            );
            insert new List<Shoot_Day__c>{ sdA1, sdA2, sdB1 };
        }
    }

    private static List<Crew_Member__c> getCrewList() {
        return [SELECT Id, Name FROM Crew_Member__c ORDER BY Name ASC];
    }

    private static Map<String, Shoot_Day__c> getShootDaysByProdPrefix() {
        Map<String, Shoot_Day__c> res = new Map<String, Shoot_Day__c>();
        for (Shoot_Day__c sd : [
            SELECT Id, Shoot_Date__c, Production__c, Production__r.Name, Day_Number__c
            FROM Shoot_Day__c
            ORDER BY Day_Number__c ASC
        ]) {
            if (sd.Production__r.Name.contains('ProdA')) {
                res.put('A' + Integer.valueOf(sd.Day_Number__c), sd);
            } else {
                res.put('B' + Integer.valueOf(sd.Day_Number__c), sd);
            }
        }
        return res;
    }

    @IsTest
    static void testValidMultiCrewBackToBackAndNonOverlapping() {
        List<Crew_Member__c> crews = getCrewList();
        Shoot_Day__c sdA1 = getShootDaysByProdPrefix().get('A1');
        Date d = sdA1.Shoot_Date__c;

        Assignment__c shiftMid = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );
        // Back-to-back exact End == next Start (12:00 -> 16:00)
        Assignment__c shiftAfter = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(16, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_PROPOSED
        );
        // Back-to-back before exact End == next Start (04:00 -> 08:00)
        Assignment__c shiftBefore = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(4, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );
        // Non-overlapping later shift
        Assignment__c shiftLate = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(17, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(20, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CHECKED_IN
        );
        // Second crew member simultaneously on 08:00 -> 12:00
        Assignment__c otherCrewSameTime = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[1].Id,
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(
            new List<Assignment__c>{ shiftMid, shiftAfter, shiftBefore, shiftLate, otherCrewSameTime },
            false
        );
        Test.stopTest();

        for (Integer i = 0; i < results.size(); i++) {
            System.assertEquals(true, results[i].isSuccess(), 'Valid/back-to-back/multi-crew assignment #' + i + ' must save');
        }
    }

    @IsTest
    static void testExistingConflictsPartialIdenticalContainmentAndOvernight() {
        List<Crew_Member__c> crews = getCrewList();
        Shoot_Day__c sdA1 = getShootDaysByProdPrefix().get('A1');
        Date d = sdA1.Shoot_Date__c;

        Assignment__c baseShift = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(10, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(14, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );
        Assignment__c overnightBase = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(22, 0, 0, 0)),
            Datetime.newInstance(d.addDays(1), Time.newInstance(4, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );
        insert new List<Assignment__c>{ baseShift, overnightBase };

        List<Assignment__c> testBatch = new List<Assignment__c>{
            // 0: Identical interval (10-14) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(10, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(14, 0, 0, 0)), 'Confirmed'),
            // 1: Head partial overlap (09-11) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(9, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0)), 'Confirmed'),
            // 2: Tail partial overlap (13-15) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(13, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(15, 0, 0, 0)), 'Confirmed'),
            // 3: Contained inner interval (11-13) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(13, 0, 0, 0)), 'Proposed'),
            // 4: Covering outer interval (08-16) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(16, 0, 0, 0)), 'Completed'),
            // 5: Overnight conflict (02:00-06:00 next day) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d.addDays(1), Time.newInstance(2, 0, 0, 0)), Datetime.newInstance(d.addDays(1), Time.newInstance(6, 0, 0, 0)), 'Confirmed'),
            // 6: Invalid DateTime window (16:00 -> 15:00) -> fail
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(16, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(15, 0, 0, 0)), 'Confirmed'),
            // 7: Valid overnight back-to-back continuation (04:00 -> 08:00 next day) -> succeed
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d.addDays(1), Time.newInstance(4, 0, 0, 0)), Datetime.newInstance(d.addDays(1), Time.newInstance(8, 0, 0, 0)), 'Confirmed')
        };

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(testBatch, false);
        Test.stopTest();

        for (Integer i = 0; i <= 5; i++) {
            System.assertEquals(false, results[i].isSuccess(), 'Overlap case #' + i + ' must fail');
            System.assert(
                results[i].getErrors()[0].getMessage().contains(CineSlateConstants.ERR_CREW_DOUBLE_BOOKED),
                'Expected generic conflict message on #' + i + ': ' + results[i].getErrors()[0].getMessage()
            );
        }
        System.assertEquals(false, results[6].isSuccess(), 'Invalid assignment window must fail');
        System.assert(results[6].getErrors()[0].getMessage().contains(CineSlateConstants.ERR_ASN_END_BEFORE_START));
        System.assertEquals(true, results[7].isSuccess(), 'Valid overnight back-to-back shift must succeed');
    }

    @IsTest
    static void testSameTransactionCrossProductionAndCrossShootDayConflicts() {
        List<Crew_Member__c> crews = getCrewList();
        Map<String, Shoot_Day__c> sds = getShootDaysByProdPrefix();
        Shoot_Day__c sdA1 = sds.get('A1');
        Shoot_Day__c sdA2 = sds.get('A2');
        Shoot_Day__c sdB1 = sds.get('B1');
        Date d = sdA1.Shoot_Date__c;

        // Same transaction mixed batch:
        // #0: 08:00-12:00 on sdA1 (valid)
        // #1: 11:00-15:00 on sdB1 (same-tx cross-production clash with #0 -> fail!)
        // #2: 12:00-16:00 on sdA1 (back-to-back with #0 -> valid!)
        // #3: 23:00 Day1 -> 07:00 Day2 on sdA1 (valid overnight)
        // #4: 06:30 Day2 -> 10:00 Day2 on sdA2 (cross-shoot-day clash with #3 -> fail!)
        List<Assignment__c> sameTx = new List<Assignment__c>{
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)), 'Confirmed'),
            CineSlateTestDataFactory.buildAssignment(sdB1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(15, 0, 0, 0)), 'Confirmed'),
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)), Datetime.newInstance(d, Time.newInstance(16, 0, 0, 0)), 'Confirmed'),
            CineSlateTestDataFactory.buildAssignment(sdA1.Id, crews[0].Id, Datetime.newInstance(d, Time.newInstance(23, 0, 0, 0)), Datetime.newInstance(d.addDays(1), Time.newInstance(7, 0, 0, 0)), 'Confirmed'),
            CineSlateTestDataFactory.buildAssignment(sdA2.Id, crews[0].Id, Datetime.newInstance(d.addDays(1), Time.newInstance(6, 30, 0, 0)), Datetime.newInstance(d.addDays(1), Time.newInstance(10, 0, 0, 0)), 'Confirmed')
        };

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(sameTx, false);
        Test.stopTest();

        System.assertEquals(true, results[0].isSuccess(), 'First sibling should save');
        System.assertEquals(false, results[1].isSuccess(), 'Same-transaction cross-production overlap must fail');
        System.assertEquals(true, results[2].isSuccess(), 'Back-to-back sibling #2 should save after #1 fails');
        System.assertEquals(true, results[3].isSuccess(), 'Overnight shift on sdA1 should save');
        System.assertEquals(false, results[4].isSuccess(), 'Same-transaction cross-shoot-day overlap must fail');
    }

    @IsTest
    static void testUpdatesResolutionSwapCrewChangeAndSelfExclusion() {
        List<Crew_Member__c> crews = getCrewList();
        Shoot_Day__c sdA1 = getShootDaysByProdPrefix().get('A1');
        Date d = sdA1.Shoot_Date__c;

        Assignment__c a1 = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            'Confirmed'
        );
        Assignment__c a2 = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(13, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(17, 0, 0, 0)),
            'Confirmed'
        );
        Assignment__c aCrew2 = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[1].Id,
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            'Confirmed'
        );
        insert new List<Assignment__c>{ a1, a2, aCrew2 };

        Test.startTest();
        // 1. Non-scheduling field edit must pass without self-conflict and execute 0 trigger SOQL
        Integer qBefore = Limits.getQueries();
        update new Assignment__c(Id = a1.Id, Notes__c = 'Call sheet gear verified', Role_On_Day__c = 'Lead DP');
        System.assertEquals(qBefore, Limits.getQueries(), 'Non-scheduling edit must consume 0 trigger SOQL');

        // 2. Single update causing conflict -> fail
        Database.SaveResult badMove = Database.update(
            new Assignment__c(Id = a2.Id, Start_Time__c = Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0))),
            false
        );
        System.assertEquals(false, badMove.isSuccess(), 'Shifting into another assignment must fail');

        // 3. Valid update moving into adjacent back-to-back window -> succeed
        Datetime a2NewStart = Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0));
        System.assertEquals(
            true,
            Database.update(new Assignment__c(Id = a2.Id, Start_Time__c = a2NewStart), false).isSuccess(),
            'Shifting to back-to-back 12:00-17:00 must succeed'
        );

        // 4. Multi-record time swap in ONE update (a1: 08-12 -> 12-17, a2: 12-17 -> 08-12) -> must succeed
        List<Database.SaveResult> swapRes = Database.update(
            new List<Assignment__c>{
                new Assignment__c(Id = a1.Id, Start_Time__c = a2NewStart, End_Time__c = a2.End_Time__c),
                new Assignment__c(Id = a2.Id, Start_Time__c = a1.Start_Time__c, End_Time__c = a1.End_Time__c)
            },
            false
        );
        System.assertEquals(true, swapRes[0].isSuccess(), 'Batch time swap a1 must succeed');
        System.assertEquals(true, swapRes[1].isSuccess(), 'Batch time swap a2 must succeed');

        // 5. Same-transaction mixed update: a2 unchanged at 08-12, a1 changed from 12-17 -> 10-14 -> a2 ok, a1 blocked
        List<Database.SaveResult> mixedUpd = Database.update(
            new List<Assignment__c>{
                new Assignment__c(Id = a2.Id, Notes__c = 'Keep unchanged slot'),
                new Assignment__c(
                    Id = a1.Id,
                    Start_Time__c = Datetime.newInstance(d, Time.newInstance(10, 0, 0, 0)),
                    End_Time__c = Datetime.newInstance(d, Time.newInstance(14, 0, 0, 0))
                )
            },
            false
        );
        System.assertEquals(true, mixedUpd[0].isSuccess(), 'Unchanged sibling in batch must succeed');
        System.assertEquals(false, mixedUpd[1].isSuccess(), 'Changed sibling conflicting with unchanged sibling must fail');

        // 6. Crew reassignment attempt (Master-Detail non-reparentable in schema) + in-memory Crew reassignment unit test
        Database.SaveResult badReassign = Database.update(new Assignment__c(Id = aCrew2.Id, Crew_Member__c = crews[0].Id), false);
        System.assertEquals(false, badReassign.isSuccess(), 'Reassigning Crew Master-Detail fails cleanly');
        Assignment__c memReassignNew = new Assignment__c(
            Id = aCrew2.Id,
            Shoot_Day__c = sdA1.Id,
            Crew_Member__c = crews[0].Id,
            Start_Time__c = Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            End_Time__c = Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            Status__c = 'Confirmed'
        );
        Assignment__c memReassignOld = new Assignment__c(
            Id = aCrew2.Id,
            Crew_Member__c = crews[1].Id,
            Start_Time__c = memReassignNew.Start_Time__c,
            End_Time__c = memReassignNew.End_Time__c,
            Status__c = 'Confirmed'
        );
        AssignmentService.validateAssignments(
            new List<Assignment__c>{ memReassignNew },
            new Map<Id, Assignment__c>{ aCrew2.Id => memReassignOld }
        );
        System.assertEquals(1, memReassignNew.getErrors().size(), 'In-memory crew reassignment clash must attach error');
        Test.stopTest();
    }

    @IsTest
    static void testStatusesCancelledNoShowRevivalAndBatchReclaim() {
        List<Crew_Member__c> crews = getCrewList();
        Shoot_Day__c sdA1 = getShootDaysByProdPrefix().get('A1');
        Date d = sdA1.Shoot_Date__c;

        Assignment__c active1 = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );
        Assignment__c active2Later = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(14, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(18, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED
        );
        // Cancelled & No-Show can coexist in the same occupied slot (08-12)
        Assignment__c cancelledSlot = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_CANCELLED
        );
        Assignment__c noShowSlot = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(9, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0)),
            CineSlateConstants.ASSIGNMENT_STATUS_NO_SHOW
        );

        Test.startTest();
        insert new List<Assignment__c>{ active1, active2Later, cancelledSlot, noShowSlot };

        // Reviving No-Show into active slot 08-12 must fail
        System.assertEquals(
            false,
            Database.update(
                new Assignment__c(Id = noShowSlot.Id, Status__c = CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED),
                false
            ).isSuccess(),
            'Reviving No-Show onto active slot must fail'
        );

        // Batch cancel active1 + move active2Later into freed 08-12 in ONE transaction -> succeed!
        List<Database.SaveResult> reclaimRes = Database.update(
            new List<Assignment__c>{
                new Assignment__c(Id = active1.Id, Status__c = CineSlateConstants.ASSIGNMENT_STATUS_CANCELLED),
                new Assignment__c(
                    Id = active2Later.Id,
                    Start_Time__c = Datetime.newInstance(d, Time.newInstance(8, 0, 0, 0)),
                    End_Time__c = Datetime.newInstance(d, Time.newInstance(12, 0, 0, 0))
                )
            },
            false
        );
        System.assertEquals(true, reclaimRes[0].isSuccess(), 'Cancelling active1 in batch must succeed: ' + reclaimRes[0].getErrors());
        System.assertEquals(true, reclaimRes[1].isSuccess(), 'Moving active2Later into newly cancelled slot in same tx must succeed: ' + reclaimRes[1].getErrors());
        Test.stopTest();
    }

    @IsTest
    static void testBulk200AssignmentsAndMixedPartialSuccess() {
        List<Crew_Member__c> crews = getCrewList();
        Shoot_Day__c sdA1 = getShootDaysByProdPrefix().get('A1');
        Date baseD = sdA1.Shoot_Date__c;

        // 185 back-to-back non-overlapping 2-hour shifts across 2 crews + 15 intentional overlaps
        List<Assignment__c> batch = new List<Assignment__c>();
        Datetime cursor0 = Datetime.newInstance(baseD, Time.newInstance(0, 0, 0, 0));
        for (Integer i = 0; i < 185; i++) {
            Id crewId = (Math.mod(i, 2) == 0) ? crews[0].Id : crews[1].Id;
            Datetime sDt = cursor0.addHours(i * 2);
            Datetime eDt = sDt.addHours(2);
            batch.add(CineSlateTestDataFactory.buildAssignment(sdA1.Id, crewId, sDt, eDt, 'Confirmed'));
        }
        for (Integer j = 0; j < 15; j++) {
            Id crewId = (Math.mod(j, 2) == 0) ? crews[0].Id : crews[1].Id;
            Datetime conflictStart = cursor0.addHours(j * 2).addMinutes(30);
            batch.add(
                CineSlateTestDataFactory.buildAssignment(
                    sdA1.Id,
                    crewId,
                    conflictStart,
                    conflictStart.addHours(1),
                    'Confirmed'
                )
            );
        }
        System.assertEquals(200, batch.size());

        Test.startTest();
        Integer qBefore = Limits.getQueries();
        List<Database.SaveResult> insertRes = Database.insert(batch, false);
        Integer qAfterInsert = Limits.getQueries();

        Integer ok = 0;
        Integer fail = 0;
        List<Assignment__c> toUpdate = new List<Assignment__c>();
        for (Integer i = 0; i < insertRes.size(); i++) {
            if (insertRes[i].isSuccess()) {
                ok++;
                toUpdate.add(
                    new Assignment__c(
                        Id = batch[i].Id,
                        Start_Time__c = batch[i].Start_Time__c.addMinutes(10),
                        End_Time__c = batch[i].End_Time__c.addMinutes(-10)
                    )
                );
            } else {
                fail++;
            }
        }
        System.assertEquals(185, ok, 'All 185 valid bulk assignments must save');
        System.assertEquals(15, fail, 'All 15 overlapping bulk assignments must fail');
        System.assert((qAfterInsert - qBefore) <= 4, '200-row insert SOQL used: ' + (qAfterInsert - qBefore));

        List<Database.SaveResult> updRes = Database.update(toUpdate, false);
        Integer qAfterUpdate = Limits.getQueries();
        Test.stopTest();

        for (Database.SaveResult ur : updRes) {
            System.assertEquals(true, ur.isSuccess(), '185-row bulk non-overlapping update must succeed: ' + ur.getErrors());
        }
        System.assert((qAfterUpdate - qAfterInsert) <= 4, '185-row update SOQL used: ' + (qAfterUpdate - qAfterInsert));
    }

    @IsTest
    static void testRestrictedSchedulerCrossProductionConflictGenericMessage() {
        User adminU;
        User schedU;
        for (User u : [SELECT Id, LastName FROM User WHERE Email LIKE '%@cineslatem3.invalid']) {
            if (u.LastName.contains('Persona_adm_')) adminU = u;
            else if (u.LastName.contains('Persona_sch_')) schedU = u;
        }
        Map<String, Shoot_Day__c> sds = getShootDaysByProdPrefix();
        Shoot_Day__c sdPrivateA = sds.get('A1');
        Shoot_Day__c sdSharedB = sds.get('B1');
        List<Crew_Member__c> crews = getCrewList();
        Date d = sdPrivateA.Shoot_Date__c;

        Assignment__c hiddenA = CineSlateTestDataFactory.buildAssignment(
            sdPrivateA.Id,
            crews[0].Id,
            Datetime.newInstance(d, Time.newInstance(9, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(13, 0, 0, 0)),
            'Confirmed'
        );
        System.runAs(adminU) {
            insert hiddenA;
        }

        Test.startTest();
        System.runAs(schedU) {
            // Confirm private sharing hides sdPrivateA's assignment from schedU
            System.assertEquals(
                0,
                [SELECT COUNT() FROM Assignment__c WHERE Shoot_Day__c = :sdPrivateA.Id],
                'Scheduler must not see assignments on unshared Private Production'
            );

            // Attempt conflicting booking on shared Production B
            Assignment__c overlapOnB = CineSlateTestDataFactory.buildAssignment(
                sdSharedB.Id,
                crews[0].Id,
                Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0)),
                Datetime.newInstance(d, Time.newInstance(15, 0, 0, 0)),
                'Confirmed'
            );
            Database.SaveResult res = Database.insert(overlapOnB, false);
            System.assertEquals(false, res.isSuccess(), 'Restricted user must still be blocked from double-booking');

            String msg = res.getErrors()[0].getMessage();
            System.assert(msg.contains(CineSlateConstants.ERR_CREW_DOUBLE_BOOKED));
            System.assert(!msg.contains('ProdA'), 'Error message must not leak confidential Production name');
            System.assert(!msg.contains(String.valueOf(hiddenA.Id)), 'Error message must not leak confidential record Id');
        }
        Test.stopTest();
    }

    @IsTest
    static void testDefensiveGuardsAndMissingCrewLock() {
        List<Crew_Member__c> crews = getCrewList();
        Shoot_Day__c sdA1 = getShootDaysByProdPrefix().get('A1');
        Date d = sdA1.Shoot_Date__c;

        Test.startTest();
        AssignmentService.validateAssignments(null, null);
        AssignmentService.validateAssignments(new List<Assignment__c>{ null }, null);
        AssignmentTriggerHandler.run();
        AssignmentTriggerHandler.handleBeforeInsert(new List<Assignment__c>());
        AssignmentTriggerHandler.handleBeforeUpdate(new List<Assignment__c>(), new Map<Id, Assignment__c>());

        // Blank status/crew defensive bypass (Salesforce required-field check handles missing values after trigger)
        Assignment__c incomplete = new Assignment__c(Shoot_Day__c = sdA1.Id);
        AssignmentService.validateAssignments(new List<Assignment__c>{ incomplete }, null);

        // Deleted crew lock-empty defensive branch
        Id deletedCrewId = crews[1].Id;
        delete crews[1];
        Assignment__c ghostCrewAsn = CineSlateTestDataFactory.buildAssignment(
            sdA1.Id,
            deletedCrewId,
            Datetime.newInstance(d, Time.newInstance(9, 0, 0, 0)),
            Datetime.newInstance(d, Time.newInstance(11, 0, 0, 0)),
            'Confirmed'
        );
        AssignmentService.validateAssignments(new List<Assignment__c>{ ghostCrewAsn }, null);
        Test.stopTest();
    }
}
