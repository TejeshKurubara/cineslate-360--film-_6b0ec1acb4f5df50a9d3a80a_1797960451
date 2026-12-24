# CineSlate 360 – Reports & Dashboards Guide (Milestone 4)

> **Deliverable Mapping:** SkillWallet Deliverable #5 — *Budget Dashboard* + Executive & Crew Scheduling Analytics  
> **Live Deployment ID:** `0AfgL00000jkKLCSA2` | **Runtime Persona Verification:** `0AfgL00000jkQ5fSAE` (`CineSlateM4SecRuntimeProbeTest`)

---

## 1. Custom Report Types (`5` Deployed)

| Report Type API Name | Base & Join Hierarchy | Security Purpose |
| :--- | :--- | :--- |
| `CineSlate_Productions_Summary` | `Production__c` | Executive portfolio, budget vs actual, utilization, and variance metrics |
| `CineSlate_Productions_With_Expenses` | `Production__c` -> `Expenses__r` | Category spend breakdown and approval workflow audit (without Crew PII) |
| `CineSlate_Productions_With_Shoot_Days` | `Production__c` -> `Shoot_Days__r` | Upcoming shoots & shoot status reporting; **omits `Total_Budget__c`, `Daily_Budget_Cap__c`, and all cost fields by schema definition** |
| `CineSlate_Productions_With_Assignments` | `Production__c` -> `Shoot_Days__r` -> `Assignments__r` | Cross-production crew assignment coverage; **omits pay rates and Crew PII** |
| `CineSlate_Crew_With_Assignments` | `Crew_Member__c` -> `Assignments__r` | Crew utilization & assignment status breakdown; **omits `Email__c`, `Phone__c`, `Emergency_Contact_*`, `Day_Rate__c`, `Estimated_Pay__c`** |

---

## 2. Folder Security & Isolation Matrix

| Folder DeveloperName | Folder Type | Shared With (`folderShares: View`) | Excluded Personas |
| :--- | :--- | :--- | :--- |
| `CineSlate_Finance_Executive_Reports` | Report Folder | `CineSlate_Finance_Team` (+ Admin owner) | `Scheduler Coordinator`, `Crew Read Only` |
| `CineSlate_Executive_Finance_Dashboards` | Dashboard Folder | `CineSlate_Finance_Team` (+ Admin owner) | `Scheduler Coordinator`, `Crew Read Only` |
| `CineSlate_Scheduling_Crew_Reports` | Report Folder | `CineSlate_Finance_Team`, `CineSlate_Scheduler_Team`, `CineSlate_Crew_Viewers` | Unauthenticated / non-CineSlate users |
| `CineSlate_Crew_Scheduling_Dashboards` | Dashboard Folder | `CineSlate_Finance_Team`, `CineSlate_Scheduler_Team`, `CineSlate_Crew_Viewers` | Unauthenticated / non-CineSlate users |

---

## 3. Native Reports Inventory (`11` Deployed & Live-Executed)

All 11 reports were executed live in `CineSlateDev` via `Reports.ReportManager.runReport(id, true)` (`m4_live_check.apex`):

| # | Folder | Report API Name | Report ID | Live Observed Top Result (`allData=true`) |
| :-: | :--- | :--- | :--- | :--- |
| 1 | Finance/Exec | `Production_Budget_vs_Actual` | `00OgL00000Hdz0HUAR` | `$600,000.00` Budget (`2` groups) |
| 2 | Finance/Exec | `Budget_Utilization_Overview` | `00OgL00000Hdz0DUAR` | `2.00%` avg across 2 Productions (`2` groups) |
| 3 | Finance/Exec | `Budget_Variance_Analysis` | `00OgL00000Hdz0EUAR` | `$600,000.00` + Summary Formula `FORMULA1` (`2` groups) |
| 4 | Finance/Exec | `Expenses_by_Category` | `00OgL00000Hdz0GUAR` | `$31,750.00` across `5` category groups |
| 5 | Finance/Exec | `Expenses_by_Approval_Status` | `00OgL00000Hdz0FUAR` | `$31,750.00` across `5` approval status groups |
| 6 | Finance/Exec | `Production_Status_Summary` | `00OgL00000Hdz0IUAR` | `3` shoot days across `2` status groups |
| 7 | Sched/Crew | `Upcoming_Shoot_Days` | `00OgL00000Hdz0NUAR` | Upcoming `TODAY+` filter (`1` group: `Commercial Day 01`) |
| 8 | Sched/Crew | `Shoot_Day_Status_Breakdown` | `00OgL00000Hdz0MUAR` | `3` active crew slots across `3` shoot statuses |
| 9 | Sched/Crew | `Crew_Assignments_by_Production` | `00OgL00000Hdz0JUAR` | `5` assignments across `2` productions |
| 10 | Sched/Crew | `Crew_Assignments_by_Status` | `00OgL00000Hdz0KUAR` | `5` assignments across `4` statuses |
| 11 | Sched/Crew | `Crew_Utilization_and_Scheduling` | `00OgL00000Hdz0LUAR` | Avg `1` active assignment across `3` crew members |

---

## 4. Native Lightning Dashboards (`3` Deployed — `LoggedInUser` Dynamic Context)

All three dashboards use **`<dashboardType>LoggedInUser</dashboardType>`**, verified under Developer Edition dynamic dashboard limits (`2` standard Enablement dashboards + `3` CineSlate dashboards = `5`), so every viewer sees strictly their own authorized records and FLS fields—zero System Administrator privilege escalation!

1. **`CineSlate_Executive_Dashboard`** (`01ZgL00000AWoK7UAL`, Folder: `CineSlate_Executive_Finance_Dashboards`): Total Budget Metric, Actual Spend Metric, Remaining Budget Metric, Utilization Gauge (`80%`/`100%`), Budget vs Actual Column Chart, Production Status Donut, Expense Approval Bar Chart, Shoot Day Status Donut.
2. **`CineSlate_Budget_Monitoring_Dashboard`** (`01ZgL00000AWoK6UAL`, Folder: `CineSlate_Executive_Finance_Dashboards`): Utilization Alert Gauge (`80%` Warning / `100%` Critical), Total Budget Metric, Pending Approval Spend Metric, Budget vs Actual Column Chart, Budget Variance Bar Chart, Spend by Category Donut, Expense Pipeline Bar Chart.
3. **`CineSlate_Crew_Scheduling_Dashboard`** (`01ZgL00000AWoK5UAL`, Folder: `CineSlate_Crew_Scheduling_Dashboards`): Total Shoot Days, Upcoming Shoot Days, Total Crew Assignments, Active Assigned Crew Slots Metrics, Shoot Day Status Donut, Assignments by Production Bar Chart, Assignments by Status Column Chart, Crew Utilization Bar Chart (zero budget/rate exposure).
