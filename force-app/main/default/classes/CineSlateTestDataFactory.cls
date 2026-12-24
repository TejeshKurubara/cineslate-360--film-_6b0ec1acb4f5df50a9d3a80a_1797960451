/**
 * @description Reusable synthetic test data builder for CineSlate 360 Milestone 3 tests.
 *              Satisfies all M1 validation rules, M2 flow rules, and uses isolated .invalid domains
 *              without touching existing demonstration records.
 */
@IsTest
public class CineSlateTestDataFactory {
    private static Integer seq = 1;

    private static Integer nextSeq() {
        return seq++;
    }

    /**
     * @description Builds an isolated Standard Platform User with a .invalid email address.
     * @param tag Short persona tag.
     * @return Uninserted User record.
     */
    public static User buildPlatformUser(String tag) {
        Id platformProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User' LIMIT 1].Id;
        Integer n = nextSeq();
        String randToken = String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(5);
        String uniqueKey = 'm3_' + tag + '_' + n + '_' + randToken;
        return new User(
            FirstName = 'M3Test',
            LastName = 'Persona_' + tag + '_' + n,
            Alias = ('m3' + tag + n).left(8),
            Email = uniqueKey + '@cineslatem3.invalid',
            Username = uniqueKey + '.m3@cineslatem3.invalid',
            ProfileId = platformProfileId,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive = true
        );
    }

    /**
     * @description Assigns a CineSlate Permission Set by API Name to a user.
     * @param userId Target User Id.
     * @param permSetApiName PermissionSet.Name (e.g., CineSlate_Scheduler_Coordinator).
     */
    public static void assignPermissionSet(Id userId, String permSetApiName) {
        Id psId = [SELECT Id FROM PermissionSet WHERE Name = :permSetApiName LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = userId, PermissionSetId = psId);
    }

    /**
     * @description Grants manual Production__Share access to a restricted test user.
     * @param prodId Production__c Id.
     * @param userOrGroupId Grantee User or Group Id.
     * @param accessLevel Read or Edit.
     */
    public static void shareProduction(Id prodId, Id userOrGroupId, String accessLevel) {
        insert new Production__Share(
            ParentId = prodId,
            UserOrGroupId = userOrGroupId,
            AccessLevel = accessLevel,
            RowCause = Schema.Production__Share.RowCause.Manual
        );
    }

    /**
     * @description Builds a valid Production__c record satisfying all M1 validation rules.
     * @param tag Descriptive suffix.
     * @param startDate Planned start date.
     * @param endDate Target end date.
     * @param producerId Producer User Id (nullable).
     * @return Uninserted Production__c record.
     */
    public static Production__c buildProduction(String tag, Date startDate, Date endDate, Id producerId) {
        Integer n = nextSeq();
        return new Production__c(
            Name = 'M3 Prod ' + tag + ' ' + n,
            Production_Code__c = 'M3P-' + n + '-' + String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(4),
            Production_Type__c = 'Feature Film',
            Status__c = 'Principal Photography',
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Total_Budget__c = 250000,
            Contingency_Reserve__c = 25000,
            Producer__c = producerId
        );
    }

    /**
     * @description Builds a valid Crew_Member__c record satisfying all M1/M2 rules.
     * @param tag Descriptive suffix.
     * @param activeFlag Active__c value.
     * @param userId Optional Salesforce User lookup.
     * @return Uninserted Crew_Member__c record.
     */
    public static Crew_Member__c buildCrewMember(String tag, Boolean activeFlag, Id userId) {
        Integer n = nextSeq();
        return new Crew_Member__c(
            Name = 'M3 Crew ' + tag + ' ' + n,
            Crew_Code__c = 'M3C-' + n + '-' + String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(4),
            Department__c = 'Camera',
            Primary_Role__c = 'Camera Operator',
            Availability_Status__c = 'Available',
            Day_Rate__c = 750,
            Overtime_Hourly_Rate__c = 120,
            Email__c = 'm3crew.' + tag.toLowerCase().replaceAll('[^a-z0-9]', '') + '.' + n + '@cineslatem3.invalid',
            User__c = userId,
            Active__c = activeFlag
        );
    }

    /**
     * @description Builds a Shoot_Day__c record with explicit Date and DateTime bounds.
     * @param prodId Parent Production__c Id.
     * @param dayNum Sequential day number (>= 1).
     * @param shootDate Calendar shoot date.
     * @param startDt Scheduled start DateTime.
     * @param endDt Scheduled end DateTime.
     * @param statusVal Shoot Day Status__c picklist value.
     * @return Uninserted Shoot_Day__c record.
     */
    public static Shoot_Day__c buildShootDay(
        Id prodId,
        Integer dayNum,
        Date shootDate,
        Datetime startDt,
        Datetime endDt,
        String statusVal
    ) {
        return new Shoot_Day__c(
            Name = 'M3 Shoot Day ' + dayNum,
            Production__c = prodId,
            Day_Number__c = dayNum,
            Shoot_Date__c = shootDate,
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = statusVal
        );
    }

    /**
     * @description Builds an Assignment__c record.
     * @param shootDayId Parent Shoot_Day__c Id.
     * @param crewId Parent Crew_Member__c Id.
     * @param startDt Shift start DateTime.
     * @param endDt Shift end DateTime.
     * @param statusVal Status__c picklist value.
     * @return Uninserted Assignment__c record.
     */
    public static Assignment__c buildAssignment(
        Id shootDayId,
        Id crewId,
        Datetime startDt,
        Datetime endDt,
        String statusVal
    ) {
        return new Assignment__c(
            Shoot_Day__c = shootDayId,
            Crew_Member__c = crewId,
            Role_On_Day__c = 'Camera Operator',
            Start_Time__c = startDt,
            End_Time__c = endDt,
            Status__c = statusVal
        );
    }

    /**
     * @description Builds a Location__c record.
     * @param tag Suffix label.
     * @param permitReq Whether permit is required before confirmation.
     * @return Uninserted Location__c record.
     */
    public static Location__c buildLocation(String tag, Boolean permitReq) {
        Integer n = nextSeq();
        return new Location__c(
            Name = 'M3 Location ' + tag + ' ' + n,
            Location_Code__c = 'M3L-' + n + '-' + String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(4),
            Location_Type__c = 'Soundstage',
            Status__c = 'Available',
            Daily_Rate__c = 2000,
            Permit_Required__c = permitReq,
            Power_Available__c = true,
            Max_Capacity__c = 80
        );
    }
}
