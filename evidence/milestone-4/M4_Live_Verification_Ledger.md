# CineSlate 360 – Milestone 4 Live Verification Ledger (`CineSlateDev`)

> **Date:** `2026-12-24` | **Branch:** `milestone-4` (`7861476` baseline) | **API Version:** `68.0`

## 1. Command & Verification Ledger

- **Pre-Deploy Dry-Run (`0AfgL00000jk9pbSAA`):** `265/265` components succeeded, `22/22` test methods passed (`0` failures, `0` warnings), `CineSlateCalendarController = 362/380` (`95.26%`).
- **Live Scoped Deploy (`0AfgL00000jkKLCSA2`):** `34/34` M4 components created/updated, `22/22` test methods passed (`0` errors).
- **Live `RunLocalTests` (`707gL00001oO6dv`):** `22/22` distinct test methods (`CLI summary testsRan=25`), `0` failures, `0` skipped, **`96%` Org-Wide & Test Run Coverage (`577/598` lines)**.
- **Post-Deploy Preserved M1/M2 Regression (`0AfgL00000jkaY2SAI`):** `10/10` methods in `CineSlate_M2C_FlowVerificationTest`, `CineSlate_M2D_ApprovalVerificationTest`, and `CineSlate_M2_E2E_IntegrationTest` passed (`69,068 ms`).
- **Runtime Folder & Report Security Probe (`0AfgL00000jkQ5fSAE`):** `CineSlateM4SecRuntimeProbeTest` passed (`1/1`, `3,625 ms`, rolled back cleanly). Verified `Finance User` (`CineSlate_Finance_Team`) accessed both Finance+Scheduling reports and `3/3` Dashboards, whereas `Scheduler` (`CineSlate_Scheduler_Team`) and `Crew Read Only` (`CineSlate_Crew_Viewers`) saw only `Shoot_Day_Status_Breakdown` + `CineSlate_Crew_Scheduling_Dashboard` and raised exceptions on `Production_Budget_vs_Actual`.
- **Live `m4_live_check.apex` Execution:**
  - `DEMO_PROD=2`, `DEMO_SHOOT=3`, `DEMO_CREW=3`, `DEMO_ASN=5`, `DEMO_LOC=2`, `DEMO_BOOK=2`, `DEMO_EXP=5` (`22` total).
  - `TB_TRAIN=2`, `TB_PASSENGER=1`, `TB_BOOKING=0`, `TB_FLOW|Passenger_Registration_Flow|Active=true|Ver=1`.
  - `TEMP_USERS=0`.
  - `11/11` Reports executed (`allData=true`): `Budget_Utilization_Overview` (`2.00%`), `Budget_Variance_Analysis` (`$600,000.00`), `Crew_Assignments_by_Production` (`5`), `Crew_Assignments_by_Status` (`5`), `Crew_Utilization_and_Scheduling` (`1`), `Expenses_by_Approval_Status` (`$31,750.00`), `Expenses_by_Category` (`$31,750.00`), `Production_Budget_vs_Actual` (`$600,000.00`), `Production_Status_Summary` (`3`), `Shoot_Day_Status_Breakdown` (`3`), `Upcoming_Shoot_Days` (`allData=true`, `1` group).
  - `CC_LIVE|prods=2|active=2|upcoming=1|totalDays=3|activeAsn=3|confirmedAsn=1|budget=600000.00|spend=20000.00|pending=3000.00|rem=580000.00|util=3.33`
  - `CAL_DEC26|events=3|overnight=1|asn=3|crew=2`
  - `FLOW`: `6` Active (`Crew_Email_Normalization`, `Shoot_Day_Prep`, `Expense_Submission_Prep` v2, `Production_Budget_Control` v2, `Expense_Approval_Sync`, `Shoot_Day_Call_Sheet_Reminder` v5), `1` Draft (`Assignment_Clash_Prevention`).
  - `APPROVAL|CineSlate_Expense_Approval|State=Active|Obj=Expense__c`
  - `CRON|CineSlate_Shoot_Day_Call_Sheet_Reminder-5|State=WAITING|Next=2026-12-24 14:00:00|Prev=2026-12-23 14:00:33|Count=1`
- **Tooling Workflow Rule Check:** `Expense_Notify_On_Submitted`, `Expense_Notify_On_Approved`, `Expense_Notify_On_Rejected` confirmed `active=false`.
- **Full Post-Deploy Parity Dry-Run (`0AfgL00000jkkAnSAI`):** `265/265` components succeeded, `0` Created, `0` Errors.
