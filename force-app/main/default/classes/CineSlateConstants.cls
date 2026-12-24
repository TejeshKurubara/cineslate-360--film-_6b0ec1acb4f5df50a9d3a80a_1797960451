/**
 * @description Shared scheduling constants, status sets, and user-safe validation messages
 *              for CineSlate 360 Milestone 3 Apex services.
 */
public inherited sharing class CineSlateConstants {
    public static final String ASSIGNMENT_STATUS_PROPOSED = 'Proposed';
    public static final String ASSIGNMENT_STATUS_CONFIRMED = 'Confirmed';
    public static final String ASSIGNMENT_STATUS_CHECKED_IN = 'Checked In';
    public static final String ASSIGNMENT_STATUS_COMPLETED = 'Completed';
    public static final String ASSIGNMENT_STATUS_NO_SHOW = 'No-Show';
    public static final String ASSIGNMENT_STATUS_CANCELLED = 'Cancelled';

    public static final Set<String> NON_BLOCKING_ASSIGNMENT_STATUSES = new Set<String>{
        ASSIGNMENT_STATUS_CANCELLED,
        ASSIGNMENT_STATUS_NO_SHOW
    };

    public static final String ERR_PROD_END_BEFORE_START =
        'Production End Date cannot be earlier than Start Date.';
    public static final String ERR_PROD_START_AFTER_SHOOT_DAY =
        'Production Start Date cannot be moved later than an existing scheduled Shoot Day.';
    public static final String ERR_PROD_END_BEFORE_SHOOT_DAY =
        'Production End Date cannot be moved earlier than an existing scheduled Shoot Day.';

    public static final String ERR_SHOOT_MISSING_PRODUCTION =
        'Shoot Day must belong to a valid Production.';
    public static final String ERR_SHOOT_INVALID_PRODUCTION =
        'Referenced Production could not be resolved for this Shoot Day.';
    public static final String ERR_SHOOT_DATE_BEFORE_PROD_START =
        'Shoot Date cannot be earlier than the parent Production Start Date.';
    public static final String ERR_SHOOT_DATE_AFTER_PROD_END =
        'Shoot Date cannot be later than the parent Production End Date.';
    public static final String ERR_SHOOT_END_BEFORE_START =
        'Shoot Day End Time must be later than Start Time.';

    public static final String ERR_ASN_END_BEFORE_START =
        'Assignment End Time must be later than Start Time.';
    public static final String ERR_CREW_DOUBLE_BOOKED =
        'Crew member is already scheduled on an overlapping active assignment during this time window.';

    /**
     * @description Evaluates whether an Assignment status participates in crew double-booking checks.
     * @param statusValue Picklist API value of Assignment__c.Status__c.
     * @return True when status is non-blank and neither Cancelled nor No-Show.
     */
    public static Boolean isAssignmentBlocking(String statusValue) {
        return !String.isBlank(statusValue) && !NON_BLOCKING_ASSIGNMENT_STATUSES.contains(statusValue);
    }
}
