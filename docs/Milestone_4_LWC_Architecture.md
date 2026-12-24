# CineSlate 360 – Milestone 4 LWC & Command Center Architecture

> **Milestone 4 Owner:** Nitin Singh (`ZOROsingh077`) | **Target Org:** `CineSlateDev` (`API 68.0`, `America/Los_Angeles`)  
> **Git Baseline:** `milestone-4` synced with `origin/main` @ `7861476` | **Live Deployment ID:** `0AfgL00000jkKLCSA2`  
> **Requirements Disclosure:** Local `requirements/` folder contained `0` PDF files; architecture reflects explicit Capstone Milestone 4 deliverables paired with Milestone 1–3 contracts.

---

## 1. Component Architecture Overview

Milestone 4 introduces a native Lightning Web Component presentation layer backed by one sharing- and FLS-enforced Apex controller and hosted inside the existing `CineSlate_360` Lightning Application:

```text
CineSlate_360 (.app-meta.xml)
 └── CineSlate_Command_Center (CustomTab -> AppPage FlexiPage)
      └── c-cine-slate-command-center (LWC Container)
           ├── Hero Banner + Refresh All Action (`refreshApex`)
           ├── Quick Navigation Strip (`NavigationMixin` Object/Analytics Shortcuts)
           ├── Executive KPI Cards + FLS-Gated Budget Overview Card
           ├── Productions Table & Upcoming Shoot Days Queue
           └── c-cine-slate-shoot-calendar (Child LWC)
                ├── Month / Week Grid & Navigation (`Prev`, `Today`, `Next`, `Jump to Date`)
                ├── Multi-Filter Bar (`Production`, `Crew Member`, `Status`, `Debounced Search`)
                ├── Overnight Continuation & Color-Coded Shoot Day Cards
                └── Shoot Day Detail & Crew Roster Inspector Modal (`NavigationMixin` Links)
```

---

## 2. Backend Controller Layer (`CineSlateCalendarController.cls`)

- **Security Model:** `public with sharing` + `WITH USER_MODE` / `AccessLevel.USER_MODE` on every SOQL query (`Production__c`, `Shoot_Day__c`, `Crew_Member__c`, `Assignment__c`).
- **FLS Enforcement & Budget Stripping:**
  - `isBudgetAccessible()` inspects `DescribeFieldResult.isAccessible()` for all six `Production__c` budget fields (`Total_Budget__c`, `Total_Actual_Spend__c`, `Pending_Expense_Amount__c`, `Remaining_Budget__c`, `Budget_Utilization_Pct__c`, `Budget_Alert_Status__c`).
  - Dynamic SOQL appends financial columns only when `canViewBudget == true`. When false (`CineSlate_Scheduler_Coordinator`, `CineSlate_Crew_Read_Only`), financial DTO properties remain `null` in wire JSON payloads.
- **PII & Compensation Exclusion:**
  - Controller never selects `Crew_Member__c` contact/rate fields (`Email__c`, `Email_Normalized__c`, `Phone__c`, `Emergency_Contact_Name__c`, `Emergency_Contact_Phone__c`, `Day_Rate__c`, `Overtime_Hourly_Rate__c`), `Shoot_Day__c.Daily_Budget_Cap__c`, or `Assignment__c` compensation fields (`Agreed_Day_Rate__c`, `Overtime_Hours__c`, `Estimated_Pay__c`).
- **Cacheable Read-Only Endpoints:**
  - `getCalendarContext()`: returns accessible Productions, active Crew Members, active `Shoot_Day__c.Status__c` picklist entries, user timezone metadata, and FLS capability booleans.
  - `getCalendarData(startDate, endDate, productionId, crewMemberId, shootStatus, searchTerm)`: validates `<= 95`-day window, resolves optional active `Assignment__c` crew matches (excluding `Cancelled`/`No-Show` via `CineSlateConstants.isAssignmentBlocking`), runs bounded date/DateTime overlap query (`LIMIT 1000`), bulk-fetches child assignments (`LIMIT 2000`), and applies normalized text filtering.
  - `getCommandCenterSummary()`: computes Production portfolio KPIs, shoot day counts, upcoming queue preview (`LIMIT 6`), and FLS-gated portfolio budget metrics.

---

## 3. LWC Component Design

| Artifact | Path | Responsibilities |
| :--- | :--- | :--- |
| Interactive Shoot Calendar | [cineSlateShootCalendar](../force-app/main/default/lwc/cineSlateShootCalendar/cineSlateShootCalendar.js) | Month/Week matrix computation, UTC date-key arithmetic matched to server user-timezone `startDateKey`/`endDateKey`, 300ms debounced search, status color tokens, overnight continuation pills, modal roster view, `refreshApex`, responsive desktop/tablet/mobile layouts |
| Command Center | [cineSlateCommandCenter](../force-app/main/default/lwc/cineSlateCommandCenter/cineSlateCommandCenter.js) | KPI ribbon, FLS-protected budget panel & utilization progress bar (`80%`/`100%` tiers matching `CineSlate_Production_Budget_Control`), record/object navigation buttons, synchronized parent+child refresh |
| App Page & Tab | [CineSlate_Command_Center.flexipage-meta.xml](../force-app/main/default/flexipages/CineSlate_Command_Center.flexipage-meta.xml) & [CineSlate_Command_Center.tab-meta.xml](../force-app/main/default/tabs/CineSlate_Command_Center.tab-meta.xml) | Native `flexipage:defaultAppHomeTemplate` AppPage exposed inside `CineSlate_360` right after `Home` |
