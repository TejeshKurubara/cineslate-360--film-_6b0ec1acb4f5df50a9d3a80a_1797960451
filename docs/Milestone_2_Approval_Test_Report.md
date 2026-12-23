# CineSlate 360 – Milestone 2 Approval & Security Test Report (Phase M2D)

> **Target Org Alias:** `CineSlateDev` | **Branch:** `milestone-2`  
> **Primary Tests:** `CineSlate_M2D_ApprovalVerificationTest` (`Deploy ID: 0AfgL00000jW1NGSA0`, **`4/4` Passed, `0` Failed, `25.56s`**) | **Post-M2D Regression:** `CineSlate_M2C_FlowVerificationTest` (`Deploy ID: 0AfgL00000jVPUtSAO`, **`5/5` Passed, `0` Failed, `17.96s`**) | **Isolated Live Async Proof:** Passed (`m2d_async_live_step1` / `m2d_async_live_step2`, `RemainingTmpProds=0`)

---

## 1. Execution Model & Strict Guardrails
- **Zero Persisted Test Classes or Records:** All Apex `@isTest` suites executed via `--dry-run --test-level RunSpecifiedTests` using synthetic `@cineslatem2d.invalid` / `@cineslatem2c.invalid` Standard Platform Users (`ORG_APEX_CLASSES=0`, `ORG_APEX_TRIGGERS=0`, `CS_SYNTH_COUNTS` unchanged).
- **Isolated Async Verification:** Because Salesforce does not fire `0`-minute Record-Triggered Flow `scheduledPaths` inside Apex `Test.stopTest()`, `CineSlate_Expense_Approval_Sync` was verified via an isolated synthetic record (`M2D-ASYNC-TMP`, `$150`/`$100,000` budget = `0.15%` `'Normal'` -> zero budget bell alerts, disabled Email Rules -> zero external emails) and immediately purged (`delete` + `emptyRecycleBin`, `RemainingTmpProds=0`).

---

## 2. Coverage of All 23 Phase M2D Test Requirements (`#1`–`#23`)

| # | Requirement Scenario | Matrix ID | Evidence Method / Run | Verified Result |
| :-: | :--- | :---: | :--- | :--- |
| 1 | Valid expense submission | `M2-APR-01` | `testValidApprovalLockingRollupPaidAndEmailTemplates` | `schedU` submits `$800` receipted Expense; `Approval_Status__c = Submitted`, `Submitted_Date__c` populated (**Passed**) |
| 2 | Missing required receipt (`>= $100`) | `M2-APR-02` | `testRejectResubmitStaleClearRecallAndNegativeEntryCases` | `$150` unreceipted Expense blocked by Entry Criteria; `$75` unreceipted `< $100` allowed (**Passed**) |
| 3 | Missing authorized approver | `M2-APR-04` | Flow `v2` + Entry Criteria `NOT(ISBLANK(Assigned_Approver__c))` + fallback test | Auto-resolver fills valid active fallback when Production lacks authorized Producer; Entry Criteria blocks blank `Assigned_Approver__c` (**Passed**) |
| 4 | Inactive approver blocked | `M2-APR-04` | `testRejectResubmitStaleClearRecallAndNegativeEntryCases` | Deactivating assigned approver `tempFinU` blocks submission via `Assigned_Approver__r.IsActive = TRUE` Entry Criteria (**Passed**) |
| 5 | Unauthorized approver / submitter blocked | `M2-APR-04`, `M2-SEC-01` | `testRejectResubmit...` & `testFlsSecurity...` | Crew `Producer__c` bypassed to authorized fallback; manual Crew target rejected by Flow 4; Crew Submit denied (**Passed**) |
| 6 | Authorized approval (`Finance` & `Admin`) | `M2-APR-01` | `testValidApproval...` & `testRejectResubmit...` | Both `finU` and `adminU` (`CineSlate_Approve_Expenses`) finalize approvals via `Approval.ProcessWorkitemRequest` (**Passed**) |
| 7 | Authorized rejection | `M2-APR-03` | `testRejectResubmitStaleClearRecallAndNegativeEntryCases` | `finU` rejects `$300` Expense; `Approval_Status__c = Rejected`, `Approved_Date__c = null` (**Passed**) |
| 8 | Unauthorized approval attempt | `M2-APR-04`, `M2-SEC-01` | `testValidApprovalLockingRollupPaidAndEmailTemplates` | `schedU` denied on `Approval.process(Approve)` and blocked on direct DML by `Prevent_Unauthorized_Approval_Change` (**Passed**) |
| 9 | Duplicate submission prevention | `M2-APR-01` | `testValidApprovalLockingRollupPaidAndEmailTemplates` | Re-submitting already `Submitted` (Pending) and already `Paid` Expenses rejected (**Passed**) |
| 10 | Record locking while pending approval | `M2-APR-01` | `testValidApproval...` & `testRejectResubmit...` | `schedU` edit while Pending fails with explicit **`StatusCode.ENTITY_IS_LOCKED`** (**Passed**) |
| 11 | Record unlocking (Approval / Rejection / Recall) | `M2-APR-01`, `M2-APR-03` | `testValidApproval...` & `testRejectResubmit...` | Final approval unlocks (`finU` moves `Approved -> Paid`); Rejection unlocks (`schedU` edits); Recall unlocks (`Status -> Draft`) (**Passed**) |
| 12 | Actual approver identity (`ProcessInstanceStep.ActorId`) | `M2-APR-01`, `M2-APR-03` | `testValidApproval...` & `m2d_async_live_step2` | Native history records `ActorId` (`finU` / `adminU` != `schedU`); async Flow populates `Approved_By__c` post-commit (`MatchesActorId=true`) (**Passed**) |
| 13 | Approval timestamp (`Approved_Date__c`) | `M2-APR-01` | `testValidApproval...` & `m2d_async_live_step2` | Final Approval Field Update sets `Approved_Date__c` immediately; Flow sync preserves/backfills (`HasApprovedDate=true`) (**Passed**) |
| 14 | Rejection comments (`Rejection_Reason__c`) | `M2-APR-03` | `testRejectResubmit...` & `m2d_async_live_step2` | `ProcessInstanceStep.Comments` recorded and synced asynchronously (`MatchesComment=true`, `'Async Sync Reject Comment'`) (**Passed**) |
| 15 | Rejected expense resubmission | `M2-APR-03` | `testRejectResubmitStaleClearRecallAndNegativeEntryCases` | Coordinator edits rejected Expense and resubmits into Cycle 2; Admin approves (**Passed**) |
| 16 | Stale approval data reset | `M2-APR-03` | `testRejectResubmitStaleClearRecallAndNegativeEntryCases` | Resubmission clears `Approved_By__c`, `Approved_Date__c`, `Rejection_Reason__c` (`null`) (**Passed**) |
| 17 | Approval History visibility | `M2-APR-01`, `M2-APR-03` | `testValidApproval...` & `testRejectResubmit...` | `ProcessInstance` and `ProcessInstanceStep` accessible to Scheduler, Finance, and Admin (and `RelatedProcessHistoryList` on Expense layout) (**Passed**) |
| 18 | Expense roll-up recalculation | `M2-BUD-01`..`05` | `testValidApproval...` & `CineSlate_M2C_FlowVerificationTest` | `Submitted` increments `Pending_Expense_Amount__c` (`$800`); `Approved`/`Paid` shifts to `Total_Actual_Spend__c` (`$800`) (**Passed**) |
| 19 | Production budget threshold transitions | `M2-BUD-01`..`05` | `testValidApproval...` & `CineSlate_M2C_FlowVerificationTest` | `$800 / $1,000` approval triggers `CineSlate_Production_Budget_Control` `v2` (`Normal -> Warning`, alert timestamp stamped) (**Passed**) |
| 20 | Field-level security preservation | `M2-SEC-01` | `testFlsSecurityCrewDenyAndCallSheetReminderSafety` | `Crew` has zero access to `Expense__c`; `Scheduler` blocked (`USER_MODE`) on `Approved_By__c`, `Approved_Date__c`, `Assigned_Approver__c`, `Approval_Status__c` (**Passed**) |
| 21 | Reminder recipient filtering | `M2-REM-01` | `testFlsSecurity...` & `CineSlate_M2C_FlowVerificationTest` | Excludes `Cancelled`, `No-Show`, `Active__c=false`, and missing `User__c`; deduplicates `Confirmed`/`Proposed` (**Passed — Query Parity**) |
| 22 | Reminder duplicate prevention | `M2-REM-02` | `testFlsSecurityCrewDenyAndCallSheetReminderSafety` | `Call_Sheet_Due_Tomorrow__c = true && Call_Sheet_Reminder_Sent__c = false` excludes already-sent Shoot Days (**Passed — Criteria Parity**) |
| 23 | Notification failure / missing-recipient handling | `M2-REM-01`..`02` | `testFlsSecurity...` & Flow 7 XML (`Draft`) | Missing `User__c` exits cleanly (`Call_Sheet_Reminder_Sent__c = false`). *Note:* Salesforce `@isTest` stubs `Messaging.CustomNotification.send()` as no-op (`m2d_probe` confirms non-test throws `HandledException` on invalid ID); live Scheduled batch remains **`Draft`/Deferred** until approval (**Criteria/Guard Verified; Batch Deferred**) |

---

## 3. Approval Template & Regression Summary
- **Templates (`Messaging.renderStoredEmailTemplate`):** `CineSlate_Expense_Submitted`, `CineSlate_Expense_Approved`, `CineSlate_Expense_Rejected` rendered with zero `{!...}` merge leftovers, zero PII exposure, and `Limits.getEmailInvocations() = 0`.
- **Missing History Safety (`testAsyncApprovalSyncExecutionAndMissingHistorySafety`):** Manual `Approval_Status__c = Approved` without a `ProcessInstance` completes gracefully with zero faults.
- **M2C & M1 Regression (`0AfgL00000jVPUtSAO`):** `5/5` passed covering `Crew_Email_Normalization`, `Production_Budget_Control` `v2`, `Shoot_Day_Prep`, `Expense_Submission_Prep` `v2`, M1 Validation Rules, FLS across 4 Personas, and `Passenger_Registration_Flow` (`Train__c=2, Passenger__c=1, Booking__c=0`).
