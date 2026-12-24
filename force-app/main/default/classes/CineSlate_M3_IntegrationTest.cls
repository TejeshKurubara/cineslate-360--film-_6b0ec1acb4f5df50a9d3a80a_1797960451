/**
 * @description End-to-end integration test verifying coexistence of Milestone 1 schema/VRs,
 *              Milestone 2 Flows & Expense Approval, Milestone 3 Apex Triggers/Services,
 *              and untouched Train Booking metadata.
 */
@IsTest(SeeAllData=false)
private class CineSlate_M3_IntegrationTest {
    @IsTest
    static void testM1M2M3CoexistenceAndTrainBookingPreservation() {
        User adminU = CineSlateTestDataFactory.buildPlatformUser('m3int');
        insert adminU;
        CineSlateTestDataFactory.assignPermissionSet(adminU.Id, 'CineSlate_Production_Admin');

        Date baseDate = Date.today().addDays(5);

        Test.startTest();
        System.runAs(adminU) {
            // 1. Verify Flow activation ownership boundary: Clash Flow remains Draft, others Active
            Map<String, Boolean> expectedFlowStates = new Map<String, Boolean>{
                'CineSlate_Assignment_Clash_Prevention' => false,
                'CineSlate_Crew_Email_Normalization' => true,
                'CineSlate_Production_Budget_Control' => true,
                'CineSlate_Shoot_Day_Prep' => true,
                'CineSlate_Expense_Submission_Prep' => true,
                'CineSlate_Expense_Approval_Sync' => true,
                'CineSlate_Shoot_Day_Call_Sheet_Reminder' => true,
                'Passenger_Registration_Flow' => true
            };
            for (FlowDefinitionView fdv : [
                SELECT ApiName, IsActive
                FROM FlowDefinitionView
                WHERE ApiName IN :expectedFlowStates.keySet()
            ]) {
                System.assertEquals(
                    expectedFlowStates.get(fdv.ApiName),
                    fdv.IsActive,
                    'Unexpected Flow activation state for ' + fdv.ApiName
                );
            }

            // 2. Insert Production (M3 ProductionTrigger) + Crew (M2 Email Normalization Flow)
            Production__c prod = CineSlateTestDataFactory.buildProduction('Integ', baseDate, baseDate.addDays(20), adminU.Id);
            prod.Total_Budget__c = 10000;
            Crew_Member__c crew = CineSlateTestDataFactory.buildCrewMember('IntCrew', true, adminU.Id);
            crew.Email__c = '  M3.Integ@CineSlateM3.INVALID  ';
            insert prod;
            insert crew;

            System.assertEquals(
                'm3.integ@cineslatem3.invalid',
                [SELECT Email_Normalized__c FROM Crew_Member__c WHERE Id = :crew.Id].Email_Normalized__c,
                'M2 Crew Email Normalization Flow must run alongside M3'
            );

            // 3. Shoot Day (M3 CallSheetService + M1 VRs + M2 Prep Flow)
            Shoot_Day__c sd = CineSlateTestDataFactory.buildShootDay(
                prod.Id,
                1,
                baseDate.addDays(2),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(8, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(18, 0, 0, 0)),
                'Scheduled'
            );
            insert sd;

            // 4. Assignments: valid + overlapping rejection + back-to-back + roll-ups
            Assignment__c aValid = CineSlateTestDataFactory.buildAssignment(
                sd.Id,
                crew.Id,
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(8, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(12, 0, 0, 0)),
                'Confirmed'
            );
            insert aValid;

            Assignment__c aClash = CineSlateTestDataFactory.buildAssignment(
                sd.Id,
                crew.Id,
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(10, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(14, 0, 0, 0)),
                'Confirmed'
            );
            System.assertEquals(false, Database.insert(aClash, false).isSuccess(), 'M3 clash prevention must reject overlap');

            Assignment__c aBackToBack = CineSlateTestDataFactory.buildAssignment(
                sd.Id,
                crew.Id,
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(12, 0, 0, 0)),
                Datetime.newInstance(baseDate.addDays(2), Time.newInstance(16, 0, 0, 0)),
                'Confirmed'
            );
            insert aBackToBack;

            System.assertEquals(2, [SELECT Assigned_Crew_Count__c FROM Shoot_Day__c WHERE Id = :sd.Id].Assigned_Crew_Count__c);
            System.assertEquals(2, [SELECT Active_Assignment_Count__c FROM Crew_Member__c WHERE Id = :crew.Id].Active_Assignment_Count__c);

            // 5. Parent narrowing guard coexists after Assignments exist
            prod.Start_Date__c = baseDate.addDays(3);
            System.assertEquals(false, Database.update(prod, false).isSuccess(), 'Parent narrowing inside Shoot Day must fail');

            // 6. M2 Expense Submission Prep + Budget Control Flow coexist cleanly
            prod.Start_Date__c = baseDate;
            Expense__c exp = new Expense__c(
                Production__c = prod.Id,
                Shoot_Day__c = sd.Id,
                Crew_Member__c = crew.Id,
                Description__c = 'M3 Coexistence Budget Check',
                Category__c = 'Camera & Grip Equipment',
                Expense_Date__c = baseDate.addDays(2),
                Amount__c = 8500,
                Approval_Status__c = 'Approved',
                Receipt_Attached__c = true
            );
            insert exp;

            Production__c prodAfterBudget = [SELECT Budget_Alert_Status__c, Total_Shoot_Days__c FROM Production__c WHERE Id = :prod.Id];
            System.assertEquals('Warning', prodAfterBudget.Budget_Alert_Status__c, 'M2 Budget Control Flow must escalate to Warning');
            System.assertEquals(1, prodAfterBudget.Total_Shoot_Days__c);
        }
        Test.stopTest();
    }
}
