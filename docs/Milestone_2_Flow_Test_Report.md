# CineSlate 360 – Milestone 2 Flow Test Report (Phase M2C)

> [!NOTE]
> **Final M2E/M2F Reconciliation:** This Phase M2C Flow unit verification report is supplemented by Phase M2D approval verification (`Milestone_2_Approval_Test_Report.md`) and consolidated into the preserved non-deployable test suite under `verification/tests/classes/` (`CineSlate_M2C_FlowVerificationTest`, `CineSlate_M2D_ApprovalVerificationTest`, `CineSlate_M2_E2E_IntegrationTest`). See [Milestone_2_Final_Test_Report.md](./Milestone_2_Final_Test_Report.md) for final consolidated results.

> **Target Org Alias:** `CineSlateDev` | **Test Deploy ID:** `0AfgL00000jVv05SAC` (`5/5` Methods Passed, `0` Failed, `20.29s`) | **Execution Model:** Rolled-back `@isTest` `--dry-run` (`RunSpecifiedTests`) with synthetic `.invalid` users & `AccessLevel.USER_MODE`

---

## 1. Test Safety & Integrity Controls
- **Zero Persisted Data:** Executed cleanly as `--dry-run` metadata test validation; `0` test records and `0` Apex classes persisted in `CineSlateDev` (`ORG_APEX_CLASSES=0`).
- **Zero External Emails & Zero Real User Pings:** All 5 synthetic persona users (`admin`, `fin`, `sched`, `crew`, `inactiveFin`) were created strictly inside rolled-back `@testSetup` with `@cineslatem2c.invalid` domains. All `Production__c` alert owners/producers pointed exclusively to synthetic `.invalid` test users.
- **No Unrelated Edits:** Train Booking records (`Train__c=2, Passenger__c=1, Booking__c=0`) and CineSlate demo baseline records (`CS360-T01`, `CS360-T02`) remained untouched.

---

## 2. Verification Results by Test Method (`5/5` Passed in `0AfgL00000jVv05SAC`)

| Apex Test Method | Milestone 2 Test IDs Covered | Execution Type | Key Assertions Verified | Outcome |
| :--- | :--- | :---: | :--- | :---: |
| `testCrewEmailNormalizationDuplicateAndBulk` | `M2-EML-01`, `M2-EML-02`, `M2-EML-03`, `M2-SEC-01` | Runtime (`Active`) | `LOWER(TRIM)` on insert & update; `DUPLICATE_VALUE` on mixed-case/whitespace duplicate; `100`-row bulk insert + `50`-row bulk update; `USER_MODE` query denial for `Scheduler` (`Email_Normalized__c`) & `Crew` (`Email__c`); `Scheduler` Create denial on `Crew_Member__c`. | **Passed** |
| `testProductionBudgetControlThresholdsDuplicateResetAndBulk` | `M2-BUD-01`..`05`, `M2-SEC-01` | Runtime (`Active` v2) | Initial `Normal`; `79.99%` stays `Normal` (`Last_Budget_Alert_Date__c == null`); Pending `$25k` excluded from Actual Spend; exact `80.00%` -> `Warning` + timestamp set; `85.00%` suppresses duplicate alert timestamp overwrite; exact `100.00%` (`Paid`) -> `Critical`; budget raise to `50%` resets -> `Normal`; legacy `null` prior status treated as `Normal` -> `Critical`; `Total_Budget__c=0` blocked by M1 `Positive_Budget`; `30`-Expense bulk batch across 3 Productions; FLS blocks `Scheduler` read and `Finance` manual write on `Budget_Alert_Status__c`. | **Passed** |
| `testShootDayPrepRescheduleOvernightAndValidation` | `M2-REM-03`, `M2-SEC-01` | Runtime (`Active`) | Overnight `21:00–03:00 (+1d)` Shoot Day; `Shoot_Notes__c` update keeps `Call_Sheet_Reminder_Sent__c = true`; future `Shoot_Date__c` change resets flag & clears timestamp; time-only edit resets flag; `Postponed -> Scheduled` reopen resets flag; `Wrapped` edit retains audit state; M1 `Valid_Shoot_Date_Range` & `Valid_Shoot_DateTime_Window` enforced; `Scheduler` blocked from manual `Call_Sheet_Reminder_Sent__c` edit (`USER_MODE`). | **Passed** |
| `testExpenseSubmissionPrepSecurityAndBulk` | `M2-APR-04`, `M2-SEC-01` | Runtime (`Active`) | Active authorized `Producer__c` -> `Assigned_Approver__c`; unauthorized `Crew` / inactive `Finance` Producer safely falls back to active authorized Finance/Admin; unauthorized/inactive manual `Assigned_Approver__c` blocked by Flow `Custom Error`; authorized manual Admin override succeeds; `Rejected -> Submitted` clears stale `Approved_Date__c`; `Receipt_Required_On_Submit` (`>= $100`) enforced; `Scheduler` Draft create auto-resolves `Assigned_Approver__c` while `USER_MODE` blocks manual `Assigned_Approver__c` & `Approval_Status__c` writes and VR blocks `Approved`; `25`-Expense multi-Production bulk insert succeeds cleanly. | **Passed** |
| `testReminderQueryCriteriaInactiveFlowsAndTrainRegression` | `M2-REM-01`..`02` *(criteria parity)*, `M2-TRN-01` | Runtime Query Parity + Activation Gate | `Call_Sheet_Due_Tomorrow__c = true && Call_Sheet_Reminder_Sent__c = false` isolates tomorrow unsent Scheduled Shoot Day only (`1/3`); recipient SOQL + `Set<Id>` dedup returns `2` unique active Users across `6` Assignments (excluding `Cancelled`, `No-Show`, `Active__c=false`); asserts exact `4` Active / `3` Draft CineSlate Flows + active `Passenger_Registration_Flow`; confirms `America/Los_Angeles` org TZ unchanged. | **Passed** |

---

## 3. Explicit Status Breakdown: Runtime vs Metadata-Only vs Deferred

| Area | Verification Category | Exact Status & Evidence |
| :--- | :--- | :--- |
| Flows `1, 3, 4, 5` Core Logic & Bulk Safety | **Runtime Tested (Passed)** | Exercised live in `CineSlateDev` (`0AfgL00000jVv05SAC`) inside rolled-back `@isTest` with `AccessLevel.USER_MODE` & system Flows. Note: Catching Flow 5's v1 `$Record` mutation bug during this suite directly drove the v2 fix (`0AfgL00000jVrEESA0`). |
| Flow `2` (`CineSlate_Assignment_Clash_Prevention`) | **Metadata Validated & Deployed Inactive (`Draft`)** | Deploy `0AfgL00000jVmsrSAC` (`Draft`, v1). Intentionally inactive; runtime clash testing deferred/isolated per M3 Apex ownership by Esai Raghava. |
| Flow `6` (`CineSlate_Expense_Approval_Sync`) | **Metadata Validated & Deployed Inactive (`Draft`) — Deferred to M2D** | Deploy `0AfgL00000jVmsrSAC` (`Draft`, v1). Runtime `ProcessInstanceStep` post-commit async sync deferred until native `CineSlate_Expense_Approval` Process deploys in M2D. |
| Flow `7` (`CineSlate_Shoot_Day_Call_Sheet_Reminder`) Scheduled Execution & Fault Path | **Formula/Filter Criteria Parity Passed; Scheduled Batch Runtime Deferred to M2D** | Entry criteria & dedup SOQL parity verified (`testReminderQueryCriteriaInactiveFlowsAndTrainRegression`); fault-safe flag assignment & bulk `IN` lookups verified in XML (`0AfgL00000jVmsrSAC`, `Draft` v1). Live Scheduled batch dispatch deferred until recipient/schedule gate approval. |
