# CineSlate 360 – Command Center User & Operations Guide

> **Lightning Application:** `CineSlate_360` (`Standard Navigation`, `11` Navigation Tabs)  
> **AppPage & Tab:** `CineSlate_Command_Center` (*Command Center*, placed immediately after `Home`)  
> **LWC:** `c:cineSlateCommandCenter` wrapping `c:cineSlateShootCalendar`

---

## 1. Command Center Layout & Capabilities

1. **Executive Hero Header & Synchronized Refresh:**
   - Displays current Salesforce user timezone (`UserInfo.getTimeZone()`) and `Refresh All Data` action calling `refreshApex` across KPI summary data and child calendar data simultaneously.
2. **Quick Navigation Ribbon:**
   - One-click `NavigationMixin` buttons to open `Productions`, `Shoot Days`, `Crew Members`, `Assignments`, `Locations`, `Location Bookings`, `Reports`, `Dashboards`, plus conditional `Expenses` (shown only when `Schema.sObjectType.Expense__c.isAccessible()` is true, hiding the Expenses button from `Crew Read Only`).
3. **Executive KPI Ribbon (Live `CineSlateDev` Observed Totals):**
   - **Total Productions:** `2`
   - **Active Productions:** `2` (`Principal Photography`, `Pre-Production`) with `3` total Shoot Days
   - **Upcoming Shoot Days (`TODAY+`):** `1` (`CS360-TEST Commercial Day 01` on `2026-12-28`, scheduled within next `7` days)
   - **Crew Assignments:** `3` non-cancelled assignments (`1` currently `Confirmed`)
4. **FLS-Gated Budget Overview Card:**
   - Rendered **exclusively** when `canViewBudget == true` (`Production Admin` & `Finance Controller`).
   - Live totals on `CineSlateDev`: Budget `$600,000.00`, Approved/Paid Spend `$20,000.00`, Pending Approval `$3,000.00`, Remaining Budget `$580,000.00`, Utilization `3.33%`, Budget Alert Count `0`.
   - Completely stripped from both Apex response DTOs and LWC DOM for `Scheduler Coordinator` and `Crew Read Only`.
5. **Productions Portfolio Table & Upcoming Shoots Queue:**
   - Side-by-side responsive cards providing clickable Production record links (`Done / Total` shoot progress, conditional Budget/Utilization/Alert columns) and next upcoming non-wrapped/non-cancelled Shoot Days.
6. **Embedded Interactive Shoot Calendar:**
   - Full `c:cineSlateShootCalendar` initialized to the active month (`December 2026`) so all live synthetic demo shoots (`Dec 15`, `Dec 20–21 Pier Overnight`, `Dec 28`) appear immediately upon opening `Command Center`.

---

## 2. Permission Set Access Summary

All four existing Permission Sets (`CineSlate_Production_Admin`, `CineSlate_Finance_Controller`, `CineSlate_Scheduler_Coordinator`, `CineSlate_Crew_Read_Only`) now include:
- `<classAccesses>` -> `CineSlateCalendarController` (`enabled = true`)
- `<tabSettings>` -> `CineSlate_Command_Center` (`visibility = Visible`)
- Zero CRUD, FLS, or Profile escalations.
