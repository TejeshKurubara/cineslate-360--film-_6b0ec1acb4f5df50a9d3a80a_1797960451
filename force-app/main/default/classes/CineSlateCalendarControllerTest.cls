/**
 * @description Comprehensive unit, security, sharing, overnight, search, and bulk tests
 *              for Milestone 4 CineSlateCalendarController.
 */
@IsTest
private class CineSlateCalendarControllerTest {
    private static final String TEST_TAG = 'M4CalTest';

    @TestSetup
    static void setupTestData() {
        User ownerUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        User adminUser = CineSlateTestDataFactory.buildPlatformUser('adm');
        User financeUser = CineSlateTestDataFactory.buildPlatformUser('fin');
        User schedulerUser = CineSlateTestDataFactory.buildPlatformUser('sch');
        User crewUser = CineSlateTestDataFactory.buildPlatformUser('crw');
        User unauthUser = CineSlateTestDataFactory.buildPlatformUser('una');
        insert new List<User>{ adminUser, financeUser, schedulerUser, crewUser, unauthUser };

        CineSlateTestDataFactory.assignPermissionSet(adminUser.Id, 'CineSlate_Production_Admin');
        CineSlateTestDataFactory.assignPermissionSet(financeUser.Id, 'CineSlate_Finance_Controller');
        CineSlateTestDataFactory.assignPermissionSet(schedulerUser.Id, 'CineSlate_Scheduler_Coordinator');
        CineSlateTestDataFactory.assignPermissionSet(crewUser.Id, 'CineSlate_Crew_Read_Only');

        // Run non-setup DML inside owner context to avoid MIXED_DML_OPERATION.
        System.runAs(ownerUser) {
            Location__c studioLoc = CineSlateTestDataFactory.buildLocation('StudioStage', false);
            studioLoc.OwnerId = adminUser.Id;
            Location__c pierLoc = CineSlateTestDataFactory.buildLocation('HarborPier', false);
            pierLoc.OwnerId = adminUser.Id;
            insert new List<Location__c>{ studioLoc, pierLoc };

            Production__c prodAlpha = CineSlateTestDataFactory.buildProduction(
                TEST_TAG + ' Alpha',
                Date.newInstance(2027, 1, 25),
                Date.newInstance(2027, 3, 15),
                adminUser.Id
            );
            prodAlpha.OwnerId = adminUser.Id;
            prodAlpha.Total_Budget__c = 400000;
            prodAlpha.Status__c = 'Principal Photography';

            Production__c prodPrivate = CineSlateTestDataFactory.buildProduction(
                TEST_TAG + ' Confidential',
                Date.newInstance(2027, 2, 1),
                Date.newInstance(2027, 2, 28),
                adminUser.Id
            );
            prodPrivate.OwnerId = adminUser.Id;
            prodPrivate.Total_Budget__c = 900000;
            prodPrivate.Status__c = 'Development';
            insert new List<Production__c>{ prodAlpha, prodPrivate };

            // Grant explicit manual Production__Share for prodAlpha only; leave prodPrivate unshared.
            // Location__c and Crew_Member__c already have Public Read Only OWD.
            CineSlateTestDataFactory.shareProduction(prodAlpha.Id, financeUser.Id, 'Edit');
            CineSlateTestDataFactory.shareProduction(prodAlpha.Id, schedulerUser.Id, 'Edit');
            CineSlateTestDataFactory.shareProduction(prodAlpha.Id, crewUser.Id, 'Read');

            Crew_Member__c dpCrew = CineSlateTestDataFactory.buildCrewMember('JordanDP', true, adminUser.Id);
            dpCrew.OwnerId = adminUser.Id;
            dpCrew.Department__c = 'Camera';
            dpCrew.Primary_Role__c = 'Director of Photography';

            Crew_Member__c gafferCrew = CineSlateTestDataFactory.buildCrewMember('MayaGaffer', true, crewUser.Id);
            gafferCrew.OwnerId = adminUser.Id;
            gafferCrew.Department__c = 'Lighting & Grip';
            gafferCrew.Primary_Role__c = 'Gaffer';
            insert new List<Crew_Member__c>{ dpCrew, gafferCrew };

            insert new Expense__c(
                Production__c = prodAlpha.Id,
                Category__c = 'Camera & Grip Equipment',
                Description__c = 'M4 Command Center Camera Package',
                Expense_Date__c = Date.newInstance(2027, 2, 10),
                Amount__c = 340000,
                Approval_Status__c = 'Approved',
                Receipt_Attached__c = true,
                Vendor_Name__c = 'Panavision Synthetic'
            );

            // Shoot 1: Standard daytime shoot inside week window
            Shoot_Day__c dayShoot = CineSlateTestDataFactory.buildShootDay(
                prodAlpha.Id,
                1,
                Date.newInstance(2027, 2, 10),
                Datetime.newInstance(2027, 2, 10, 8, 0, 0),
                Datetime.newInstance(2027, 2, 10, 18, 0, 0),
                'Scheduled'
            );
            dayShoot.Primary_Location__c = studioLoc.Id;
            dayShoot.Unit_Type__c = 'Main Unit';
            dayShoot.Scene_Numbers__c = '12A, 14';
            dayShoot.Shoot_Notes__c = 'Rig rain towers before sunset';

            // Shoot 2: Overnight shoot spilling across Jan 31 -> Feb 1 boundary
            Shoot_Day__c overnightBoundaryShoot = CineSlateTestDataFactory.buildShootDay(
                prodAlpha.Id,
                2,
                Date.newInstance(2027, 1, 31),
                Datetime.newInstance(2027, 1, 31, 21, 0, 0),
                Datetime.newInstance(2027, 2, 1, 5, 0, 0),
                'In Progress'
            );
            overnightBoundaryShoot.Primary_Location__c = pierLoc.Id;
            overnightBoundaryShoot.Unit_Type__c = 'Second Unit';
            overnightBoundaryShoot.Scene_Numbers__c = '22N';

            // Shoot 3: Draft shoot on private production
            Shoot_Day__c secretShoot = CineSlateTestDataFactory.buildShootDay(
                prodPrivate.Id,
                1,
                Date.newInstance(2027, 2, 12),
                Datetime.newInstance(2027, 2, 12, 9, 0, 0),
                Datetime.newInstance(2027, 2, 12, 17, 0, 0),
                'Draft'
            );

            insert new List<Shoot_Day__c>{ dayShoot, overnightBoundaryShoot, secretShoot };

            // Assignments: Confirmed DP, Cancelled Gaffer on same day, Checked In DP on overnight
            Assignment__c asnConfirmed = CineSlateTestDataFactory.buildAssignment(
                dayShoot.Id,
                dpCrew.Id,
                Datetime.newInstance(2027, 2, 10, 8, 0, 0),
                Datetime.newInstance(2027, 2, 10, 18, 0, 0),
                'Confirmed'
            );
            asnConfirmed.Role_On_Day__c = 'Director of Photography';

            Assignment__c asnCancelled = CineSlateTestDataFactory.buildAssignment(
                dayShoot.Id,
                gafferCrew.Id,
                Datetime.newInstance(2027, 2, 10, 8, 0, 0),
                Datetime.newInstance(2027, 2, 10, 18, 0, 0),
                'Cancelled'
            );
            asnCancelled.Role_On_Day__c = 'Gaffer';

            Assignment__c asnOvernight = CineSlateTestDataFactory.buildAssignment(
                overnightBoundaryShoot.Id,
                dpCrew.Id,
                Datetime.newInstance(2027, 1, 31, 21, 0, 0),
                Datetime.newInstance(2027, 2, 1, 5, 0, 0),
                'Checked In'
            );
            asnOvernight.Role_On_Day__c = 'Director of Photography';

            insert new List<Assignment__c>{ asnConfirmed, asnCancelled, asnOvernight };
        }
    }

    @IsTest
    static void testAdminContextMonthlyAndOvernightBoundary() {
        User adminUser = getUserByLastName('Persona_adm_1');

        System.runAs(adminUser) {
            Test.startTest();
            CineSlateCalendarController.CalendarContextResult ctx =
                CineSlateCalendarController.getCalendarContext();
            CineSlateCalendarController.CalendarDataResult febOnly =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 1),
                    Date.newInstance(2027, 2, 28),
                    null,
                    null,
                    'ALL',
                    null
                );
            Test.stopTest();

            System.assertEquals(true, ctx.canViewBudget, 'Admin should view Production budgets');
            System.assertEquals(true, ctx.canViewExpenses, 'Admin should view Expenses');
            System.assertEquals(2, ctx.productions.size(), 'Admin should see both test Productions');
            System.assert(ctx.shootStatuses.size() >= 6, 'Picklist options should populate from Shoot_Day__c.Status__c');
            System.assert(String.isNotBlank(ctx.timeZoneId), 'Timezone ID should populate');

            // Feb 1..28 must catch BOTH Feb 10, Feb 12 AND the Jan 31 -> Feb 1 overnight spill!
            System.assertEquals(3, febOnly.totalEvents, 'Overnight boundary plus Feb shoots must return');
            System.assertEquals(1, febOnly.overnightCount, 'Overnight boundary event must be flagged');

            CineSlateCalendarController.ShootDayEventDTO overnightDto = febOnly.events[0];
            System.assertEquals(true, overnightDto.isOvernight, 'Jan 31 -> Feb 1 event must flag isOvernight');
            System.assertEquals('2027-01-31', overnightDto.startDateKey, 'Start key should reflect Jan 31');
            System.assertEquals('2027-02-01', overnightDto.endDateKey, 'End key should reflect Feb 1');
            System.assert(overnightDto.timeWindowLabel.contains('(+1d)'), 'Overnight window label should show (+1d)');
        }
    }

    @IsTest
    static void testWeeklyProductionCrewStatusAndSearchFilters() {
        User adminUser = getUserByLastName('Persona_adm_1');
        Production__c alpha = [SELECT Id FROM Production__c WHERE Name LIKE '%Alpha%' LIMIT 1];
        Crew_Member__c dpCrew = [SELECT Id FROM Crew_Member__c WHERE Name LIKE '%JordanDP%' LIMIT 1];
        Crew_Member__c gafferCrew = [SELECT Id FROM Crew_Member__c WHERE Name LIKE '%MayaGaffer%' LIMIT 1];

        System.runAs(adminUser) {
            Test.startTest();
            // Weekly window filtered by Production + Status + Search on Crew Role
            CineSlateCalendarController.CalendarDataResult filteredDp =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 7),
                    Date.newInstance(2027, 2, 13),
                    alpha.Id,
                    dpCrew.Id,
                    'Scheduled',
                    'Photography'
                );

            // Cancelled assignment should exclude MayaGaffer from active crew filter
            CineSlateCalendarController.CalendarDataResult cancelledCrewFilter =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 7),
                    Date.newInstance(2027, 2, 13),
                    alpha.Id,
                    gafferCrew.Id,
                    'ALL',
                    null
                );

            // Search miss returns empty cleanly
            CineSlateCalendarController.CalendarDataResult searchMiss =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 1),
                    Date.newInstance(2027, 2, 28),
                    null,
                    null,
                    null,
                    'NonExistentSceneTokenXYZ'
                );

            // Search hit directly on Shoot Day / Shoot Notes plus >100-char query truncation
            CineSlateCalendarController.CalendarDataResult searchHit =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 1),
                    Date.newInstance(2027, 2, 28),
                    null,
                    null,
                    null,
                    'rain towers'
                );
            CineSlateCalendarController.CalendarDataResult longSearchMiss =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 1),
                    Date.newInstance(2027, 2, 28),
                    null,
                    null,
                    null,
                    'x'.repeat(115)
                );

            // Empty date window and crew member with no assignments in window
            CineSlateCalendarController.CalendarDataResult emptyWindow =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 8, 1),
                    Date.newInstance(2027, 8, 31),
                    null,
                    null,
                    null,
                    null
                );
            CineSlateCalendarController.CalendarDataResult crewEmptyWindow =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 8, 1),
                    Date.newInstance(2027, 8, 31),
                    null,
                    dpCrew.Id,
                    null,
                    null
                );

            Test.stopTest();

            System.assertEquals(1, filteredDp.totalEvents, 'Matching shoot should return');
            System.assertEquals(1, filteredDp.totalAssignments, 'Cancelled assignment excluded from active count');
            System.assertEquals(2, filteredDp.events[0].assignments.size(), 'Both assignment rows shown in card breakdown');
            System.assertEquals(0, cancelledCrewFilter.totalEvents, 'Cancelled-only crew filter returns zero shoot days');
            System.assertEquals(0, searchMiss.totalEvents, 'Unmatched search should return empty result cleanly');
            System.assertEquals(1, searchHit.totalEvents, 'Direct shoot note search should match');
            System.assertEquals(0, longSearchMiss.totalEvents, 'Overlength search term should truncate safely');
            System.assertEquals(0, emptyWindow.totalEvents, 'Empty month returns zero events');
            System.assertEquals(0, crewEmptyWindow.totalEvents, 'Crew filter on empty month returns zero events');
        }
    }

    @IsTest
    static void testSchedulerAndCrewFlsAndPrivateSharingIsolation() {
        User financeUser = getUserByLastName('Persona_fin_2');
        User schedulerUser = getUserByLastName('Persona_sch_3');
        User crewUser = getUserByLastName('Persona_crw_4');

        System.runAs(financeUser) {
            CineSlateCalendarController.CommandCenterResult finCmd =
                CineSlateCalendarController.getCommandCenterSummary();
            System.assertEquals(true, finCmd.canViewBudget, 'Finance must view budget overview');
            System.assertEquals(1, finCmd.totalProductions, 'Finance sees only shared Production Alpha');
            System.assertEquals(400000, finCmd.totalBudget, 'Finance sees shared Production budget total');
            System.assertEquals(340000, finCmd.totalActualSpend, 'Finance sees rolled-up actual spend');
            System.assertEquals(60000, finCmd.totalRemainingBudget, 'Finance sees remaining balance');
            System.assertEquals(85.00, finCmd.overallUtilizationPct, 'Finance sees exact 85% utilization');
            System.assertEquals(1, finCmd.budgetAlertCount, 'Warning budget alert should be counted');
        }

        System.runAs(schedulerUser) {
            CineSlateCalendarController.CommandCenterResult schCmd =
                CineSlateCalendarController.getCommandCenterSummary();
            CineSlateCalendarController.CalendarDataResult schCal =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 1),
                    Date.newInstance(2027, 2, 28),
                    null,
                    null,
                    null,
                    null
                );

            System.assertEquals(false, schCmd.canViewBudget, 'Scheduler must NOT see financial metrics');
            System.assertEquals(null, schCmd.totalBudget, 'Budget total must remain null for Scheduler');
            System.assertEquals(null, schCmd.totalRemainingBudget, 'Remaining budget must remain null for Scheduler');
            System.assertEquals(1, schCmd.totalProductions, 'Private unshared Production must remain hidden');
            System.assertEquals(null, schCmd.productions[0].totalBudget, 'DTO budget must remain null');
            System.assertEquals(2, schCal.totalEvents, 'Private shoot must NOT be returned to Scheduler');
        }

        System.runAs(crewUser) {
            CineSlateCalendarController.CalendarContextResult crewCtx =
                CineSlateCalendarController.getCalendarContext();
            CineSlateCalendarController.CommandCenterResult crewCmd =
                CineSlateCalendarController.getCommandCenterSummary();

            System.assertEquals(false, crewCtx.canViewBudget, 'Crew Read Only must NOT view budgets');
            System.assertEquals(false, crewCtx.canViewExpenses, 'Crew Read Only must NOT view expenses');
            System.assertEquals(1, crewCmd.totalProductions, 'Crew Read Only sees only shared Production');
            System.assertEquals(null, crewCmd.overallUtilizationPct, 'Utilization must stay null for Crew Read Only');
        }
    }

    @IsTest
    static void testNegativeValidationAndUnauthorizedAccess() {
        User adminUser = getUserByLastName('Persona_adm_1');
        User unauthUser = getUserByLastName('Persona_una_5');

        System.runAs(adminUser) {
            Boolean threwInverted = false;
            try {
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 20),
                    Date.newInstance(2027, 2, 10),
                    null,
                    null,
                    null,
                    null
                );
            } catch (AuraHandledException ex) {
                threwInverted = ex.getMessage().contains('valid date range');
            }
            System.assertEquals(true, threwInverted, 'Inverted date range must fail cleanly');

            Boolean threwOversized = false;
            try {
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 1, 1),
                    Date.newInstance(2027, 6, 1),
                    null,
                    null,
                    null,
                    null
                );
            } catch (AuraHandledException ex) {
                threwOversized = ex.getMessage().contains('valid date range');
            }
            System.assertEquals(true, threwOversized, 'Excessively wide range > 95 days must fail cleanly');

            Boolean threwMissingStart = false;
            try {
                CineSlateCalendarController.getCalendarData(null, Date.newInstance(2027, 2, 1), null, null, null, null);
            } catch (AuraHandledException ex) {
                threwMissingStart = ex.getMessage().contains('valid date range');
            }
            System.assertEquals(true, threwMissingStart, 'Null startDate must fail cleanly');
        }

        System.runAs(unauthUser) {
            Boolean deniedContext = false;
            try {
                CineSlateCalendarController.getCalendarContext();
            } catch (AuraHandledException ex) {
                deniedContext = ex.getMessage().contains('Insufficient CineSlate permissions');
            }
            System.assertEquals(true, deniedContext, 'User without CineSlate permissions must be rejected');

            Boolean deniedData = false;
            try {
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 2, 1),
                    Date.newInstance(2027, 2, 28),
                    null,
                    null,
                    null,
                    null
                );
            } catch (AuraHandledException ex) {
                deniedData = ex.getMessage().contains('Insufficient CineSlate permissions');
            }
            System.assertEquals(true, deniedData, 'Unauthorized calendar data call must be rejected');

            Boolean deniedSummary = false;
            try {
                CineSlateCalendarController.getCommandCenterSummary();
            } catch (AuraHandledException ex) {
                deniedSummary = ex.getMessage().contains('Insufficient CineSlate permissions');
            }
            System.assertEquals(true, deniedSummary, 'Unauthorized command center call must be rejected');
        }
    }

    @IsTest
    static void testBulkTwoHundredShootDaysAndAssignments() {
        User adminUser = getUserByLastName('Persona_adm_1');
        System.runAs(adminUser) {
            Production__c bulkProd = CineSlateTestDataFactory.buildProduction(
                'BulkProd',
                Date.newInstance(2027, 5, 1),
                Date.newInstance(2027, 7, 30),
                adminUser.Id
            );
            insert bulkProd;

            List<Crew_Member__c> crewPool = new List<Crew_Member__c>();
            for (Integer c = 0; c < 10; c++) {
                crewPool.add(CineSlateTestDataFactory.buildCrewMember('BulkCrew' + c, true, null));
            }
            insert crewPool;

            // Create 205 Shoot Days within an 80-day window (up to 3 units per day)
            List<Shoot_Day__c> bulkDays = new List<Shoot_Day__c>();
            Date baseDate = Date.newInstance(2027, 5, 1);
            for (Integer i = 0; i < 205; i++) {
                Date d = baseDate.addDays(Math.mod(i, 70));
                Integer unitSlot = i / 70;
                Datetime st = Datetime.newInstance(d, Time.newInstance(6 + unitSlot, 0, 0, 0));
                Datetime et = st.addHours(4);
                Shoot_Day__c sd = CineSlateTestDataFactory.buildShootDay(
                    bulkProd.Id,
                    i + 1,
                    d,
                    st,
                    et,
                    'Scheduled'
                );
                sd.Unit_Type__c = 'Main Unit';
                bulkDays.add(sd);
            }
            insert bulkDays;

            // Create 205 non-overlapping Assignments across the 10 crew members
            List<Assignment__c> bulkAssignments = new List<Assignment__c>();
            for (Integer i = 0; i < 205; i++) {
                Date d = baseDate.addDays(Math.mod(i, 70));
                Integer crewIdx = Math.mod(i / 70, 10);
                Datetime st = Datetime.newInstance(d, Time.newInstance(7 + (i / 70) * 3, 0, 0, 0));
                bulkAssignments.add(
                    CineSlateTestDataFactory.buildAssignment(
                        bulkDays[i].Id,
                        crewPool[crewIdx].Id,
                        st,
                        st.addHours(2),
                        'Confirmed'
                    )
                );
            }
            insert bulkAssignments;

            Test.startTest();
            CineSlateCalendarController.CalendarDataResult res =
                CineSlateCalendarController.getCalendarData(
                    Date.newInstance(2027, 5, 1),
                    Date.newInstance(2027, 7, 15),
                    bulkProd.Id,
                    null,
                    null,
                    null
                );
            CineSlateCalendarController.CommandCenterResult cmd =
                CineSlateCalendarController.getCommandCenterSummary();
            Integer soqlUsed = Limits.getQueries();
            Test.stopTest();

            System.assertEquals(205, res.totalEvents, 'All 205 Shoot Days should return in bounded query');
            System.assertEquals(205, res.totalAssignments, 'All 205 active Assignments should aggregate cleanly');
            System.assert(soqlUsed < 20, 'Bulk calendar + Command Center queries must stay well below SOQL limits');
            System.assert(cmd.totalShootDays >= 205, 'Command Center totalShootDays must include bulk shoots');
        }
    }

    private static User getUserByLastName(String lastNameToken) {
        return [SELECT Id FROM User WHERE LastName = :lastNameToken LIMIT 1];
    }
}
