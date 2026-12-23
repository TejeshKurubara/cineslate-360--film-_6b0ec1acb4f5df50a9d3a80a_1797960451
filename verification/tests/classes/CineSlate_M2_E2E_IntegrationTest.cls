@isTest
private class CineSlate_M2_E2E_IntegrationTest {
    private static final String TEST_DOMAIN = '@cineslatem2e.invalid';
    private static final String PROD_TZ = 'America/Los_Angeles';

    private static User buildUser(Id profileId, String tag, Boolean isActive) {
        String uniq = String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(6);
        String key = 'm2e_' + tag + '_' + uniq;
        return new User(
            FirstName = 'Test',
            LastName = 'E2E ' + tag,
            Alias = ('e' + tag).left(8),
            Email = key + TEST_DOMAIN,
            Username = key + '.verify@cineslatem2e.invalid',
            ProfileId = profileId,
            TimeZoneSidKey = PROD_TZ,
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive = isActive
        );
    }

    @testSetup
    static void setupPersonas() {
        Id platProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User' LIMIT 1].Id;
        Map<String, Id> psMap = new Map<String, Id>();
        for (PermissionSet ps : [
            SELECT Id, Name
            FROM PermissionSet
            WHERE Name IN (
                'CineSlate_Production_Admin',
                'CineSlate_Finance_Controller',
                'CineSlate_Scheduler_Coordinator',
                'CineSlate_Crew_Read_Only'
            )
        ]) {
            psMap.put(ps.Name, ps.Id);
        }
        Map<String, Id> grpMap = new Map<String, Id>();
        for (Group g : [
            SELECT Id, DeveloperName
            FROM Group
            WHERE Type = 'Regular'
              AND DeveloperName IN ('CineSlate_Finance_Team', 'CineSlate_Scheduler_Team', 'CineSlate_Crew_Viewers')
        ]) {
            grpMap.put(g.DeveloperName, g.Id);
        }

        System.runAs(new User(Id = UserInfo.getUserId())) {
            User adminU = buildUser(platProfileId, 'adm', true);
            User finU = buildUser(platProfileId, 'fin', true);
            User schedU = buildUser(platProfileId, 'sch', true);
            User crewU = buildUser(platProfileId, 'crw', true);
            insert new List<User>{ adminU, finU, schedU, crewU };

            insert new List<PermissionSetAssignment>{
                new PermissionSetAssignment(AssigneeId = adminU.Id, PermissionSetId = psMap.get('CineSlate_Production_Admin')),
                new PermissionSetAssignment(AssigneeId = finU.Id, PermissionSetId = psMap.get('CineSlate_Finance_Controller')),
                new PermissionSetAssignment(AssigneeId = schedU.Id, PermissionSetId = psMap.get('CineSlate_Scheduler_Coordinator')),
                new PermissionSetAssignment(AssigneeId = crewU.Id, PermissionSetId = psMap.get('CineSlate_Crew_Read_Only'))
            };

            insert new List<GroupMember>{
                new GroupMember(GroupId = grpMap.get('CineSlate_Finance_Team'), UserOrGroupId = finU.Id),
                new GroupMember(GroupId = grpMap.get('CineSlate_Scheduler_Team'), UserOrGroupId = schedU.Id),
                new GroupMember(GroupId = grpMap.get('CineSlate_Crew_Viewers'), UserOrGroupId = crewU.Id)
            };
        }
    }

    private static Map<String, User> getPersonas() {
        Map<String, User> res = new Map<String, User>();
        for (User u : [SELECT Id, LastName, Email FROM User WHERE Email LIKE '%@cineslatem2e.invalid']) {
            if (u.LastName == 'E2E adm') res.put('admin', u);
            else if (u.LastName == 'E2E fin') res.put('fin', u);
            else if (u.LastName == 'E2E sch') res.put('sched', u);
            else if (u.LastName == 'E2E crw') res.put('crew', u);
        }
        return res;
    }

    private static void shareProduction(Id prodId, Map<String, User> users) {
        System.runAs(users.get('admin')) {
            insert new List<Production__Share>{
                new Production__Share(ParentId = prodId, UserOrGroupId = users.get('fin').Id, AccessLevel = 'Edit', RowCause = Schema.Production__Share.RowCause.Manual),
                new Production__Share(ParentId = prodId, UserOrGroupId = users.get('sched').Id, AccessLevel = 'Edit', RowCause = Schema.Production__Share.RowCause.Manual),
                new Production__Share(ParentId = prodId, UserOrGroupId = users.get('crew').Id, AccessLevel = 'Read', RowCause = Schema.Production__Share.RowCause.Manual)
            };
        }
    }

    private static Approval.ProcessResult submitExp(Id expId, String commentText) {
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setObjectId(expId);
        req.setComments(commentText);
        req.setProcessDefinitionNameOrId('CineSlate_Expense_Approval');
        return Approval.process(req, false);
    }

    private static Approval.ProcessResult actExp(Id expId, String actionType, String commentText) {
        Id wi = [SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId = :expId LIMIT 1].Id;
        Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
        req.setWorkitemId(wi);
        req.setAction(actionType);
        req.setComments(commentText);
        return Approval.process(req, false);
    }

    @isTest
    static void testEndToEndScenariosPlanningCrewApprovalBudgetReminderSecurityRegression() {
        Map<String, User> users = getPersonas();
        User adminU = users.get('admin');
        User finU = users.get('fin');
        User schedU = users.get('sched');
        User crewU = users.get('crew');

        // =========================================================================
        // SCENARIO 1 & 2: Production Planning + Crew Management
        // =========================================================================
        Production__c prod = new Production__c(
            Name = 'E2E Noir Feature',
            Production_Code__c = 'E2E-NOIR1',
            Production_Type__c = 'Feature Film',
            Status__c = 'Principal Photography',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(20),
            Total_Budget__c = 10000,
            Contingency_Reserve__c = 1000,
            Producer__c = finU.Id
        );
        System.runAs(adminU) {
            Database.insert(prod, AccessLevel.USER_MODE);
        }
        shareProduction(prod.Id, users);

        Location__c loc = new Location__c(
            Name = 'E2E Harbor Soundstage',
            Location_Code__c = 'E2E-LOC1',
            Location_Type__c = 'Soundstage',
            Status__c = 'Available',
            Daily_Rate__c = 1200,
            Permit_Required__c = true,
            Power_Available__c = true
        );
        Crew_Member__c cm1 = new Crew_Member__c(
            Name = 'E2E Camera Lead',
            Crew_Code__c = 'E2E-CM1',
            Department__c = 'Camera',
            Primary_Role__c = 'Director of Photography',
            Availability_Status__c = 'Available',
            Day_Rate__c = 1000,
            Overtime_Hourly_Rate__c = 150,
            Email__c = '  CamLead@CineSlateM2E.INVALID ',
            User__c = crewU.Id,
            Active__c = true
        );
        Crew_Member__c cmCancel = new Crew_Member__c(
            Name = 'E2E Gaffer Cancelled',
            Crew_Code__c = 'E2E-CM2',
            Department__c = 'Lighting & Grip',
            Primary_Role__c = 'Gaffer',
            Availability_Status__c = 'Available',
            Day_Rate__c = 700,
            Overtime_Hourly_Rate__c = 100,
            Email__c = 'gaffer@cineslatem2e.invalid',
            User__c = finU.Id,
            Active__c = true
        );
        Crew_Member__c cmNoUser = new Crew_Member__c(
            Name = 'E2E Sound NoUser',
            Crew_Code__c = 'E2E-CM3',
            Department__c = 'Sound',
            Primary_Role__c = 'Boom Operator',
            Availability_Status__c = 'Available',
            Day_Rate__c = 500,
            Overtime_Hourly_Rate__c = 75,
            Email__c = 'boom@cineslatem2e.invalid',
            Active__c = true
        );
        System.runAs(adminU) {
            Database.insert(loc, AccessLevel.USER_MODE);
            Database.insert(new List<Crew_Member__c>{ cm1, cmCancel, cmNoUser }, AccessLevel.USER_MODE);
        }

        // Verify Email Normalization & Duplicate Prevention (Scenario 2)
        Crew_Member__c cmCheck = [SELECT Email_Normalized__c FROM Crew_Member__c WHERE Id = :cm1.Id];
        System.assertEquals('camlead@cineslatem2e.invalid', cmCheck.Email_Normalized__c);

        System.runAs(adminU) {
            Crew_Member__c dupCrew = new Crew_Member__c(
                Name = 'Duplicate', Crew_Code__c = 'E2E-DUP', Department__c = 'Camera', Primary_Role__c = 'AC',
                Availability_Status__c = 'Available', Day_Rate__c = 400, Email__c = 'CAMLEAD@cineslatem2e.invalid'
            );
            Database.SaveResult dupRes = Database.insert(dupCrew, false, AccessLevel.USER_MODE);
            System.assertEquals(false, dupRes.isSuccess());
            System.assertEquals(StatusCode.DUPLICATE_VALUE, dupRes.getErrors()[0].getStatusCode());
        }

        // Shoot Day & Location Booking & Assignments (Scenario 1)
        Date tomorrow = Date.today().addDays(1);
        Shoot_Day__c sdTomorrow = new Shoot_Day__c(
            Name = 'E2E Shoot Tomorrow Overnight',
            Production__c = prod.Id,
            Primary_Location__c = loc.Id,
            Day_Number__c = 1,
            Shoot_Date__c = tomorrow,
            Start_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(18, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(tomorrow.addDays(1), Time.newInstance(4, 0, 0, 0)),
            Status__c = 'Scheduled',
            Unit_Type__c = 'Main Unit'
        );
        Shoot_Day__c sdNoRecip = new Shoot_Day__c(
            Name = 'E2E Shoot Missing Recip',
            Production__c = prod.Id,
            Primary_Location__c = loc.Id,
            Day_Number__c = 2,
            Shoot_Date__c = tomorrow,
            Start_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(8, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(18, 0, 0, 0)),
            Status__c = 'Scheduled'
        );
        System.runAs(schedU) {
            Database.insert(new List<Shoot_Day__c>{ sdTomorrow, sdNoRecip }, AccessLevel.USER_MODE);
        }

        Location_Booking__c bkg = new Location_Booking__c(
            Production__c = prod.Id, Location__c = loc.Id, Shoot_Day__c = sdTomorrow.Id,
            Booking_Status__c = 'Confirmed', Permit_Status__c = 'Approved',
            Start_Date__c = tomorrow, End_Date__c = tomorrow.addDays(1)
        );
        DateTime shiftStart = sdTomorrow.Start_Time__c;
        DateTime shiftEnd = sdTomorrow.End_Time__c;
        List<Assignment__c> asns = new List<Assignment__c>{
            new Assignment__c(Shoot_Day__c = sdTomorrow.Id, Crew_Member__c = cm1.Id, Role_On_Day__c = 'DP Shift 1', Status__c = 'Confirmed', Start_Time__c = shiftStart, End_Time__c = shiftStart.addHours(4)),
            new Assignment__c(Shoot_Day__c = sdTomorrow.Id, Crew_Member__c = cm1.Id, Role_On_Day__c = 'DP Shift 2', Status__c = 'Proposed', Start_Time__c = shiftStart.addHours(5), End_Time__c = shiftEnd),
            new Assignment__c(Shoot_Day__c = sdTomorrow.Id, Crew_Member__c = cmCancel.Id, Role_On_Day__c = 'Gaffer', Status__c = 'Cancelled', Start_Time__c = shiftStart, End_Time__c = shiftEnd),
            new Assignment__c(Shoot_Day__c = sdNoRecip.Id, Crew_Member__c = cmNoUser.Id, Role_On_Day__c = 'Boom', Status__c = 'Confirmed', Start_Time__c = sdNoRecip.Start_Time__c, End_Time__c = sdNoRecip.End_Time__c)
        };
        System.runAs(schedU) {
            Database.insert(bkg, AccessLevel.USER_MODE);
            Database.insert(asns, AccessLevel.USER_MODE);
        }
        System.runAs(finU) {
            Database.update(new Location_Booking__c(Id = bkg.Id, Negotiated_Daily_Rate__c = 1000), AccessLevel.USER_MODE);
        }
        System.runAs(adminU) {
            Database.update(new Assignment__c(Id = asns[0].Id, Agreed_Day_Rate__c = 1000, Overtime_Hours__c = 2), AccessLevel.USER_MODE);
        }

        Location_Booking__c bkgCheck = [SELECT Booking_Days__c, Estimated_Total_Cost__c FROM Location_Booking__c WHERE Id = :bkg.Id];
        System.assertEquals(2, bkgCheck.Booking_Days__c);
        System.assertEquals(2000, bkgCheck.Estimated_Total_Cost__c);
        Assignment__c asnCheck = [SELECT Department__c, Shoot_Date__c, Estimated_Pay__c FROM Assignment__c WHERE Id = :asns[0].Id];
        System.assertEquals('Camera', asnCheck.Department__c);
        System.assertEquals(tomorrow, asnCheck.Shoot_Date__c);
        System.assertEquals(1300, asnCheck.Estimated_Pay__c);
        System.assertEquals(2, [SELECT Assigned_Crew_Count__c FROM Shoot_Day__c WHERE Id = :sdTomorrow.Id].Assigned_Crew_Count__c);
        System.assertEquals(2, [SELECT Active_Assignment_Count__c FROM Crew_Member__c WHERE Id = :cm1.Id].Active_Assignment_Count__c);

        // =========================================================================
        // SCENARIO 3 & 4: Expense Approval Lifecycle + Budget Control Monitoring
        // =========================================================================
        // Exp 1 ($7,900 -> 79% Normal when Approved) + Exp 2 ($100 -> exact 80% Warning) + Exp 3 ($2,000 -> exact 100% Critical)
        Expense__c exp1 = new Expense__c(Production__c = prod.Id, Shoot_Day__c = sdTomorrow.Id, Location__c = loc.Id, Crew_Member__c = cm1.Id, Description__c = 'Main Stage Lighting Package', Category__c = 'Camera & Grip Equipment', Expense_Date__c = Date.today(), Amount__c = 7900, Receipt_Attached__c = true);
        Expense__c exp2 = new Expense__c(Production__c = prod.Id, Description__c = 'Grip Expendables', Category__c = 'Camera & Grip Equipment', Expense_Date__c = Date.today(), Amount__c = 100, Receipt_Attached__c = true);
        Expense__c exp3 = new Expense__c(Production__c = prod.Id, Description__c = 'Stunt Rigging Package', Category__c = 'Cast & Crew', Expense_Date__c = Date.today(), Amount__c = 2000, Receipt_Attached__c = true);
        System.runAs(schedU) {
            Database.insert(new List<Expense__c>{ exp1, exp2, exp3 }, AccessLevel.USER_MODE);
            System.assertEquals(true, submitExp(exp1.Id, 'Submitting E2E exp1').isSuccess());
        }

        // Verify Lock while pending, Reject -> Resubmit stale clear, then Approve Exp 1
        System.runAs(schedU) {
            Database.SaveResult lockErr = Database.update(new Expense__c(Id = exp1.Id, Amount__c = 7950), false, AccessLevel.USER_MODE);
            System.assertEquals(false, lockErr.isSuccess());
            System.assertEquals(StatusCode.ENTITY_IS_LOCKED, lockErr.getErrors()[0].getStatusCode());
        }
        System.runAs(finU) {
            System.assertEquals(true, actExp(exp1.Id, 'Reject', 'Verify stage invoice number').isSuccess());
        }
        System.runAs(schedU) {
            Database.update(new Expense__c(Id = exp1.Id, Invoice_Number__c = 'INV-9001'), AccessLevel.USER_MODE);
            System.assertEquals(true, submitExp(exp1.Id, 'Resubmitting with invoice number').isSuccess());
        }
        System.runAs(finU) {
            System.assertEquals(true, actExp(exp1.Id, 'Approve', 'Approved at 79%').isSuccess());
            Database.update(new Expense__c(Id = exp1.Id, Approval_Status__c = 'Paid'), AccessLevel.USER_MODE);
        }
        Production__c p79 = [SELECT Total_Actual_Spend__c, Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(7900, p79.Total_Actual_Spend__c);
        System.assertEquals(79.00, p79.Budget_Utilization_Pct__c);
        System.assertEquals('Normal', p79.Budget_Alert_Status__c);
        System.assertEquals(null, p79.Last_Budget_Alert_Date__c);

        // Escalate to 80% Warning -> then duplicate suppression at 85% -> then 100% Critical -> Reset to Normal
        System.runAs(schedU) {
            System.assertEquals(true, submitExp(exp2.Id, 'Push to 80%').isSuccess());
            System.assertEquals(true, submitExp(exp3.Id, 'Push to 100%').isSuccess());
        }
        System.runAs(finU) {
            System.assertEquals(true, actExp(exp2.Id, 'Approve', 'Hits 80% Warning').isSuccess());
        }
        Production__c p80 = [SELECT Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals('Warning', p80.Budget_Alert_Status__c);
        System.assertNotEquals(null, p80.Last_Budget_Alert_Date__c);
        DateTime warnStamp = p80.Last_Budget_Alert_Date__c;

        // Intermediate $500 Approved expense (85% inside Warning) keeps timestamp unchanged
        Expense__c expMid = new Expense__c(Production__c = prod.Id, Description__c = 'Mid Warning Check', Category__c = 'Miscellaneous', Expense_Date__c = Date.today(), Amount__c = 500, Receipt_Attached__c = true, Approval_Status__c = 'Approved');
        System.runAs(finU) {
            Database.insert(expMid, AccessLevel.USER_MODE);
        }
        Production__c p85 = [SELECT Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals('Warning', p85.Budget_Alert_Status__c);
        System.assertEquals(warnStamp, p85.Last_Budget_Alert_Date__c);

        System.runAs(finU) {
            System.assertEquals(true, actExp(exp3.Id, 'Approve', 'Exceeds 100% Critical').isSuccess());
        }
        Production__c pCrit = [SELECT Budget_Utilization_Pct__c, Budget_Alert_Status__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals('Critical', pCrit.Budget_Alert_Status__c, '>= 100% spend must escalate to Critical');

        System.runAs(finU) {
            Database.update(new Production__c(Id = prod.Id, Total_Budget__c = 25000), AccessLevel.USER_MODE);
        }
        Production__c pReset = [SELECT Budget_Utilization_Pct__c, Budget_Alert_Status__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals('Normal', pReset.Budget_Alert_Status__c, 'Budget increase below 80% must reset status to Normal');

        // =========================================================================
        // SCENARIO 5: Shoot Day Reminder + 5 Email Templates (0 real emails)
        // =========================================================================
        System.runAs(new User(Id = UserInfo.getUserId())) {
            update new Shoot_Day__c(Id = sdTomorrow.Id, Call_Sheet_Reminder_Sent__c = true, Call_Sheet_Reminder_Sent_At__c = DateTime.now());
        }
        List<Shoot_Day__c> dueBeforeResched = [SELECT Id FROM Shoot_Day__c WHERE Production__c = :prod.Id AND Call_Sheet_Due_Tomorrow__c = true AND Call_Sheet_Reminder_Sent__c = false];
        System.assertEquals(1, dueBeforeResched.size(), 'Only unsent sdNoRecip remains eligible when sdTomorrow already sent');

        // Rescheduling sdTomorrow resets Call_Sheet_Reminder_Sent__c cleanly
        System.runAs(schedU) {
            Database.update(new Shoot_Day__c(Id = sdTomorrow.Id, Shoot_Date__c = tomorrow.addDays(2), Start_Time__c = shiftStart.addDays(2), End_Time__c = shiftEnd.addDays(2)), AccessLevel.USER_MODE);
        }
        Shoot_Day__c postResched = [SELECT Call_Sheet_Reminder_Sent__c, Call_Sheet_Reminder_Sent_At__c FROM Shoot_Day__c WHERE Id = :sdTomorrow.Id];
        System.assertEquals(false, postResched.Call_Sheet_Reminder_Sent__c);
        System.assertEquals(null, postResched.Call_Sheet_Reminder_Sent_At__c);

        // Verify ALL 5 CineSlate Email Templates render cleanly with 0 outbound email invocations
        Integer eBefore = Limits.getEmailInvocations();
        Map<String, Id> allTpls = new Map<String, Id>();
        for (EmailTemplate et : [SELECT Id, DeveloperName FROM EmailTemplate WHERE Folder.DeveloperName = 'CineSlate_Email_Templates']) {
            allTpls.put(et.DeveloperName, et.Id);
        }
        System.assertEquals(5, allTpls.size(), 'All 5 CineSlate Email Templates must exist');

        Map<String, Id> tplTargets = new Map<String, Id>{
            'CineSlate_Expense_Submitted' => exp2.Id,
            'CineSlate_Expense_Approved' => exp2.Id,
            'CineSlate_Expense_Rejected' => exp1.Id,
            'CineSlate_Budget_Alert' => prod.Id,
            'CineSlate_Call_Sheet_Reminder' => sdTomorrow.Id
        };
        for (String nameKey : tplTargets.keySet()) {
            Messaging.SingleEmailMessage r = Messaging.renderStoredEmailTemplate(allTpls.get(nameKey), schedU.Id, tplTargets.get(nameKey));
            System.assert(!String.isBlank(r.getSubject()) && !r.getSubject().contains('{!'), 'Bad Subject merge on ' + nameKey);
            System.assert(!String.isBlank(r.getPlainTextBody()) && !r.getPlainTextBody().contains('{!'), 'Bad Body merge on ' + nameKey);
        }
        System.assertEquals(eBefore, Limits.getEmailInvocations(), 'Zero outbound emails may leave org during template validation');

        // =========================================================================
        // SCENARIO 6 & 7: Security + M1/M2/Train Regression
        // =========================================================================
        System.runAs(crewU) {
            Boolean crewPiiDenied = false;
            try { Database.query('SELECT Id, Email__c FROM Crew_Member__c LIMIT 1', AccessLevel.USER_MODE); } catch (QueryException qe) { crewPiiDenied = true; }
            System.assertEquals(true, crewPiiDenied);
            Boolean crewExpDenied = false;
            try { Database.query('SELECT Id FROM Expense__c LIMIT 1', AccessLevel.USER_MODE); } catch (QueryException qe) { crewExpDenied = true; }
            System.assertEquals(true, crewExpDenied);
        }
        System.runAs(schedU) {
            Database.SaveResult vrErr = Database.update(new Expense__c(Id = exp1.Id, Approval_Status__c = 'Approved'), false);
            System.assertEquals(false, vrErr.isSuccess());
        }
        // M1 Validation Rule spot check (Permit required before Confirmed booking)
        System.runAs(schedU) {
            Location_Booking__c badPermit = new Location_Booking__c(
                Production__c = prod.Id, Location__c = loc.Id, Booking_Status__c = 'Confirmed', Permit_Status__c = 'Not Required',
                Start_Date__c = tomorrow, End_Date__c = tomorrow
            );
            System.assertEquals(false, Database.insert(badPermit, false, AccessLevel.USER_MODE).isSuccess());
        }

        // Regression Check: Exact Flow statuses + Approval Process Active + Passenger Flow + TZ
        Map<String, Boolean> expectedFlows = new Map<String, Boolean>{
            'CineSlate_Crew_Email_Normalization' => true,
            'CineSlate_Shoot_Day_Prep' => true,
            'CineSlate_Expense_Submission_Prep' => true,
            'CineSlate_Production_Budget_Control' => true,
            'CineSlate_Expense_Approval_Sync' => true,
            'CineSlate_Assignment_Clash_Prevention' => false,
            'CineSlate_Shoot_Day_Call_Sheet_Reminder' => false,
            'Passenger_Registration_Flow' => true
        };
        for (FlowDefinitionView fd : [SELECT ApiName, IsActive FROM FlowDefinitionView WHERE ApiName IN :expectedFlows.keySet()]) {
            System.assertEquals(expectedFlows.get(fd.ApiName), fd.IsActive, 'Flow status mismatch: ' + fd.ApiName);
        }
        System.assertEquals('Active', [SELECT State FROM ProcessDefinition WHERE DeveloperName = 'CineSlate_Expense_Approval' LIMIT 1].State);
        System.assertEquals(PROD_TZ, [SELECT TimeZoneSidKey FROM Organization LIMIT 1].TimeZoneSidKey);
    }
}
