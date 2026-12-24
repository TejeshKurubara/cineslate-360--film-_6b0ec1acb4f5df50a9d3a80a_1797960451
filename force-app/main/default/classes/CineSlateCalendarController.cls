/**
 * @description Secure Lightning Web Component controller for Milestone 4 CineSlate 360
 *              Interactive Shoot Calendar and Production Command Center.
 *
 * Security model:
 * - Declared `with sharing` and executes all queries `WITH USER_MODE`.
 * - Dynamically gates all Production budget/spend fields through Schema FLS checks so
 *   Scheduler Coordinator and Crew Read Only personas never receive financial metrics.
 * - Never selects Crew PII (`Email__c`, `Email_Normalized__c`, `Phone__c`, Emergency Contacts)
 *   or pay/rate fields (`Day_Rate__c`, `Agreed_Day_Rate__c`, `Estimated_Pay__c`, `Daily_Budget_Cap__c`).
 */
public with sharing class CineSlateCalendarController {
    private static final Integer MAX_RANGE_DAYS = 95;
    private static final Integer MAX_SEARCH_LENGTH = 100;
    private static final Set<String> ACTIVE_PRODUCTION_STATUSES = new Set<String>{
        'Development',
        'Pre-Production',
        'Principal Photography',
        'Post-Production'
    };
    private static final Set<String> INACTIVE_SHOOT_DAY_STATUSES = new Set<String>{
        'Wrapped',
        'Cancelled'
    };
    private static final Set<String> CONFIRMED_ASSIGNMENT_STATUSES = new Set<String>{
        CineSlateConstants.ASSIGNMENT_STATUS_CONFIRMED,
        CineSlateConstants.ASSIGNMENT_STATUS_CHECKED_IN
    };
    private static final Set<String> ALERT_BUDGET_STATUSES = new Set<String>{
        'Warning',
        'Critical'
    };

    public class OptionItem {
        @AuraEnabled public String value;
        @AuraEnabled public String label;
        @AuraEnabled public String secondaryLabel;

        public OptionItem(String value, String label, String secondaryLabel) {
            this.value = value;
            this.label = label;
            this.secondaryLabel = secondaryLabel;
        }
    }

    public class CalendarContextResult {
        @AuraEnabled public List<OptionItem> productions;
        @AuraEnabled public List<OptionItem> crewMembers;
        @AuraEnabled public List<OptionItem> shootStatuses;
        @AuraEnabled public Boolean canViewBudget;
        @AuraEnabled public Boolean canViewExpenses;
        @AuraEnabled public Boolean canViewLocations;
        @AuraEnabled public String timeZoneId;
        @AuraEnabled public String timeZoneDisplayName;
        @AuraEnabled public String todayIso;
    }

    public class AssignmentDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id crewMemberId;
        @AuraEnabled public String crewMemberName;
        @AuraEnabled public String roleOnDay;
        @AuraEnabled public String department;
        @AuraEnabled public Datetime startTime;
        @AuraEnabled public Datetime endTime;
        @AuraEnabled public String timeWindowLabel;
        @AuraEnabled public Boolean isOvernight;
        @AuraEnabled public String status;
        @AuraEnabled public Boolean isCancelledOrNoShow;
        @AuraEnabled public String notes;
    }

    public class ShootDayEventDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id productionId;
        @AuraEnabled public String productionName;
        @AuraEnabled public String productionStatus;
        @AuraEnabled public Id locationId;
        @AuraEnabled public String locationName;
        @AuraEnabled public Decimal dayNumber;
        @AuraEnabled public Date shootDate;
        @AuraEnabled public String shootDateIso;
        @AuraEnabled public String startDateKey;
        @AuraEnabled public String endDateKey;
        @AuraEnabled public Datetime startTime;
        @AuraEnabled public Datetime endTime;
        @AuraEnabled public Datetime actualEndTime;
        @AuraEnabled public String startTimeLabel;
        @AuraEnabled public String endTimeLabel;
        @AuraEnabled public String timeWindowLabel;
        @AuraEnabled public Boolean isOvernight;
        @AuraEnabled public String status;
        @AuraEnabled public String unitType;
        @AuraEnabled public String sceneNumbers;
        @AuraEnabled public Integer assignedCrewCount;
        @AuraEnabled public Integer activeCrewCount;
        @AuraEnabled public String weatherBackupPlan;
        @AuraEnabled public String shootNotes;
        @AuraEnabled public List<AssignmentDTO> assignments;
    }

    public class CalendarDataResult {
        @AuraEnabled public List<ShootDayEventDTO> events;
        @AuraEnabled public Integer totalEvents;
        @AuraEnabled public Integer overnightCount;
        @AuraEnabled public Integer totalAssignments;
        @AuraEnabled public Integer distinctCrewCount;
        @AuraEnabled public String timeZoneId;
    }

    public class ProductionSummaryDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String productionCode;
        @AuraEnabled public String productionType;
        @AuraEnabled public String status;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Integer totalShootDays;
        @AuraEnabled public Integer completedShootDays;
        @AuraEnabled public Decimal totalBudget;
        @AuraEnabled public Decimal totalActualSpend;
        @AuraEnabled public Decimal pendingExpenseAmount;
        @AuraEnabled public Decimal remainingBudget;
        @AuraEnabled public Decimal budgetUtilizationPct;
        @AuraEnabled public String budgetAlertStatus;
    }

    public class CommandCenterResult {
        @AuraEnabled public Integer totalProductions;
        @AuraEnabled public Integer activeProductions;
        @AuraEnabled public Integer totalShootDays;
        @AuraEnabled public Integer upcomingShootDays;
        @AuraEnabled public Integer scheduledNextSevenDays;
        @AuraEnabled public Integer activeCrewAssignments;
        @AuraEnabled public Integer upcomingActiveAssignments;
        @AuraEnabled public Integer confirmedCrewAssignments;
        @AuraEnabled public Boolean canViewBudget;
        @AuraEnabled public Boolean canViewExpenses;
        @AuraEnabled public Decimal totalBudget;
        @AuraEnabled public Decimal totalActualSpend;
        @AuraEnabled public Decimal totalPendingExpenses;
        @AuraEnabled public Decimal totalRemainingBudget;
        @AuraEnabled public Decimal overallUtilizationPct;
        @AuraEnabled public Integer budgetAlertCount;
        @AuraEnabled public String timeZoneId;
        @AuraEnabled public String timeZoneDisplayName;
        @AuraEnabled public String todayIso;
        @AuraEnabled public List<ProductionSummaryDTO> productions;
        @AuraEnabled public List<ShootDayEventDTO> upcomingShoots;
    }

    /**
     * @description Loads filter options, user timezone metadata, and FLS capability flags
     *              for the Interactive Shoot Calendar and Command Center.
     * @return CalendarContextResult containing safe filter options and capability flags.
     */
    @AuraEnabled(cacheable=true)
    public static CalendarContextResult getCalendarContext() {
        assertCoreReadAccess();

        CalendarContextResult result = new CalendarContextResult();
        result.productions = new List<OptionItem>();
        result.crewMembers = new List<OptionItem>();
        result.shootStatuses = new List<OptionItem>();
        result.canViewBudget = isBudgetAccessible();
        result.canViewExpenses = Schema.sObjectType.Expense__c.isAccessible();
        result.canViewLocations = Schema.sObjectType.Location__c.isAccessible();

        TimeZone tz = UserInfo.getTimeZone();
        result.timeZoneId = tz.getID();
        result.timeZoneDisplayName = tz.getDisplayName();
        result.todayIso = String.valueOf(Date.today());

        try {
            for (Production__c prod : [
                SELECT Id, Name, Status__c, Production_Code__c
                FROM Production__c
                WITH USER_MODE
                ORDER BY Name ASC
                LIMIT 200
            ]) {
                String codePrefix = String.isNotBlank(prod.Production_Code__c)
                    ? prod.Production_Code__c + ' - '
                    : '';
                result.productions.add(new OptionItem(prod.Id, codePrefix + prod.Name, prod.Status__c));
            }

            if (Schema.sObjectType.Crew_Member__c.isAccessible()) {
                for (Crew_Member__c crew : [
                    SELECT Id, Name, Department__c, Primary_Role__c
                    FROM Crew_Member__c
                    WHERE Active__c = true
                    WITH USER_MODE
                    ORDER BY Name ASC
                    LIMIT 500
                ]) {
                    String roleDept = String.isNotBlank(crew.Primary_Role__c)
                        ? crew.Primary_Role__c
                        : crew.Department__c;
                    result.crewMembers.add(new OptionItem(crew.Id, crew.Name, roleDept));
                }
            }

            for (Schema.PicklistEntry ple : Shoot_Day__c.Status__c.getDescribe().getPicklistValues()) {
                if (ple.isActive()) {
                    result.shootStatuses.add(new OptionItem(ple.getValue(), ple.getLabel(), null));
                }
            }
        } catch (Exception ex) {
            throw createAuraError('Unable to load calendar metadata: ' + ex.getMessage());
        }

        return result;
    }

    /**
     * @description Queries Shoot Days and child Assignments within a bounded visible calendar
     *              window with Production, Crew Member, Status, and search filters under User Mode.
     * @param startDate Inclusive calendar grid start Date.
     * @param endDate Inclusive calendar grid end Date.
     * @param productionId Optional Production__c filter.
     * @param crewMemberId Optional Crew_Member__c filter.
     * @param shootStatus Optional Shoot_Day__c.Status__c filter.
     * @param searchTerm Optional free-text search matched across shoot, production, location, or crew.
     * @return CalendarDataResult populated with safe event DTOs and summary counts.
     */
    @AuraEnabled(cacheable=true)
    public static CalendarDataResult getCalendarData(
        Date startDate,
        Date endDate,
        Id productionId,
        Id crewMemberId,
        String shootStatus,
        String searchTerm
    ) {
        assertCoreReadAccess();

        if (startDate == null || endDate == null || endDate < startDate || startDate.daysBetween(endDate) > MAX_RANGE_DAYS) {
            throw createAuraError('Please select a valid date range of at most ' + MAX_RANGE_DAYS + ' days.');
        }

        CalendarDataResult result = new CalendarDataResult();
        result.events = new List<ShootDayEventDTO>();
        result.totalEvents = 0;
        result.overnightCount = 0;
        result.totalAssignments = 0;
        result.distinctCrewCount = 0;
        result.timeZoneId = UserInfo.getTimeZone().getID();

        String normalizedStatus = String.isBlank(shootStatus) || shootStatus == 'ALL' ? null : shootStatus.trim();
        String normalizedSearch = normalizeSearchTerm(searchTerm);

        Datetime rangeStartDt = Datetime.newInstance(startDate, Time.newInstance(0, 0, 0, 0));
        Datetime rangeEndDt = Datetime.newInstance(endDate.addDays(1), Time.newInstance(0, 0, 0, 0));

        try {
            Set<Id> crewMatchedShootDayIds = null;
            if (crewMemberId != null) {
                crewMatchedShootDayIds = findCrewMatchedShootDayIds(
                    crewMemberId,
                    startDate,
                    endDate,
                    rangeStartDt,
                    rangeEndDt
                );
                if (crewMatchedShootDayIds.isEmpty()) {
                    return result;
                }
            }

            List<Shoot_Day__c> shootDays = queryBoundedShootDays(
                startDate,
                endDate,
                rangeStartDt,
                rangeEndDt,
                productionId,
                crewMatchedShootDayIds,
                normalizedStatus
            );

            if (shootDays.isEmpty()) {
                return result;
            }

            Map<Id, List<Assignment__c>> assignmentsByShootDay = queryAssignmentsByShootDays(
                new Map<Id, Shoot_Day__c>(shootDays).keySet()
            );

            Set<Id> distinctCrew = new Set<Id>();
            for (Shoot_Day__c sd : shootDays) {
                List<Assignment__c> dayAssignments = assignmentsByShootDay.get(sd.Id);
                ShootDayEventDTO dto = toShootDayEventDTO(sd, dayAssignments);

                if (String.isNotBlank(normalizedSearch) && !matchesSearch(dto, normalizedSearch)) {
                    continue;
                }

                result.events.add(dto);
                if (dto.isOvernight) {
                    result.overnightCount++;
                }
                result.totalAssignments += dto.activeCrewCount;
                for (AssignmentDTO asnDto : dto.assignments) {
                    if (!asnDto.isCancelledOrNoShow && asnDto.crewMemberId != null) {
                        distinctCrew.add(asnDto.crewMemberId);
                    }
                }
            }

            result.totalEvents = result.events.size();
            result.distinctCrewCount = distinctCrew.size();
        } catch (AuraHandledException ahe) {
            throw ahe;
        } catch (Exception ex) {
            throw createAuraError('Unable to load shoot calendar data: ' + ex.getMessage());
        }

        return result;
    }

    /**
     * @description Computes real-time KPI totals, production summaries, upcoming shoot preview,
     *              and FLS-protected budget overview for the CineSlate Command Center page.
     * @return CommandCenterResult populated strictly within running user CRUD/FLS/sharing scope.
     */
    @AuraEnabled(cacheable=true)
    public static CommandCenterResult getCommandCenterSummary() {
        assertCoreReadAccess();

        CommandCenterResult res = new CommandCenterResult();
        res.totalProductions = 0;
        res.activeProductions = 0;
        res.totalShootDays = 0;
        res.upcomingShootDays = 0;
        res.scheduledNextSevenDays = 0;
        res.activeCrewAssignments = 0;
        res.upcomingActiveAssignments = 0;
        res.confirmedCrewAssignments = 0;
        res.canViewBudget = isBudgetAccessible();
        res.canViewExpenses = Schema.sObjectType.Expense__c.isAccessible();
        res.productions = new List<ProductionSummaryDTO>();
        res.upcomingShoots = new List<ShootDayEventDTO>();

        TimeZone tz = UserInfo.getTimeZone();
        Date todayDate = Date.today();
        Date nextWeekDate = todayDate.addDays(7);
        res.timeZoneId = tz.getID();
        res.timeZoneDisplayName = tz.getDisplayName();
        res.todayIso = String.valueOf(todayDate);

        if (res.canViewBudget) {
            res.totalBudget = 0;
            res.totalActualSpend = 0;
            res.totalPendingExpenses = 0;
            res.totalRemainingBudget = 0;
            res.overallUtilizationPct = 0;
            res.budgetAlertCount = 0;
        }

        try {
            List<Production__c> prodRows = queryAccessibleProductions(res.canViewBudget);
            res.totalProductions = prodRows.size();

            for (Production__c prod : prodRows) {
                if (ACTIVE_PRODUCTION_STATUSES.contains(prod.Status__c)) {
                    res.activeProductions++;
                }

                ProductionSummaryDTO summary = toProductionSummaryDTO(prod, res.canViewBudget);
                res.productions.add(summary);
                res.totalShootDays += summary.totalShootDays;

                if (res.canViewBudget) {
                    res.totalBudget += zeroIfNull(summary.totalBudget);
                    res.totalActualSpend += zeroIfNull(summary.totalActualSpend);
                    res.totalPendingExpenses += zeroIfNull(summary.pendingExpenseAmount);
                    res.totalRemainingBudget += zeroIfNull(summary.remainingBudget);
                    if (ALERT_BUDGET_STATUSES.contains(summary.budgetAlertStatus)) {
                        res.budgetAlertCount++;
                    }
                }
            }

            if (res.canViewBudget && res.totalBudget != null && res.totalBudget > 0) {
                res.overallUtilizationPct = ((res.totalActualSpend / res.totalBudget) * 100).setScale(2);
            }

            List<Shoot_Day__c> upcomingDays = [
                SELECT
                    Id,
                    Name,
                    Production__c,
                    Production__r.Name,
                    Production__r.Status__c,
                    Primary_Location__c,
                    Primary_Location__r.Name,
                    Day_Number__c,
                    Shoot_Date__c,
                    Start_Time__c,
                    End_Time__c,
                    Actual_End_Time__c,
                    Status__c,
                    Unit_Type__c,
                    Scene_Numbers__c,
                    Assigned_Crew_Count__c,
                    Weather_Backup_Plan__c,
                    Shoot_Notes__c
                FROM Shoot_Day__c
                WHERE Shoot_Date__c >= :todayDate AND Status__c NOT IN :INACTIVE_SHOOT_DAY_STATUSES
                WITH USER_MODE
                ORDER BY Shoot_Date__c ASC, Start_Time__c ASC NULLS LAST, Name ASC
                LIMIT 200
            ];

            res.upcomingShootDays = upcomingDays.size();
            Set<Id> previewIds = new Set<Id>();
            List<Shoot_Day__c> previewDays = new List<Shoot_Day__c>();

            for (Shoot_Day__c sd : upcomingDays) {
                if (sd.Shoot_Date__c <= nextWeekDate) {
                    res.scheduledNextSevenDays++;
                }
                if (previewDays.size() < 6) {
                    previewDays.add(sd);
                    previewIds.add(sd.Id);
                }
            }

            Map<Id, List<Assignment__c>> previewAssignments = queryAssignmentsByShootDays(previewIds);
            for (Shoot_Day__c sd : previewDays) {
                res.upcomingShoots.add(toShootDayEventDTO(sd, previewAssignments.get(sd.Id)));
            }

            if (Schema.sObjectType.Assignment__c.isAccessible()) {
                for (Assignment__c asn : [
                    SELECT Id, Status__c, Shoot_Date__c
                    FROM Assignment__c
                    WHERE Status__c NOT IN :CineSlateConstants.NON_BLOCKING_ASSIGNMENT_STATUSES
                    WITH USER_MODE
                    LIMIT 2000
                ]) {
                    res.activeCrewAssignments++;
                    if (asn.Shoot_Date__c != null && asn.Shoot_Date__c >= todayDate) {
                        res.upcomingActiveAssignments++;
                    }
                    if (CONFIRMED_ASSIGNMENT_STATUSES.contains(asn.Status__c)) {
                        res.confirmedCrewAssignments++;
                    }
                }
            }
        } catch (AuraHandledException ahe) {
            throw ahe;
        } catch (Exception ex) {
            throw createAuraError('Unable to load Command Center summary: ' + ex.getMessage());
        }

        return res;
    }

    private static void assertCoreReadAccess() {
        if (!Schema.sObjectType.Production__c.isAccessible() || !Schema.sObjectType.Shoot_Day__c.isAccessible()) {
            throw createAuraError('Insufficient CineSlate permissions to view productions or shoot schedules.');
        }
    }

    private static Boolean isBudgetAccessible() {
        Map<String, Schema.SObjectField> fields = Schema.sObjectType.Production__c.fields.getMap();
        return fields.get('Total_Budget__c').getDescribe().isAccessible() &&
            fields.get('Total_Actual_Spend__c').getDescribe().isAccessible() &&
            fields.get('Pending_Expense_Amount__c').getDescribe().isAccessible() &&
            fields.get('Remaining_Budget__c').getDescribe().isAccessible() &&
            fields.get('Budget_Utilization_Pct__c').getDescribe().isAccessible() &&
            fields.get('Budget_Alert_Status__c').getDescribe().isAccessible();
    }

    private static Set<Id> findCrewMatchedShootDayIds(
        Id crewMemberId,
        Date startDate,
        Date endDate,
        Datetime rangeStartDt,
        Datetime rangeEndDt
    ) {
        Set<Id> shootDayIds = new Set<Id>();
        for (Assignment__c asn : [
            SELECT Shoot_Day__c
            FROM Assignment__c
            WHERE Crew_Member__c = :crewMemberId
                AND Shoot_Day__c != null
                AND Status__c NOT IN :CineSlateConstants.NON_BLOCKING_ASSIGNMENT_STATUSES
                AND (
                    (Start_Time__c != null AND End_Time__c != null AND Start_Time__c < :rangeEndDt AND End_Time__c > :rangeStartDt)
                    OR (Shoot_Date__c >= :startDate AND Shoot_Date__c <= :endDate)
                )
            WITH USER_MODE
            LIMIT 2000
        ]) {
            shootDayIds.add(asn.Shoot_Day__c);
        }
        return shootDayIds;
    }

    private static List<Shoot_Day__c> queryBoundedShootDays(
        Date startDate,
        Date endDate,
        Datetime rangeStartDt,
        Datetime rangeEndDt,
        Id productionId,
        Set<Id> crewMatchedShootDayIds,
        String shootStatus
    ) {
        List<String> whereClauses = new List<String>{
            '((Start_Time__c != null AND End_Time__c != null AND Start_Time__c < :rangeEndDt AND End_Time__c > :rangeStartDt) OR (Shoot_Date__c >= :startDate AND Shoot_Date__c <= :endDate))'
        };
        Map<String, Object> bindVars = new Map<String, Object>{
            'startDate' => startDate,
            'endDate' => endDate,
            'rangeStartDt' => rangeStartDt,
            'rangeEndDt' => rangeEndDt
        };

        if (productionId != null) {
            whereClauses.add('Production__c = :productionId');
            bindVars.put('productionId', productionId);
        }
        if (crewMatchedShootDayIds != null) {
            whereClauses.add('Id IN :crewMatchedShootDayIds');
            bindVars.put('crewMatchedShootDayIds', crewMatchedShootDayIds);
        }
        if (String.isNotBlank(shootStatus)) {
            whereClauses.add('Status__c = :shootStatus');
            bindVars.put('shootStatus', shootStatus);
        }

        String soql =
            'SELECT Id, Name, Production__c, Production__r.Name, Production__r.Status__c, ' +
            'Primary_Location__c, Primary_Location__r.Name, Day_Number__c, Shoot_Date__c, ' +
            'Start_Time__c, End_Time__c, Actual_End_Time__c, Status__c, Unit_Type__c, ' +
            'Scene_Numbers__c, Assigned_Crew_Count__c, Weather_Backup_Plan__c, Shoot_Notes__c ' +
            'FROM Shoot_Day__c WHERE ' +
            String.join(whereClauses, ' AND ') +
            ' ORDER BY Shoot_Date__c ASC, Start_Time__c ASC NULLS LAST, Name ASC LIMIT 1000';

        return Database.queryWithBinds(soql, bindVars, AccessLevel.USER_MODE);
    }

    private static Map<Id, List<Assignment__c>> queryAssignmentsByShootDays(Set<Id> shootDayIds) {
        Map<Id, List<Assignment__c>> grouped = new Map<Id, List<Assignment__c>>();
        if (shootDayIds == null || shootDayIds.isEmpty() || !Schema.sObjectType.Assignment__c.isAccessible()) {
            return grouped;
        }

        for (Assignment__c asn : [
            SELECT
                Id,
                Name,
                Shoot_Day__c,
                Crew_Member__c,
                Crew_Member__r.Name,
                Role_On_Day__c,
                Department__c,
                Start_Time__c,
                End_Time__c,
                Status__c,
                Notes__c
            FROM Assignment__c
            WHERE Shoot_Day__c IN :shootDayIds
            WITH USER_MODE
            ORDER BY Shoot_Day__c ASC, Start_Time__c ASC NULLS LAST, Name ASC
            LIMIT 2000
        ]) {
            if (!grouped.containsKey(asn.Shoot_Day__c)) {
                grouped.put(asn.Shoot_Day__c, new List<Assignment__c>());
            }
            grouped.get(asn.Shoot_Day__c).add(asn);
        }
        return grouped;
    }

    private static List<Production__c> queryAccessibleProductions(Boolean includeBudget) {
        List<String> selectFields = new List<String>{
            'Id',
            'Name',
            'Production_Code__c',
            'Production_Type__c',
            'Status__c',
            'Start_Date__c',
            'End_Date__c',
            'Total_Shoot_Days__c',
            'Completed_Shoot_Days__c'
        };
        if (includeBudget) {
            selectFields.addAll(new List<String>{
                'Total_Budget__c',
                'Total_Actual_Spend__c',
                'Pending_Expense_Amount__c',
                'Remaining_Budget__c',
                'Budget_Utilization_Pct__c',
                'Budget_Alert_Status__c'
            });
        }
        String soql =
            'SELECT ' +
            String.join(selectFields, ', ') +
            ' FROM Production__c ORDER BY Start_Date__c ASC NULLS LAST, Name ASC LIMIT 200';
        return Database.queryWithBinds(soql, new Map<String, Object>(), AccessLevel.USER_MODE);
    }

    private static ShootDayEventDTO toShootDayEventDTO(Shoot_Day__c sd, List<Assignment__c> rawAssignments) {
        ShootDayEventDTO dto = new ShootDayEventDTO();
        dto.id = sd.Id;
        dto.name = sd.Name;
        dto.productionId = sd.Production__c;
        dto.productionName = sd.Production__r != null ? sd.Production__r.Name : null;
        dto.productionStatus = sd.Production__r != null ? sd.Production__r.Status__c : null;
        dto.locationId = sd.Primary_Location__c;
        dto.locationName = sd.Primary_Location__r != null ? sd.Primary_Location__r.Name : 'TBD';
        dto.dayNumber = sd.Day_Number__c;
        dto.shootDate = sd.Shoot_Date__c;
        dto.shootDateIso = sd.Shoot_Date__c != null ? String.valueOf(sd.Shoot_Date__c) : null;
        dto.startTime = sd.Start_Time__c;
        dto.endTime = sd.End_Time__c;
        dto.actualEndTime = sd.Actual_End_Time__c;
        dto.status = sd.Status__c;
        dto.unitType = sd.Unit_Type__c;
        dto.sceneNumbers = sd.Scene_Numbers__c;
        dto.assignedCrewCount = sd.Assigned_Crew_Count__c != null ? Integer.valueOf(sd.Assigned_Crew_Count__c) : 0;
        dto.weatherBackupPlan = sd.Weather_Backup_Plan__c;
        dto.shootNotes = sd.Shoot_Notes__c;

        Date startLocal = sd.Start_Time__c != null ? sd.Start_Time__c.date() : sd.Shoot_Date__c;
        Date endLocal = sd.End_Time__c != null ? sd.End_Time__c.addSeconds(-1).date() : startLocal;
        if (startLocal == null) {
            startLocal = endLocal;
        }
        if (endLocal == null || endLocal < startLocal) {
            endLocal = startLocal;
        }

        dto.startDateKey = startLocal != null ? String.valueOf(startLocal) : null;
        dto.endDateKey = endLocal != null ? String.valueOf(endLocal) : null;
        dto.isOvernight = sd.Start_Time__c != null && sd.End_Time__c != null && endLocal > startLocal;
        dto.startTimeLabel = sd.Start_Time__c != null ? sd.Start_Time__c.format('h:mm a') : '';
        dto.endTimeLabel = sd.End_Time__c != null ? sd.End_Time__c.format('h:mm a') : '';
        dto.timeWindowLabel = formatWindowLabel(sd.Start_Time__c, sd.End_Time__c, dto.isOvernight);

        dto.assignments = new List<AssignmentDTO>();
        Integer liveActiveCount = 0;
        if (rawAssignments != null) {
            for (Assignment__c asn : rawAssignments) {
                AssignmentDTO asnDto = toAssignmentDTO(asn);
                dto.assignments.add(asnDto);
                if (!asnDto.isCancelledOrNoShow) {
                    liveActiveCount++;
                }
            }
        }
        dto.activeCrewCount = liveActiveCount;
        return dto;
    }

    private static AssignmentDTO toAssignmentDTO(Assignment__c asn) {
        AssignmentDTO dto = new AssignmentDTO();
        dto.id = asn.Id;
        dto.name = asn.Name;
        dto.crewMemberId = asn.Crew_Member__c;
        dto.crewMemberName = asn.Crew_Member__r != null ? asn.Crew_Member__r.Name : null;
        dto.roleOnDay = asn.Role_On_Day__c;
        dto.department = asn.Department__c;
        dto.startTime = asn.Start_Time__c;
        dto.endTime = asn.End_Time__c;
        dto.status = asn.Status__c;
        dto.notes = asn.Notes__c;
        dto.isCancelledOrNoShow = !CineSlateConstants.isAssignmentBlocking(asn.Status__c);
        dto.isOvernight =
            asn.Start_Time__c != null &&
            asn.End_Time__c != null &&
            asn.End_Time__c.addSeconds(-1).date() > asn.Start_Time__c.date();
        dto.timeWindowLabel = formatWindowLabel(asn.Start_Time__c, asn.End_Time__c, dto.isOvernight);
        return dto;
    }

    private static ProductionSummaryDTO toProductionSummaryDTO(Production__c prod, Boolean canViewBudget) {
        ProductionSummaryDTO dto = new ProductionSummaryDTO();
        dto.id = prod.Id;
        dto.name = prod.Name;
        dto.productionCode = prod.Production_Code__c;
        dto.productionType = prod.Production_Type__c;
        dto.status = prod.Status__c;
        dto.startDate = prod.Start_Date__c;
        dto.endDate = prod.End_Date__c;
        dto.totalShootDays = prod.Total_Shoot_Days__c != null ? Integer.valueOf(prod.Total_Shoot_Days__c) : 0;
        dto.completedShootDays = prod.Completed_Shoot_Days__c != null
            ? Integer.valueOf(prod.Completed_Shoot_Days__c)
            : 0;

        if (canViewBudget) {
            dto.totalBudget = (Decimal) prod.get('Total_Budget__c');
            dto.totalActualSpend = (Decimal) prod.get('Total_Actual_Spend__c');
            dto.pendingExpenseAmount = (Decimal) prod.get('Pending_Expense_Amount__c');
            dto.remainingBudget = (Decimal) prod.get('Remaining_Budget__c');
            dto.budgetUtilizationPct = (Decimal) prod.get('Budget_Utilization_Pct__c');
            dto.budgetAlertStatus = (String) prod.get('Budget_Alert_Status__c');
        }
        return dto;
    }

    private static Boolean matchesSearch(ShootDayEventDTO dto, String needle) {
        if (containsNormalized(dto.name, needle) ||
            containsNormalized(dto.productionName, needle) ||
            containsNormalized(dto.locationName, needle) ||
            containsNormalized(dto.sceneNumbers, needle) ||
            containsNormalized(dto.unitType, needle) ||
            containsNormalized(dto.status, needle) ||
            containsNormalized(dto.shootNotes, needle)) {
            return true;
        }
        for (AssignmentDTO asn : dto.assignments) {
            if (containsNormalized(asn.crewMemberName, needle) ||
                containsNormalized(asn.roleOnDay, needle) ||
                containsNormalized(asn.department, needle)) {
                return true;
            }
        }
        return false;
    }

    private static Boolean containsNormalized(String candidate, String needle) {
        return String.isNotBlank(candidate) && candidate.toLowerCase().contains(needle);
    }

    private static String normalizeSearchTerm(String rawSearch) {
        if (String.isBlank(rawSearch)) {
            return null;
        }
        String trimmed = rawSearch.trim().toLowerCase();
        return trimmed.length() > MAX_SEARCH_LENGTH ? trimmed.substring(0, MAX_SEARCH_LENGTH) : trimmed;
    }

    private static String formatWindowLabel(Datetime startDt, Datetime endDt, Boolean isOvernight) {
        if (startDt == null && endDt == null) {
            return 'Time TBD';
        }
        String startStr = startDt != null ? startDt.format('h:mm a') : '?';
        String endStr = endDt != null ? endDt.format('h:mm a') : '?';
        return startStr + ' - ' + endStr + (isOvernight ? ' (+1d)' : '');
    }

    private static Decimal zeroIfNull(Decimal val) {
        return val == null ? 0 : val;
    }

    private static AuraHandledException createAuraError(String message) {
        AuraHandledException ex = new AuraHandledException(message);
        ex.setMessage(message);
        return ex;
    }
}
