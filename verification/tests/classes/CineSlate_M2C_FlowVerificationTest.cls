@isTest
private class CineSlate_M2C_FlowVerificationTest {
    private static final String TEST_DOMAIN = '@cineslatem2c.invalid';
    private static final String PROD_TZ = 'America/Los_Angeles';

    private static User buildUser(Id profileId, String tag, Boolean isActive) {
        String uniq = String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(6);
        String key = 'cs_' + tag + '_' + uniq;
        return new User(
            FirstName = 'Test',
            LastName = 'CineSlate ' + tag,
            Alias = ('cs' + tag).left(8),
            Email = key + TEST_DOMAIN,
            Username = key + '.m2ctest@cineslatem2c.invalid',
            ProfileId = profileId,
            TimeZoneSidKey = PROD_TZ,
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive = isActive
        );
    }

    @testSetup
    static void setupTestPersonas() {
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

        User sysAdmin = new User(Id = UserInfo.getUserId());
        System.runAs(sysAdmin) {
            User adminU = buildUser(platProfileId, 'adm', true);
            User finU = buildUser(platProfileId, 'fin', true);
            User schedU = buildUser(platProfileId, 'sch', true);
            User crewU = buildUser(platProfileId, 'crw', true);
            User inactFinU = buildUser(platProfileId, 'inact', false);
            insert new List<User>{ adminU, finU, schedU, crewU, inactFinU };

            insert new List<PermissionSetAssignment>{
                new PermissionSetAssignment(AssigneeId = adminU.Id, PermissionSetId = psMap.get('CineSlate_Production_Admin')),
                new PermissionSetAssignment(AssigneeId = finU.Id, PermissionSetId = psMap.get('CineSlate_Finance_Controller')),
                new PermissionSetAssignment(AssigneeId = schedU.Id, PermissionSetId = psMap.get('CineSlate_Scheduler_Coordinator')),
                new PermissionSetAssignment(AssigneeId = crewU.Id, PermissionSetId = psMap.get('CineSlate_Crew_Read_Only')),
                new PermissionSetAssignment(AssigneeId = inactFinU.Id, PermissionSetId = psMap.get('CineSlate_Finance_Controller'))
            };

            insert new List<GroupMember>{
                new GroupMember(GroupId = grpMap.get('CineSlate_Finance_Team'), UserOrGroupId = finU.Id),
                new GroupMember(GroupId = grpMap.get('CineSlate_Scheduler_Team'), UserOrGroupId = schedU.Id),
                new GroupMember(GroupId = grpMap.get('CineSlate_Crew_Viewers'), UserOrGroupId = crewU.Id)
            };
        }
    }

    private static Map<String, User> getPersonaUsers() {
        Map<String, User> res = new Map<String, User>();
        for (User u : [
            SELECT Id, LastName, IsActive, Email
            FROM User
            WHERE Email LIKE '%@cineslatem2c.invalid'
        ]) {
            if (u.LastName == 'CineSlate adm') res.put('admin', u);
            else if (u.LastName == 'CineSlate fin') res.put('fin', u);
            else if (u.LastName == 'CineSlate sch') res.put('sched', u);
            else if (u.LastName == 'CineSlate crw') res.put('crew', u);
            else if (u.LastName == 'CineSlate inact') res.put('inactiveFin', u);
        }
        return res;
    }

    // Criteria-based sharing rules do not evaluate automatically in @isTest(SeeAllData=false);
    // grant equivalent Manual shares for test personas on Private Production__c parents.
    private static void insertAndShareProds(List<Production__c> prods, Map<String, User> users) {
        User adminU = users.get('admin');
        System.runAs(adminU) {
            Database.insert(prods, AccessLevel.USER_MODE);
            List<Production__Share> shares = new List<Production__Share>();
            for (Production__c p : prods) {
                shares.add(new Production__Share(
                    ParentId = p.Id,
                    UserOrGroupId = users.get('fin').Id,
                    AccessLevel = 'Edit',
                    RowCause = Schema.Production__Share.RowCause.Manual
                ));
                shares.add(new Production__Share(
                    ParentId = p.Id,
                    UserOrGroupId = users.get('sched').Id,
                    AccessLevel = 'Edit',
                    RowCause = Schema.Production__Share.RowCause.Manual
                ));
                shares.add(new Production__Share(
                    ParentId = p.Id,
                    UserOrGroupId = users.get('crew').Id,
                    AccessLevel = 'Read',
                    RowCause = Schema.Production__Share.RowCause.Manual
                ));
            }
            insert shares;
        }
    }

    private static Crew_Member__c makeCrew(String tag, String emailVal, Id userId, Boolean isActive) {
        return new Crew_Member__c(
            Name = 'M2C Crew ' + tag,
            Crew_Code__c = 'M2C-' + tag,
            Department__c = 'Camera',
            Primary_Role__c = 'Camera Operator',
            Availability_Status__c = 'Available',
            Day_Rate__c = 600,
            Overtime_Hourly_Rate__c = 90,
            Email__c = emailVal,
            User__c = userId,
            Active__c = isActive
        );
    }

    private static Production__c makeProd(String tag, Decimal budget, Id producerId) {
        return new Production__c(
            Name = 'M2C Test Production ' + tag,
            Production_Code__c = 'M2C-' + tag,
            Production_Type__c = 'Feature Film',
            Status__c = 'Principal Photography',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30),
            Total_Budget__c = budget,
            Contingency_Reserve__c = 0,
            Producer__c = producerId
        );
    }

    private static Expense__c makeExpense(Id prodId, Decimal amt, String status, Boolean receiptAttached, Id approverId) {
        Expense__c exp = new Expense__c(
            Production__c = prodId,
            Description__c = 'M2C Test Expense ' + amt,
            Category__c = 'Camera & Grip Equipment',
            Expense_Date__c = Date.today(),
            Amount__c = amt,
            Approval_Status__c = status,
            Receipt_Attached__c = receiptAttached
        );
        if (approverId != null) {
            exp.Assigned_Approver__c = approverId;
        }
        return exp;
    }

    @isTest
    static void testCrewEmailNormalizationDuplicateAndBulk() {
        Map<String, User> users = getPersonaUsers();
        User adminU = users.get('admin');
        User schedU = users.get('sched');
        User crewU = users.get('crew');

        Crew_Member__c c1 = makeCrew('001', '  Alex.Vance@CineSlateM2C.INVALID  ', null, true);
        System.runAs(adminU) {
            Database.insert(c1, AccessLevel.USER_MODE);
        }

        Crew_Member__c c1Check = [SELECT Id, Email__c, Email_Normalized__c FROM Crew_Member__c WHERE Id = :c1.Id];
        System.assertEquals('alex.vance@cineslatem2c.invalid', c1Check.Email_Normalized__c, 'Should trim and lowercase on insert');

        c1Check.Email__c = '  JORDAN.LEE@CineSlateM2C.INVALID ';
        System.runAs(adminU) {
            Database.update(c1Check, AccessLevel.USER_MODE);
        }
        c1Check = [SELECT Email_Normalized__c FROM Crew_Member__c WHERE Id = :c1.Id];
        System.assertEquals('jordan.lee@cineslatem2c.invalid', c1Check.Email_Normalized__c, 'Should re-normalize on email change');

        // Case-insensitive duplicate rejection
        Crew_Member__c dupCrew = makeCrew('DUP1', '  jordan.lee@CINESLATEM2C.invalid  ', null, true);
        System.runAs(adminU) {
            Database.SaveResult dupRes = Database.insert(dupCrew, false, AccessLevel.USER_MODE);
            System.assertEquals(false, dupRes.isSuccess(), 'Duplicate email ignoring case/whitespace must fail');
            System.assertEquals(StatusCode.DUPLICATE_VALUE, dupRes.getErrors()[0].getStatusCode(), 'Expected unique index DUPLICATE_VALUE');
        }

        // Bulk insert (100 records) + Bulk update (50 records) + bulk duplicate check
        List<Crew_Member__c> bulkList = new List<Crew_Member__c>();
        for (Integer i = 0; i < 100; i++) {
            bulkList.add(makeCrew('B' + i, '  Bulk.User.' + i + '@CineSlateM2C.INVALID  ', null, true));
        }
        System.runAs(adminU) {
            Database.insert(bulkList, AccessLevel.USER_MODE);
        }
        List<Crew_Member__c> insertedBulk = [
            SELECT Id, Email__c, Email_Normalized__c
            FROM Crew_Member__c
            WHERE Crew_Code__c LIKE 'M2C-B%'
        ];
        System.assertEquals(100, insertedBulk.size(), 'All 100 bulk crew records must insert');
        for (Crew_Member__c cr : insertedBulk) {
            System.assert(cr.Email_Normalized__c == cr.Email__c.trim().toLowerCase(), 'Bulk normalized email mismatch');
        }

        List<Crew_Member__c> updBatch = new List<Crew_Member__c>();
        for (Integer i = 0; i < 50; i++) {
            updBatch.add(new Crew_Member__c(Id = bulkList[i].Id, Email__c = '  UPDATED.' + i + '@CineSlateM2C.INVALID '));
        }
        System.runAs(adminU) {
            Database.update(updBatch, AccessLevel.USER_MODE);
        }
        Map<Id, Crew_Member__c> updCheck = new Map<Id, Crew_Member__c>([
            SELECT Id, Email_Normalized__c FROM Crew_Member__c WHERE Id IN :updBatch
        ]);
        for (Integer i = 0; i < 50; i++) {
            System.assertEquals('updated.' + i + '@cineslatem2c.invalid', updCheck.get(bulkList[i].Id).Email_Normalized__c);
        }

        // FLS & CRUD Security check for Scheduler & Crew
        System.runAs(schedU) {
            Boolean queryBlocked = false;
            try {
                Database.query('SELECT Id, Email_Normalized__c FROM Crew_Member__c LIMIT 1', AccessLevel.USER_MODE);
            } catch (QueryException qe) {
                queryBlocked = true;
            }
            System.assertEquals(true, queryBlocked, 'Scheduler must not read Email_Normalized__c via USER_MODE');

            Crew_Member__c unauthorizedCreate = makeCrew('UNAUTH', 'unauth@cineslatem2c.invalid', null, true);
            Database.SaveResult createRes = Database.insert(unauthorizedCreate, false, AccessLevel.USER_MODE);
            System.assertEquals(false, createRes.isSuccess(), 'Scheduler lacks Create permission on Crew_Member__c');
        }

        System.runAs(crewU) {
            Boolean piiBlocked = false;
            try {
                Database.query('SELECT Id, Email__c FROM Crew_Member__c LIMIT 1', AccessLevel.USER_MODE);
            } catch (QueryException qe) {
                piiBlocked = true;
            }
            System.assertEquals(true, piiBlocked, 'Crew Read Only must not read restricted Email__c PII');
        }
    }

    @isTest
    static void testProductionBudgetControlThresholdsDuplicateResetAndBulk() {
        Map<String, User> users = getPersonaUsers();
        User adminU = users.get('admin');
        User finU = users.get('fin');
        User schedU = users.get('sched');

        Production__c prod = makeProd('BUD1', 100000, finU.Id);
        insertAndShareProds(new List<Production__c>{ prod }, users);

        Production__c pState = [
            SELECT Total_Budget__c, Total_Actual_Spend__c, Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c
            FROM Production__c WHERE Id = :prod.Id
        ];
        System.assertEquals('Normal', pState.Budget_Alert_Status__c, 'Initial 0% spend should be Normal');
        System.assertEquals(null, pState.Last_Budget_Alert_Date__c, 'Initial Normal state should not set alert timestamp');

        System.runAs(finU) {
            // 79.99% Approved -> Normal
            Expense__c e1 = makeExpense(prod.Id, 79990, 'Approved', true, finU.Id);
            Database.insert(e1, AccessLevel.USER_MODE);
        }
        pState = [SELECT Total_Actual_Spend__c, Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(79990, pState.Total_Actual_Spend__c);
        System.assertEquals(79.99, pState.Budget_Utilization_Pct__c);
        System.assertEquals('Normal', pState.Budget_Alert_Status__c, 'Below 80% must remain Normal');
        System.assertEquals(null, pState.Last_Budget_Alert_Date__c);

        System.runAs(finU) {
            // Pending Submitted expense ($25,000) must not escalate Actual Spend or Alert
            Expense__c ePending = makeExpense(prod.Id, 25000, 'Submitted', true, finU.Id);
            Database.insert(ePending, AccessLevel.USER_MODE);
        }
        pState = [SELECT Total_Actual_Spend__c, Pending_Expense_Amount__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(79990, pState.Total_Actual_Spend__c);
        System.assertEquals(25000, pState.Pending_Expense_Amount__c);
        System.assertEquals('Normal', pState.Budget_Alert_Status__c);

        System.runAs(finU) {
            // Exact 80.00% -> Warning escalation
            Expense__c e2 = makeExpense(prod.Id, 10, 'Approved', true, finU.Id);
            Database.insert(e2, AccessLevel.USER_MODE);
        }
        pState = [SELECT Total_Actual_Spend__c, Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(80000, pState.Total_Actual_Spend__c);
        System.assertEquals(80.00, pState.Budget_Utilization_Pct__c);
        System.assertEquals('Warning', pState.Budget_Alert_Status__c, 'Exact 80% must escalate Normal -> Warning');
        System.assertNotEquals(null, pState.Last_Budget_Alert_Date__c, 'Warning escalation must stamp Last_Budget_Alert_Date__c');
        DateTime warnStamp = pState.Last_Budget_Alert_Date__c;

        System.runAs(finU) {
            // 85.00% still inside Warning -> duplicate alert suppression (timestamp preserved, no recursion)
            Expense__c e3 = makeExpense(prod.Id, 5000, 'Approved', true, finU.Id);
            Database.insert(e3, AccessLevel.USER_MODE);
        }
        pState = [SELECT Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(85.00, pState.Budget_Utilization_Pct__c);
        System.assertEquals('Warning', pState.Budget_Alert_Status__c);
        System.assertEquals(warnStamp, pState.Last_Budget_Alert_Date__c, 'Same-tier spend increase must suppress duplicate alert timestamp overwrite');

        System.runAs(finU) {
            // Exact 100.00% (Paid counts toward Actual Spend) -> Critical escalation
            Expense__c e4 = makeExpense(prod.Id, 15000, 'Paid', true, finU.Id);
            Database.insert(e4, AccessLevel.USER_MODE);
        }
        pState = [SELECT Total_Actual_Spend__c, Budget_Utilization_Pct__c, Budget_Alert_Status__c, Last_Budget_Alert_Date__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(100000, pState.Total_Actual_Spend__c);
        System.assertEquals(100.00, pState.Budget_Utilization_Pct__c);
        System.assertEquals('Critical', pState.Budget_Alert_Status__c, 'Exact 100% must escalate Warning -> Critical');
        System.assertNotEquals(null, pState.Last_Budget_Alert_Date__c);

        // Increase budget -> 50% -> Critical resets to Normal
        System.runAs(finU) {
            Database.update(new Production__c(Id = prod.Id, Total_Budget__c = 200000), AccessLevel.USER_MODE);
        }
        pState = [SELECT Budget_Utilization_Pct__c, Budget_Alert_Status__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals(50.00, pState.Budget_Utilization_Pct__c);
        System.assertEquals('Normal', pState.Budget_Alert_Status__c, 'Budget increase below 80% must reset status to Normal');

        // Legacy null Budget_Alert_Status__c handling (system update clears alert status, then budget lowers -> Critical)
        System.runAs(new User(Id = UserInfo.getUserId())) {
            update new Production__c(Id = prod.Id, Budget_Alert_Status__c = null);
            update new Production__c(Id = prod.Id, Total_Budget__c = 100000);
        }
        pState = [SELECT Budget_Alert_Status__c FROM Production__c WHERE Id = :prod.Id];
        System.assertEquals('Critical', pState.Budget_Alert_Status__c, 'Null prior tier must be treated as Normal and escalate cleanly');

        // Zero budget guard (M1 Positive_Budget VR blocks <= 0)
        System.runAs(adminU) {
            Production__c zeroProd = makeProd('ZERO', 0, finU.Id);
            Database.SaveResult zeroRes = Database.insert(zeroProd, false, AccessLevel.USER_MODE);
            System.assertEquals(false, zeroRes.isSuccess(), 'Zero Total Budget must be rejected by Positive_Budget VR');
        }

        // Bulk 30 Expenses across 3 Productions (Normal 50%, Warning 80%, Critical 110%)
        Production__c pNorm = makeProd('BNRM', 10000, finU.Id);
        Production__c pWarn = makeProd('BWRN', 10000, finU.Id);
        Production__c pCrit = makeProd('BCRT', 10000, finU.Id);
        insertAndShareProds(new List<Production__c>{ pNorm, pWarn, pCrit }, users);

        List<Expense__c> bulkExpenses = new List<Expense__c>();
        for (Integer i = 0; i < 10; i++) {
            bulkExpenses.add(makeExpense(pNorm.Id, 500, 'Approved', true, finU.Id));
            bulkExpenses.add(makeExpense(pWarn.Id, 800, 'Approved', true, finU.Id));
            bulkExpenses.add(makeExpense(pCrit.Id, 1100, 'Approved', true, finU.Id));
        }
        System.runAs(finU) {
            Database.insert(bulkExpenses, AccessLevel.USER_MODE);
        }
        Map<Id, Production__c> bulkCheck = new Map<Id, Production__c>([
            SELECT Id, Budget_Alert_Status__c, Budget_Utilization_Pct__c
            FROM Production__c
            WHERE Id IN :new List<Id>{ pNorm.Id, pWarn.Id, pCrit.Id }
        ]);
        System.assertEquals('Normal', bulkCheck.get(pNorm.Id).Budget_Alert_Status__c);
        System.assertEquals('Warning', bulkCheck.get(pWarn.Id).Budget_Alert_Status__c);
        System.assertEquals('Critical', bulkCheck.get(pCrit.Id).Budget_Alert_Status__c);

        // FLS check: Budget_Alert_Status__c hidden from Scheduler and non-editable by Finance
        System.runAs(schedU) {
            Boolean alertHidden = false;
            try {
                Database.query('SELECT Id, Budget_Alert_Status__c FROM Production__c LIMIT 1', AccessLevel.USER_MODE);
            } catch (QueryException qe) {
                alertHidden = true;
            }
            System.assertEquals(true, alertHidden, 'Scheduler must not read Budget_Alert_Status__c via USER_MODE');
        }
        System.runAs(finU) {
            Production__c badEdit = new Production__c(Id = prod.Id, Budget_Alert_Status__c = 'Normal');
            Database.SaveResult flsEdit = Database.update(badEdit, false, AccessLevel.USER_MODE);
            System.assertEquals(false, flsEdit.isSuccess(), 'Finance cannot manually overwrite read-only Budget_Alert_Status__c');
        }
    }

    @isTest
    static void testShootDayPrepRescheduleOvernightAndValidation() {
        Map<String, User> users = getPersonaUsers();
        User adminU = users.get('admin');
        User finU = users.get('fin');
        User schedU = users.get('sched');

        Production__c prod = makeProd('SD1', 50000, finU.Id);
        insertAndShareProds(new List<Production__c>{ prod }, users);

        Date targetDate = Date.today().addDays(5);
        DateTime ovStart = DateTime.newInstance(targetDate, Time.newInstance(21, 0, 0, 0));
        DateTime ovEnd = DateTime.newInstance(targetDate.addDays(1), Time.newInstance(3, 0, 0, 0));

        Shoot_Day__c sd = new Shoot_Day__c(
            Name = 'M2C Day 1 - Overnight Ext',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = targetDate,
            Start_Time__c = ovStart,
            End_Time__c = ovEnd,
            Status__c = 'Scheduled',
            Unit_Type__c = 'Main Unit'
        );
        System.runAs(schedU) {
            Database.insert(sd, AccessLevel.USER_MODE);
        }

        // Simulate scheduled notification dispatch (internal automation fields protected from manual FLS edit)
        User sysAdminUser = new User(Id = UserInfo.getUserId());
        DateTime dispatchTime = DateTime.now().addMinutes(-30);
        System.runAs(sysAdminUser) {
            update new Shoot_Day__c(
                Id = sd.Id,
                Call_Sheet_Reminder_Sent__c = true,
                Call_Sheet_Reminder_Sent_At__c = dispatchTime
            );
        }

        // Non-schedule edit must NOT reset reminder flag
        System.runAs(schedU) {
            Database.update(new Shoot_Day__c(Id = sd.Id, Shoot_Notes__c = 'Updated lighting note only'), AccessLevel.USER_MODE);
        }
        Shoot_Day__c sdCheck = [SELECT Call_Sheet_Reminder_Sent__c, Call_Sheet_Reminder_Sent_At__c FROM Shoot_Day__c WHERE Id = :sd.Id];
        System.assertEquals(true, sdCheck.Call_Sheet_Reminder_Sent__c, 'Note-only edit must keep reminder status true');
        System.assertEquals(dispatchTime, sdCheck.Call_Sheet_Reminder_Sent_At__c);

        // Date reschedule must reset reminder status & timestamp
        System.runAs(schedU) {
            Database.update(new Shoot_Day__c(
                Id = sd.Id,
                Shoot_Date__c = targetDate.addDays(2),
                Start_Time__c = ovStart.addDays(2),
                End_Time__c = ovEnd.addDays(2)
            ), AccessLevel.USER_MODE);
        }
        sdCheck = [SELECT Call_Sheet_Reminder_Sent__c, Call_Sheet_Reminder_Sent_At__c FROM Shoot_Day__c WHERE Id = :sd.Id];
        System.assertEquals(false, sdCheck.Call_Sheet_Reminder_Sent__c, 'Future date reschedule must reset Call_Sheet_Reminder_Sent__c');
        System.assertEquals(null, sdCheck.Call_Sheet_Reminder_Sent_At__c);

        // Time-only reschedule must also reset reminder status
        System.runAs(sysAdminUser) {
            update new Shoot_Day__c(
                Id = sd.Id,
                Call_Sheet_Reminder_Sent__c = true,
                Call_Sheet_Reminder_Sent_At__c = dispatchTime
            );
        }
        System.runAs(schedU) {
            Database.update(new Shoot_Day__c(
                Id = sd.Id,
                Start_Time__c = ovStart.addDays(2).addHours(1),
                End_Time__c = ovEnd.addDays(2).addHours(1)
            ), AccessLevel.USER_MODE);
        }
        sdCheck = [SELECT Call_Sheet_Reminder_Sent__c, Call_Sheet_Reminder_Sent_At__c FROM Shoot_Day__c WHERE Id = :sd.Id];
        System.assertEquals(false, sdCheck.Call_Sheet_Reminder_Sent__c, 'Time reschedule must reset Call_Sheet_Reminder_Sent__c');
        System.assertEquals(null, sdCheck.Call_Sheet_Reminder_Sent_At__c);

        // Postponed -> Scheduled reopen must reset reminder status
        System.runAs(sysAdminUser) {
            update new Shoot_Day__c(
                Id = sd.Id,
                Call_Sheet_Reminder_Sent__c = true,
                Call_Sheet_Reminder_Sent_At__c = dispatchTime,
                Status__c = 'Postponed'
            );
        }
        System.runAs(schedU) {
            Database.update(new Shoot_Day__c(Id = sd.Id, Status__c = 'Scheduled'), AccessLevel.USER_MODE);
        }
        sdCheck = [SELECT Call_Sheet_Reminder_Sent__c, Call_Sheet_Reminder_Sent_At__c FROM Shoot_Day__c WHERE Id = :sd.Id];
        System.assertEquals(false, sdCheck.Call_Sheet_Reminder_Sent__c, 'Reopening Postponed -> Scheduled must reset reminder state');

        // Wrapped shoot edit must preserve reminder audit state
        System.runAs(sysAdminUser) {
            update new Shoot_Day__c(
                Id = sd.Id,
                Call_Sheet_Reminder_Sent__c = true,
                Call_Sheet_Reminder_Sent_At__c = dispatchTime,
                Status__c = 'Wrapped'
            );
        }
        System.runAs(schedU) {
            Database.update(new Shoot_Day__c(Id = sd.Id, End_Time__c = ovEnd.addDays(2).addHours(2)), AccessLevel.USER_MODE);
        }
        sdCheck = [SELECT Call_Sheet_Reminder_Sent__c FROM Shoot_Day__c WHERE Id = :sd.Id];
        System.assertEquals(true, sdCheck.Call_Sheet_Reminder_Sent__c, 'Wrapped shoot edit must not clear audit history');

        // Validation rules intact & reminder fields read-only to Scheduler
        System.runAs(schedU) {
            Shoot_Day__c badRange = new Shoot_Day__c(
                Name = 'Out Of Range',
                Production__c = prod.Id,
                Day_Number__c = 2,
                Shoot_Date__c = Date.today().addDays(45),
                Start_Time__c = DateTime.newInstance(Date.today().addDays(45), Time.newInstance(8, 0, 0, 0)),
                End_Time__c = DateTime.newInstance(Date.today().addDays(45), Time.newInstance(18, 0, 0, 0)),
                Status__c = 'Scheduled'
            );
            Database.SaveResult r1 = Database.insert(badRange, false, AccessLevel.USER_MODE);
            System.assertEquals(false, r1.isSuccess(), 'Shoot Date outside Production range must fail');

            Shoot_Day__c badWindow = new Shoot_Day__c(
                Name = 'Bad Window',
                Production__c = prod.Id,
                Day_Number__c = 3,
                Shoot_Date__c = Date.today().addDays(4),
                Start_Time__c = DateTime.newInstance(Date.today().addDays(4), Time.newInstance(14, 0, 0, 0)),
                End_Time__c = DateTime.newInstance(Date.today().addDays(4), Time.newInstance(13, 0, 0, 0)),
                Status__c = 'Scheduled'
            );
            Database.SaveResult r2 = Database.insert(badWindow, false, AccessLevel.USER_MODE);
            System.assertEquals(false, r2.isSuccess(), 'End Time <= Start Time must fail');

            Shoot_Day__c directFlsWrite = new Shoot_Day__c(Id = sd.Id, Call_Sheet_Reminder_Sent__c = false);
            Database.SaveResult r3 = Database.update(directFlsWrite, false, AccessLevel.USER_MODE);
            System.assertEquals(false, r3.isSuccess(), 'Scheduler cannot edit read-only Call_Sheet_Reminder_Sent__c');
        }
    }

    @isTest
    static void testExpenseSubmissionPrepSecurityAndBulk() {
        Map<String, User> users = getPersonaUsers();
        User adminU = users.get('admin');
        User finU = users.get('fin');
        User schedU = users.get('sched');
        User crewU = users.get('crew');
        User inactFinU = users.get('inactiveFin');

        Production__c pFinProd = makeProd('EFIN', 100000, finU.Id);
        Production__c pCrewProd = makeProd('ECRW', 100000, crewU.Id);
        Production__c pInactProd = makeProd('EINA', 100000, inactFinU.Id);
        insertAndShareProds(new List<Production__c>{ pFinProd, pCrewProd, pInactProd }, users);

        // Case A: Active authorized Producer resolves directly to Producer
        Expense__c expA = makeExpense(pFinProd.Id, 150, 'Submitted', true, null);
        System.runAs(finU) {
            Database.insert(expA, AccessLevel.USER_MODE);
        }
        Expense__c checkA = [SELECT Assigned_Approver__c FROM Expense__c WHERE Id = :expA.Id];
        System.assertEquals(finU.Id, checkA.Assigned_Approver__c, 'Authorized active Producer must become Assigned_Approver__c');

        // Case B & C: Unauthorized or Inactive Producer safely falls back to active authorized Finance/Admin
        Expense__c expB = makeExpense(pCrewProd.Id, 150, 'Submitted', true, null);
        Expense__c expC = makeExpense(pInactProd.Id, 150, 'Submitted', true, null);
        System.runAs(finU) {
            Database.insert(new List<Expense__c>{ expB, expC }, AccessLevel.USER_MODE);
        }
        Map<Id, Expense__c> checkBC = new Map<Id, Expense__c>([SELECT Id, Assigned_Approver__c FROM Expense__c WHERE Id IN :new List<Id>{ expB.Id, expC.Id }]);
        System.assertNotEquals(null, checkBC.get(expB.Id).Assigned_Approver__c);
        System.assertNotEquals(crewU.Id, checkBC.get(expB.Id).Assigned_Approver__c, 'Unauthorized Crew Producer must never be assigned as approver');
        System.assertNotEquals(null, checkBC.get(expC.Id).Assigned_Approver__c);
        System.assertNotEquals(inactFinU.Id, checkBC.get(expC.Id).Assigned_Approver__c, 'Inactive Producer must never be assigned as approver');

        // Case D & E: Negative manual unauthorized/inactive approver blocked by Flow CustomError
        System.runAs(finU) {
            Expense__c badManual1 = makeExpense(pFinProd.Id, 50, 'Draft', false, crewU.Id);
            Database.SaveResult sr1 = Database.insert(badManual1, false, AccessLevel.USER_MODE);
            System.assertEquals(false, sr1.isSuccess(), 'Unauthorized manual approver must be blocked by Flow');

            Expense__c badManual2 = makeExpense(pFinProd.Id, 50, 'Draft', false, inactFinU.Id);
            Database.SaveResult sr2 = Database.insert(badManual2, false, AccessLevel.USER_MODE);
            System.assertEquals(false, sr2.isSuccess(), 'Inactive manual approver must be blocked by Flow');

            // Case F: Authorized manual override succeeds
            Expense__c goodManual = makeExpense(pFinProd.Id, 50, 'Draft', false, adminU.Id);
            Database.insert(goodManual, AccessLevel.USER_MODE);
            Expense__c gmCheck = [SELECT Assigned_Approver__c FROM Expense__c WHERE Id = :goodManual.Id];
            System.assertEquals(adminU.Id, gmCheck.Assigned_Approver__c, 'Authorized Admin manual approver must succeed');

            // Case G: Resubmission Rejected -> Submitted clears stale Approved_Date__c
            Expense__c resExp = makeExpense(pFinProd.Id, 120, 'Rejected', true, finU.Id);
            resExp.Approved_Date__c = DateTime.now().addHours(-5);
            resExp.Rejection_Reason__c = 'Attach itemized vendor invoice';
            Database.insert(resExp, AccessLevel.USER_MODE);
            Database.update(new Expense__c(Id = resExp.Id, Approval_Status__c = 'Submitted'), AccessLevel.USER_MODE);
            Expense__c resCheck = [SELECT Approved_Date__c FROM Expense__c WHERE Id = :resExp.Id];
            System.assertEquals(null, resCheck.Approved_Date__c, 'Resubmitting Rejected expense must clear stale Approved_Date__c');

            // Receipt VR still enforced on Submit >= 100
            Expense__c noRcpt = makeExpense(pFinProd.Id, 250, 'Submitted', false, finU.Id);
            Database.SaveResult srRcpt = Database.insert(noRcpt, false, AccessLevel.USER_MODE);
            System.assertEquals(false, srRcpt.isSuccess(), 'Receipt_Required_On_Submit must remain active');
        }

        // Case H: Scheduler creates Expense without setting Approval_Status__c (defaults to Draft; Flow resolves Assigned_Approver__c in system context)
        // and cannot overwrite Assigned_Approver__c or Approval_Status__c via USER_MODE or VR
        System.runAs(schedU) {
            Expense__c schExp = new Expense__c(
                Production__c = pFinProd.Id,
                Description__c = 'M2C Scheduler Draft Expense',
                Category__c = 'Camera & Grip Equipment',
                Expense_Date__c = Date.today(),
                Amount__c = 75,
                Receipt_Attached__c = false
            );
            Database.insert(schExp, AccessLevel.USER_MODE);
            Expense__c schExpCheck = [SELECT Approval_Status__c, Assigned_Approver__c FROM Expense__c WHERE Id = :schExp.Id];
            System.assertEquals('Draft', schExpCheck.Approval_Status__c, 'Picklist default Draft should apply for Scheduler');
            System.assertNotEquals(null, schExpCheck.Assigned_Approver__c, 'Flow must resolve Assigned_Approver__c in system context');

            Expense__c badFls = new Expense__c(Id = schExp.Id, Assigned_Approver__c = adminU.Id);
            Database.SaveResult srFls = Database.update(badFls, false, AccessLevel.USER_MODE);
            System.assertEquals(false, srFls.isSuccess(), 'Scheduler cannot modify Assigned_Approver__c via USER_MODE');

            Expense__c badStatusFls = new Expense__c(Id = schExp.Id, Approval_Status__c = 'Submitted');
            Database.SaveResult srStatusFls = Database.update(badStatusFls, false, AccessLevel.USER_MODE);
            System.assertEquals(false, srStatusFls.isSuccess(), 'Scheduler cannot directly edit Approval_Status__c via USER_MODE');

            // Test Prevent_Unauthorized_Approval_Change VR even in system DML mode as Scheduler user
            Expense__c badVr = new Expense__c(Id = schExp.Id, Approval_Status__c = 'Approved');
            Database.SaveResult srVr = Database.update(badVr, false);
            System.assertEquals(false, srVr.isSuccess(), 'Scheduler must be blocked from Approval_Status__c = Approved');
        }

        // Case I: Bulk 25 Expense insert across 2 Productions (verifies zero SOQL-in-loop governor faults)
        List<Expense__c> bulkExp = new List<Expense__c>();
        for (Integer i = 0; i < 25; i++) {
            Id pid = (Math.mod(i, 2) == 0) ? pFinProd.Id : pCrewProd.Id;
            bulkExp.add(makeExpense(pid, 40, 'Submitted', false, null));
        }
        System.runAs(finU) {
            Database.insert(bulkExp, AccessLevel.USER_MODE);
        }
        for (Expense__c ec : [SELECT Assigned_Approver__c FROM Expense__c WHERE Id IN :bulkExp]) {
            System.assertNotEquals(null, ec.Assigned_Approver__c);
        }
    }

    @isTest
    static void testReminderQueryCriteriaInactiveFlowsAndTrainRegression() {
        Map<String, User> users = getPersonaUsers();
        User adminU = users.get('admin');
        User finU = users.get('fin');
        User schedU = users.get('sched');
        User crewU = users.get('crew');

        Production__c prod = makeProd('REM1', 100000, finU.Id);
        prod.Start_Date__c = Date.today();
        prod.End_Date__c = Date.today().addDays(15);
        insertAndShareProds(new List<Production__c>{ prod }, users);

        Date tomorrow = Date.today().addDays(1);
        Shoot_Day__c sdDueTomorrow = new Shoot_Day__c(
            Name = 'M2C Tomorrow Due',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = tomorrow,
            Start_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(7, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(19, 0, 0, 0)),
            Status__c = 'Scheduled'
        );
        Shoot_Day__c sdAlreadySent = new Shoot_Day__c(
            Name = 'M2C Tomorrow Sent',
            Production__c = prod.Id,
            Day_Number__c = 2,
            Shoot_Date__c = tomorrow,
            Start_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(7, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(tomorrow, Time.newInstance(19, 0, 0, 0)),
            Status__c = 'Scheduled'
        );
        Shoot_Day__c sdToday = new Shoot_Day__c(
            Name = 'M2C Today',
            Production__c = prod.Id,
            Day_Number__c = 3,
            Shoot_Date__c = Date.today(),
            Start_Time__c = DateTime.newInstance(Date.today(), Time.newInstance(7, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(Date.today(), Time.newInstance(19, 0, 0, 0)),
            Status__c = 'Scheduled'
        );

        Crew_Member__c cAct1 = makeCrew('RA1', 'ra1@cineslatem2c.invalid', crewU.Id, true);
        Crew_Member__c cAct2 = makeCrew('RA2', 'ra2@cineslatem2c.invalid', schedU.Id, true);
        Crew_Member__c cCancel = makeCrew('RC1', 'rc1@cineslatem2c.invalid', finU.Id, true);
        Crew_Member__c cNoShow = makeCrew('RNS', 'rns@cineslatem2c.invalid', finU.Id, true);
        Crew_Member__c cInactive = makeCrew('RIA', 'ria@cineslatem2c.invalid', adminU.Id, false);

        System.runAs(adminU) {
            Database.insert(new List<Shoot_Day__c>{ sdDueTomorrow, sdAlreadySent, sdToday }, AccessLevel.USER_MODE);
            Database.insert(new List<Crew_Member__c>{ cAct1, cAct2, cCancel, cNoShow, cInactive }, AccessLevel.USER_MODE);
        }
        // Mark sdAlreadySent via system automation test setup (protected from manual user edits by FLS)
        System.runAs(new User(Id = UserInfo.getUserId())) {
            update new Shoot_Day__c(Id = sdAlreadySent.Id, Call_Sheet_Reminder_Sent__c = true);
        }

        // 2 Confirmed slots for cAct1 (verifies dedup), 1 Proposed, 1 Cancelled, 1 No-Show, 1 Inactive Crew
        DateTime asnStart = sdDueTomorrow.Start_Time__c;
        DateTime asnEnd = sdDueTomorrow.End_Time__c;
        List<Assignment__c> asns = new List<Assignment__c>{
            new Assignment__c(Shoot_Day__c = sdDueTomorrow.Id, Crew_Member__c = cAct1.Id, Role_On_Day__c = 'Camera A', Status__c = 'Confirmed', Start_Time__c = asnStart, End_Time__c = asnStart.addHours(4)),
            new Assignment__c(Shoot_Day__c = sdDueTomorrow.Id, Crew_Member__c = cAct1.Id, Role_On_Day__c = 'Camera B', Status__c = 'Confirmed', Start_Time__c = asnStart.addHours(5), End_Time__c = asnEnd),
            new Assignment__c(Shoot_Day__c = sdDueTomorrow.Id, Crew_Member__c = cAct2.Id, Role_On_Day__c = 'AC', Status__c = 'Proposed', Start_Time__c = asnStart, End_Time__c = asnEnd),
            new Assignment__c(Shoot_Day__c = sdDueTomorrow.Id, Crew_Member__c = cCancel.Id, Role_On_Day__c = 'Gaffer', Status__c = 'Cancelled', Start_Time__c = asnStart, End_Time__c = asnEnd),
            new Assignment__c(Shoot_Day__c = sdDueTomorrow.Id, Crew_Member__c = cNoShow.Id, Role_On_Day__c = 'Grip', Status__c = 'No-Show', Start_Time__c = asnStart, End_Time__c = asnEnd),
            new Assignment__c(Shoot_Day__c = sdDueTomorrow.Id, Crew_Member__c = cInactive.Id, Role_On_Day__c = 'Sound', Status__c = 'Confirmed', Start_Time__c = asnStart, End_Time__c = asnEnd)
        };
        System.runAs(schedU) {
            Database.insert(asns, AccessLevel.USER_MODE);
        }

        // Verify Call_Sheet_Due_Tomorrow__c formula + entry condition matches ONLY sdDueTomorrow
        List<Shoot_Day__c> dueDays = [
            SELECT Id, Name, Call_Sheet_Due_Tomorrow__c, Call_Sheet_Reminder_Sent__c
            FROM Shoot_Day__c
            WHERE Production__c = :prod.Id
              AND Call_Sheet_Due_Tomorrow__c = true
              AND Call_Sheet_Reminder_Sent__c = false
        ];
        System.assertEquals(1, dueDays.size(), 'Only unsent Tomorrow Scheduled Shoot Day must match Flow 7 query');
        System.assertEquals(sdDueTomorrow.Id, dueDays[0].Id);

        // Verify Flow 7 recipient filtering + dedup criteria parity
        Set<Id> crewIds = new Set<Id>();
        for (Assignment__c a : [
            SELECT Crew_Member__c
            FROM Assignment__c
            WHERE Shoot_Day__c = :sdDueTomorrow.Id
              AND Status__c != 'Cancelled'
              AND Status__c != 'No-Show'
        ]) {
            crewIds.add(a.Crew_Member__c);
        }
        Set<Id> recipientUserIds = new Set<Id>();
        for (Crew_Member__c cm : [
            SELECT User__c
            FROM Crew_Member__c
            WHERE Id IN :crewIds
              AND Active__c = true
              AND User__c != null
        ]) {
            recipientUserIds.add(cm.User__c);
        }
        System.assertEquals(2, recipientUserIds.size(), 'Deduplicated active recipients should include only crewU and schedU');
        System.assertEquals(true, recipientUserIds.contains(crewU.Id));
        System.assertEquals(true, recipientUserIds.contains(schedU.Id));
        System.assertEquals(false, recipientUserIds.contains(finU.Id), 'Cancelled & No-Show crew must be excluded');
        System.assertEquals(false, recipientUserIds.contains(adminU.Id), 'Inactive Crew_Member__c must be excluded');

        // Verify exact Active vs Inactive Flow activation gating + Train Booking Flow intact
        Map<String, Boolean> expectedFlows = new Map<String, Boolean>{
            'CineSlate_Crew_Email_Normalization' => true,
            'CineSlate_Shoot_Day_Prep' => true,
            'CineSlate_Expense_Submission_Prep' => true,
            'CineSlate_Production_Budget_Control' => true,
            'CineSlate_Assignment_Clash_Prevention' => false,
            'CineSlate_Expense_Approval_Sync' => true,
            'CineSlate_Shoot_Day_Call_Sheet_Reminder' => false,
            'Passenger_Registration_Flow' => true
        };
        Map<String, Boolean> actualFlows = new Map<String, Boolean>();
        for (FlowDefinitionView fdv : [
            SELECT ApiName, IsActive
            FROM FlowDefinitionView
            WHERE ApiName IN :expectedFlows.keySet()
        ]) {
            actualFlows.put(fdv.ApiName, fdv.IsActive);
        }
        System.assertEquals(expectedFlows.size(), actualFlows.size(), 'All 7 CineSlate Flows + Passenger_Registration_Flow must exist');
        for (String k : expectedFlows.keySet()) {
            System.assertEquals(expectedFlows.get(k), actualFlows.get(k), 'Mismatch activation status for ' + k);
        }

        // Verify org time zone remains America/Los_Angeles (untouched global setting)
        Organization orgRow = [SELECT TimeZoneSidKey FROM Organization LIMIT 1];
        System.assertEquals(PROD_TZ, orgRow.TimeZoneSidKey);
    }
}
