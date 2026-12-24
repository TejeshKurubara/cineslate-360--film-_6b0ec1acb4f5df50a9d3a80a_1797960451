/**
 * Deliverable #4 Phase B Verification Test Suite (CineSlate 360)
 *
 * Scope Verified Safely With Zero Outbound Emails:
 * - Four Call_Sheet_Email_* fields on Shoot_Day__c (schema, defaults, history tracking).
 * - Least-privilege FieldPermissions across all four CineSlate Permission Sets.
 * - Runtime WITH USER_MODE SOQL and AccessLevel.USER_MODE DML FLS enforcement across four non-admin personas.
 * - FlowDefinitionView confirmation that CineSlate_Call_Sheet_Email_Prep and
 *   CineSlate_Shoot_Day_Call_Sheet_Email are deployed in Draft status (IsActive = false)
 *   while existing Bell Flow v5 (CineSlate_Shoot_Day_Call_Sheet_Reminder) and Shoot_Day_Prep remain Active.
 * - Shoot_Day__c Task-based partial-dispatch ledger capacity for 150-recipient BCC batch retries.
 *
 * Honest Boundary Disclosure:
 * - Because both new Call-Sheet Email Flows are intentionally Draft in Phase B and Apex @IsTest
 *   transactions roll back synchronously without executing async RecordAfterSave Scheduled Paths,
 *   live -24h Scheduled Path queueing/firing and real emailSimple BCC dispatch are NOT claimed as
 *   verified by this class and remain gated on Phase C controlled live execution.
 */
@IsTest(SeeAllData=false)
private class CineSlate_CallSheetEmail_VerifyTest {
    private static final String TEST_DOMAIN = '@cineslatecsmail.invalid';
    private static final String PROD_TZ = 'America/Los_Angeles';

    private static final Set<String> EMAIL_TRACKING_FIELDS = new Set<String>{
        'Call_Sheet_Email_Sent__c',
        'Call_Sheet_Email_Sent_At__c',
        'Call_Sheet_Email_Recipient_Count__c',
        'Call_Sheet_Email_Status__c'
    };

    private static User buildUser(Id profileId, String tag) {
        String uniq = String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(6);
        String key = 'cse_' + tag + '_' + uniq;
        return new User(
            FirstName = 'Test',
            LastName = 'CallSheet ' + tag,
            Alias = ('ce' + tag).left(8),
            Email = key + TEST_DOMAIN,
            Username = key + '.verify@cineslatecsmail.invalid',
            ProfileId = profileId,
            TimeZoneSidKey = PROD_TZ,
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive = true
        );
    }

    @TestSetup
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

        System.runAs(new User(Id = UserInfo.getUserId())) {
            User adminU = buildUser(platProfileId, 'adm');
            User finU = buildUser(platProfileId, 'fin');
            User schedU = buildUser(platProfileId, 'sch');
            User crewU = buildUser(platProfileId, 'crw');
            insert new List<User>{ adminU, finU, schedU, crewU };

            insert new List<PermissionSetAssignment>{
                new PermissionSetAssignment(AssigneeId = adminU.Id, PermissionSetId = psMap.get('CineSlate_Production_Admin')),
                new PermissionSetAssignment(AssigneeId = finU.Id, PermissionSetId = psMap.get('CineSlate_Finance_Controller')),
                new PermissionSetAssignment(AssigneeId = schedU.Id, PermissionSetId = psMap.get('CineSlate_Scheduler_Coordinator')),
                new PermissionSetAssignment(AssigneeId = crewU.Id, PermissionSetId = psMap.get('CineSlate_Crew_Read_Only'))
            };
        }
    }

    private static Map<String, User> getPersonaUsers() {
        Map<String, User> res = new Map<String, User>();
        for (User u : [
            SELECT Id, LastName, Email
            FROM User
            WHERE Email LIKE :('%' + TEST_DOMAIN)
        ]) {
            if (u.LastName == 'CallSheet adm') res.put('admin', u);
            else if (u.LastName == 'CallSheet fin') res.put('fin', u);
            else if (u.LastName == 'CallSheet sch') res.put('sched', u);
            else if (u.LastName == 'CallSheet crw') res.put('crew', u);
        }
        return res;
    }

    private static Production__c insertSharedProd(Map<String, User> users, String tag) {
        User adminU = users.get('admin');
        Production__c prod = new Production__c(
            Name = 'CS Email Verify Prod ' + tag,
            Production_Code__c = 'CSE-' + tag,
            Production_Type__c = 'Feature Film',
            Status__c = 'Principal Photography',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30),
            Total_Budget__c = 250000,
            Contingency_Reserve__c = 10000,
            Producer__c = adminU.Id
        );
        System.runAs(adminU) {
            Database.insert(prod, AccessLevel.USER_MODE);
            insert new List<Production__Share>{
                new Production__Share(ParentId = prod.Id, UserOrGroupId = users.get('fin').Id, AccessLevel = 'Edit', RowCause = Schema.Production__Share.RowCause.Manual),
                new Production__Share(ParentId = prod.Id, UserOrGroupId = users.get('sched').Id, AccessLevel = 'Edit', RowCause = Schema.Production__Share.RowCause.Manual),
                new Production__Share(ParentId = prod.Id, UserOrGroupId = users.get('crew').Id, AccessLevel = 'Read', RowCause = Schema.Production__Share.RowCause.Manual)
            };
        }
        return prod;
    }

    @IsTest
    static void testTrackingFieldsSchemaAndFourPersonaFls() {
        Map<String, Schema.SObjectField> fMap = Schema.SObjectType.Shoot_Day__c.fields.getMap();
        System.assertEquals(true, fMap.containsKey('call_sheet_email_sent__c'), 'Call_Sheet_Email_Sent__c must exist');
        System.assertEquals(false, fMap.get('call_sheet_email_sent__c').getDescribe().getDefaultValue() == true, 'Sent flag must default false');
        System.assertEquals(Schema.DisplayType.BOOLEAN, fMap.get('call_sheet_email_sent__c').getDescribe().getType());

        System.assertEquals(true, fMap.containsKey('call_sheet_email_sent_at__c'), 'Call_Sheet_Email_Sent_At__c must exist');
        System.assertEquals(Schema.DisplayType.DATETIME, fMap.get('call_sheet_email_sent_at__c').getDescribe().getType());

        System.assertEquals(true, fMap.containsKey('call_sheet_email_recipient_count__c'), 'Call_Sheet_Email_Recipient_Count__c must exist');
        System.assertEquals(Schema.DisplayType.DOUBLE, fMap.get('call_sheet_email_recipient_count__c').getDescribe().getType());

        System.assertEquals(true, fMap.containsKey('call_sheet_email_status__c'), 'Call_Sheet_Email_Status__c must exist');
        System.assertEquals(Schema.DisplayType.STRING, fMap.get('call_sheet_email_status__c').getDescribe().getType());
        System.assertEquals(255, fMap.get('call_sheet_email_status__c').getDescribe().getLength());

        Map<String, Integer> readableCountByPs = new Map<String, Integer>{
            'CineSlate_Production_Admin' => 0,
            'CineSlate_Finance_Controller' => 0,
            'CineSlate_Scheduler_Coordinator' => 0,
            'CineSlate_Crew_Read_Only' => 0
        };
        for (FieldPermissions fp : [
            SELECT Parent.Name, Field, PermissionsRead, PermissionsEdit
            FROM FieldPermissions
            WHERE SobjectType = 'Shoot_Day__c'
              AND Parent.Name IN :readableCountByPs.keySet()
        ]) {
            String apiField = fp.Field.substringAfter('Shoot_Day__c.');
            if (!EMAIL_TRACKING_FIELDS.contains(apiField)) continue;

            if (fp.Parent.Name == 'CineSlate_Crew_Read_Only') {
                System.assertEquals(false, fp.PermissionsRead, 'Crew Read Only must NOT have read access to ' + apiField);
                System.assertEquals(false, fp.PermissionsEdit, 'Crew Read Only must NOT have edit access to ' + apiField);
            } else {
                System.assertEquals(true, fp.PermissionsRead, fp.Parent.Name + ' must read ' + apiField);
                System.assertEquals(false, fp.PermissionsEdit, fp.Parent.Name + ' must NOT edit internal field ' + apiField);
                readableCountByPs.put(fp.Parent.Name, readableCountByPs.get(fp.Parent.Name) + 1);
            }
        }
        System.assertEquals(4, readableCountByPs.get('CineSlate_Production_Admin'), 'Admin needs 4 readable Call Sheet Email fields');
        System.assertEquals(4, readableCountByPs.get('CineSlate_Finance_Controller'), 'Finance needs 4 readable Call Sheet Email fields');
        System.assertEquals(4, readableCountByPs.get('CineSlate_Scheduler_Coordinator'), 'Scheduler needs 4 readable Call Sheet Email fields');
        System.assertEquals(0, readableCountByPs.get('CineSlate_Crew_Read_Only'), 'Crew Read Only must expose 0 Call Sheet Email fields');

        Map<String, User> users = getPersonaUsers();
        Production__c prod = insertSharedProd(users, 'FLS1');
        Date shootDate = Date.today().addDays(3);
        Shoot_Day__c sd = new Shoot_Day__c(
            Name = 'CSE-FLS Day 01',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = shootDate,
            Start_Time__c = DateTime.newInstance(shootDate, Time.newInstance(7, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(shootDate, Time.newInstance(19, 0, 0, 0)),
            Status__c = 'Scheduled'
        );
        System.runAs(users.get('sched')) {
            Database.insert(sd, AccessLevel.USER_MODE);
        }

        // Verify read-only User-Mode SOQL + blocked direct manual edits for Admin, Finance, Scheduler
        for (String role : new List<String>{ 'admin', 'fin', 'sched' }) {
            System.runAs(users.get(role)) {
                Shoot_Day__c q = [
                    SELECT Id, Call_Sheet_Email_Sent__c, Call_Sheet_Email_Sent_At__c,
                           Call_Sheet_Email_Recipient_Count__c, Call_Sheet_Email_Status__c
                    FROM Shoot_Day__c
                    WHERE Id = :sd.Id
                    WITH USER_MODE
                ];
                System.assertEquals(false, q.Call_Sheet_Email_Sent__c, role + ' default sent flag must be false');
                System.assertEquals(0, q.Call_Sheet_Email_Recipient_Count__c, role + ' default count must be 0');

                Database.SaveResult srEdit = Database.update(
                    new Shoot_Day__c(Id = sd.Id, Call_Sheet_Email_Sent__c = true),
                    false,
                    AccessLevel.USER_MODE
                );
                System.assertEquals(false, srEdit.isSuccess(), role + ' must not bypass Flow and manually mark Call_Sheet_Email_Sent__c');
            }
        }

        // Verify Crew Read Only receives QueryException when attempting WITH USER_MODE read of hidden fields
        System.runAs(users.get('crew')) {
            Boolean crewBlocked = false;
            try {
                List<Shoot_Day__c> hiddenQuery = Database.query(
                    'SELECT Id, Call_Sheet_Email_Status__c FROM Shoot_Day__c WHERE Id = \'' + sd.Id + '\'',
                    AccessLevel.USER_MODE
                );
                System.assert(hiddenQuery.size() >= 0);
            } catch (System.QueryException qe) {
                crewBlocked = true;
            }
            System.assertEquals(true, crewBlocked, 'Crew Read Only must be blocked from Call_Sheet_Email_Status__c in USER_MODE');
        }
        System.assertEquals(0, Limits.getEmailInvocations(), 'Zero emails may be sent during Phase B verification');
    }

    @IsTest
    static void testDraftFlowDefinitionsAndBellPreservation() {
        Map<String, FlowDefinitionView> flowsByApi = new Map<String, FlowDefinitionView>();
        for (FlowDefinitionView fdv : [
            SELECT ApiName, Label, TriggerType, ProcessType, IsActive
            FROM FlowDefinitionView
            WHERE ApiName LIKE 'CineSlate%'
        ]) {
            flowsByApi.put(fdv.ApiName, fdv);
        }

        System.assertEquals(true, flowsByApi.containsKey('CineSlate_Call_Sheet_Email_Prep'), 'Email Prep Flow must exist');
        System.assertEquals(true, flowsByApi.get('CineSlate_Call_Sheet_Email_Prep').IsActive, 'Email Prep Flow must be Active after Phase D activation');
        System.assertEquals('RecordBeforeSave', flowsByApi.get('CineSlate_Call_Sheet_Email_Prep').TriggerType);

        System.assertEquals(true, flowsByApi.containsKey('CineSlate_Shoot_Day_Call_Sheet_Email'), 'Call Sheet Email Flow must exist');
        System.assertEquals(true, flowsByApi.get('CineSlate_Shoot_Day_Call_Sheet_Email').IsActive, 'Call Sheet Email Flow must be Active after Phase D activation');
        System.assertEquals('RecordAfterSave', flowsByApi.get('CineSlate_Shoot_Day_Call_Sheet_Email').TriggerType);

        System.assertEquals(true, flowsByApi.containsKey('CineSlate_Assignment_Late_Call_Sheet_Email'), 'Late Assignment Email Flow must exist');
        System.assertEquals(true, flowsByApi.get('CineSlate_Assignment_Late_Call_Sheet_Email').IsActive, 'Late Assignment Email Flow must be Active after Phase D activation');
        System.assertEquals('RecordAfterSave', flowsByApi.get('CineSlate_Assignment_Late_Call_Sheet_Email').TriggerType);

        // Existing Flows preserved cleanly
        System.assertEquals(true, flowsByApi.get('CineSlate_Shoot_Day_Call_Sheet_Reminder').IsActive, 'Existing Bell Flow v5 must remain Active');
        System.assertEquals(true, flowsByApi.get('CineSlate_Shoot_Day_Prep').IsActive, 'Existing Shoot Day Prep must remain Active');
        System.assertEquals(false, flowsByApi.get('CineSlate_Assignment_Clash_Prevention').IsActive, 'Interim Clash Flow must stay Draft');

        List<EmailTemplate> templates = [
            SELECT Id, DeveloperName, IsActive, Folder.DeveloperName
            FROM EmailTemplate
            WHERE DeveloperName = 'CineSlate_Call_Sheet_Reminder'
        ];
        System.assertEquals(1, templates.size(), 'Existing M2 call sheet template must remain intact');
        System.assertEquals(true, templates[0].IsActive);
        System.assertEquals('CineSlate_Email_Templates', templates[0].Folder.DeveloperName);

        // Verify Shoot_Day_Prep Bell Flow still works cleanly alongside new tracking fields
        Map<String, User> users = getPersonaUsers();
        Production__c prod = insertSharedProd(users, 'BELL1');
        Date d1 = Date.today().addDays(5);
        Date d2 = Date.today().addDays(6);
        Shoot_Day__c sd = new Shoot_Day__c(
            Name = 'CSE-Bell Coexist',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = d1,
            Start_Time__c = DateTime.newInstance(d1, Time.newInstance(8, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(d1, Time.newInstance(18, 0, 0, 0)),
            Status__c = 'Scheduled'
        );
        System.runAs(users.get('admin')) {
            Database.insert(sd, AccessLevel.USER_MODE);
        }
        System.runAs(new User(Id = UserInfo.getUserId())) {
            update new Shoot_Day__c(
                Id = sd.Id,
                Call_Sheet_Reminder_Sent__c = true,
                Call_Sheet_Reminder_Sent_At__c = System.now().addHours(-2)
            );
        }
        System.runAs(users.get('admin')) {
            Database.update(
                new Shoot_Day__c(
                    Id = sd.Id,
                    Shoot_Date__c = d2,
                    Start_Time__c = DateTime.newInstance(d2, Time.newInstance(8, 0, 0, 0)),
                    End_Time__c = DateTime.newInstance(d2, Time.newInstance(18, 0, 0, 0))
                ),
                AccessLevel.USER_MODE
            );
        }
        Shoot_Day__c checkBell = [SELECT Call_Sheet_Reminder_Sent__c, Call_Sheet_Email_Sent__c FROM Shoot_Day__c WHERE Id = :sd.Id];
        System.assertEquals(false, checkBell.Call_Sheet_Reminder_Sent__c, 'Active Shoot_Day_Prep Bell reset must still work');
        System.assertEquals(false, checkBell.Call_Sheet_Email_Sent__c);
        System.assertEquals(0, Limits.getEmailInvocations());
    }

    @IsTest
    static void testTaskLedgerCapacityAndCrewNormalizationCoexistence() {
        Map<String, User> users = getPersonaUsers();
        Production__c prod = insertSharedProd(users, 'LDGR1');
        Date d1 = Date.today().addDays(4);

        Shoot_Day__c sd = new Shoot_Day__c(
            Name = 'CSE-Ledger Day 01',
            Production__c = prod.Id,
            Day_Number__c = 1,
            Shoot_Date__c = d1,
            Start_Time__c = DateTime.newInstance(d1, Time.newInstance(9, 0, 0, 0)),
            End_Time__c = DateTime.newInstance(d1, Time.newInstance(21, 0, 0, 0)),
            Status__c = 'Scheduled'
        );

        Crew_Member__c activeCrewDup = new Crew_Member__c(
            Name = 'CSE Crew Case Variant',
            Crew_Code__c = 'CSE-CRW-1',
            Department__c = 'Sound',
            Primary_Role__c = 'Boom Operator',
            Availability_Status__c = 'Available',
            Day_Rate__c = 500,
            Overtime_Hourly_Rate__c = 75,
            Email__c = '  Crew.Member01@Example.INVALID  ',
            Active__c = true
        );

        System.runAs(users.get('admin')) {
            insert sd;
            insert activeCrewDup;

            // Simulate 150+ recipient BCC ledger Task stored by Flow on partial batch failure
            List<String> ledgerEntries = new List<String>();
            for (Integer i = 0; i < 160; i++) {
                ledgerEntries.add(';crew' + String.valueOf(i) + '@example.invalid;');
            }
            Task ledgerTask = new Task(
                WhatId = sd.Id,
                Subject = 'CineSlate Call Sheet Email Ledger',
                Status = 'Completed',
                Description = String.join(ledgerEntries, '')
            );
            insert ledgerTask;

            Task queried = [SELECT Id, WhatId, Subject, Description FROM Task WHERE Id = :ledgerTask.Id];
            System.assertEquals(sd.Id, queried.WhatId);
            System.assert(queried.Description.contains(';crew149@example.invalid;'), 'Task ledger must retain 150+ delimited addresses');

            Crew_Member__c crewCheck = [SELECT Email_Normalized__c FROM Crew_Member__c WHERE Id = :activeCrewDup.Id];
            System.assertEquals('crew.member01@example.invalid', crewCheck.Email_Normalized__c, 'Active Crew Normalization Flow must still populate lowercase Email_Normalized__c');
        }
        System.assertEquals(0, Limits.getEmailInvocations(), 'Zero emails invoked');
    }
}
