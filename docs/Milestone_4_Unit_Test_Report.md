# CineSlate 360 – Milestone 4 Unit, Regression & Live Execution Report

> **Target Org:** `CineSlateDev` (`Developer Edition`, `API 68.0`)  
> **Post-Deploy Live Run ID (`RunLocalTests`):** **`707gL00001oO6dv`** (`0` Failures, **`96%` Org-Wide & Test Run Coverage**, `577/598` lines)  
> **Preserved M1/M2 Regression ID:** **`0AfgL00000jkaY2SAI`** (`10/10` Passed, `69,068 ms`)  
> **Dry-Run Pre-Deploy Check ID:** **`0AfgL00000jk9pbSAA`** (`265/265` Components, `22/22` Methods Passed, `0` Warnings)

---

## 1. Milestone 4 Apex Unit Tests (`CineSlateCalendarControllerTest` — `5/5` Passed)

Note on Salesforce CLI test runner reporting: `RunLocalTests` (`707gL00001oO6dv`) reports `testsRan: 25` in the CLI summary (which includes Salesforce internal `@TestSetup` invocations), while the `tests` array executes all **`22` distinct `@IsTest` methods (`17` M3 + `5` M4) with `0` failures and `0` skipped**.

| Class & Method | Outcome | Runtime (ms) | Verified Scenarios |
| :--- | :---: | :---: | :--- |
| `CineSlateCalendarControllerTest.testAdminContextMonthlyAndOvernightBoundary` | **Pass** | `464` | Monthly query (`Feb 1–28`), timezone population, overnight `Jan 31 21:00 -> Feb 1 05:00` boundary spillover & `(+1d)` label, `canViewBudget=true`, `canViewExpenses=true` |
| `CineSlateCalendarControllerTest.testWeeklyProductionCrewStatusAndSearchFilters` | **Pass** | `554` | Weekly grid window, Production filter, Crew Member filter excluding `Cancelled`, Shoot Status filter, crew/role/notes search hits, `>100`-char search truncation, empty month/crew windows |
| `CineSlateCalendarControllerTest.testSchedulerAndCrewFlsAndPrivateSharingIsolation` | **Pass** | `1214` | Finance sees `$400,000` budget / `$340,000` Approved roll-up / `85%` `Warning` alert count; Scheduler & Crew Read Only receive `canViewBudget=false` & `null` budgets; unshared `Private` Production hidden |
| `CineSlateCalendarControllerTest.testNegativeValidationAndUnauthorizedAccess` | **Pass** | `205` | Null start date, inverted date range, `>95`-day window rejected cleanly via `AuraHandledException`; bare user with zero CineSlate PermSets rejected on all 3 endpoints |
| `CineSlateCalendarControllerTest.testBulkTwoHundredShootDaysAndAssignments` | **Pass** | `2292` | `205` Shoot Days + `205` non-overlapping Assignments across 70-day window queried under `< 20` SOQL |

---

## 2. Code Coverage Breakdown (Pre-Deploy `0AfgL00000jk9pbSAA` & Post-Deploy `707gL00001oO6dv`)

| Apex Component | Covered / Total Lines | Coverage % | Target (`>= 75%` / `>= 95%`) |
| :--- | :---: | :---: | :---: |
| **`CineSlateCalendarController`** *(New M4)* | **`362 / 380`** | **`95.26%`** | Exceeds `95%` |
| `CineSlateConstants` | `5 / 5` | `100.00%` | Pass |
| `AssignmentService` | `105 / 106` | `99.06%` | Pass |
| `ProductionService` | `35 / 37` | `94.59%` | Pass |
| `CallSheetService` | `33 / 33` | `100.00%` | Pass |
| `ProductionTriggerHandler`, `ShootDayTriggerHandler`, `AssignmentTriggerHandler` | `12/12`, `11/11`, `11/11` | `100.00%` | Pass |
| `ProductionTrigger`, `ShootDayTrigger`, `AssignmentTrigger` | `1/1`, `1/1`, `1/1` | `100.00%` | Pass |
| **Org-Wide / Combined CineSlate Total (`707gL00001oO6dv`)** | **`577 / 598`** | **`96%` (`96.49%`)** | Exceeds `75%` Org Minimum |

---

## 3. Regressions & Live Analytics Verification

1. **Milestone 3 Apex Regression (`707gL00001oO6dv`):** All **`17/17`** M3 test methods (`ProductionServiceTest` `4`, `CallSheetServiceTest` `4`, `AssignmentServiceTest` `8`, `CineSlate_M3_IntegrationTest` `1`) passed with `0` failures.
2. **Milestone 1 & 2 Preserved Verification Suite (`0AfgL00000jkaY2SAI`):** Non-persisted dry-run execution of `CineSlate_M2C_FlowVerificationTest`, `CineSlate_M2D_ApprovalVerificationTest`, and `CineSlate_M2_E2E_IntegrationTest` passed **`10/10`** (`0` failures, `69,068 ms`) after M4 deployment.
3. **Live Native Report Execution (`m4_live_check.apex`):** All **`11/11`** deployed reports executed with `allData=true` and `0` errors against the live `22` demonstration rows.
4. **Live Calendar & Command Center (`m4_live_check.apex`):** Verified `CC_LIVE` (`2` productions, `1` upcoming shoot, `3` active assignments, `$600k` budget, `$20k` spend, `$3k` pending, `3.33%` utilization) and `CAL_DEC26` (`3` shoots, `1` overnight `Pier Overnight`, `3` non-cancelled assignments, `2` distinct crew).
5. **Non-Apex LWC Testing Note:** LWC Jest unit tests were not configured/executed locally (`node_modules/@salesforce/sfdx-lwc-jest` absent in workspace); LWC compilation, template/controller bindings, and Apex wire contract behavior were validated directly in Salesforce via `0AfgL00000jkKLCSA2` (`34/34` deployment) and `CineSlateCalendarControllerTest`.
