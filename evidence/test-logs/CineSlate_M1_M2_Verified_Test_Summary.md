# CineSlate 360 – Verified Execution & Test Summary Ledger (`Milestones 1 & 2`)

> **Target Org Alias:** `CineSlateDev` (`Developer Edition`, `API 68.0`, `America/Los_Angeles`)  
> **Primary Merged Baseline:** `601621f5637c90c0572fe8acffb517a1cbab43ba` (`origin/main` & `origin/milestone-3`)  
> **Sprint Verification Date:** `2026-12-23`

---

## 1. Metadata & Test Verification Run Ledger

| Check / Deployment ID | Scope Verified | Exact Result | Org Side Effects |
| :--- | :--- | :--- | :--- |
| `0AfgL00000jboAQSAY` | Final post-activation deployable metadata `--dry-run` (`force-app/main/default`) | **`221/221` (100%) `Unchanged` Validated** (`1m 33.90s`) | `0` (Check-only) |
| `0AfgL00000jbQZYSA2` | Post-change preserved Apex suites (`CineSlate_M2C_FlowVerificationTest`, `CineSlate_M2D_ApprovalVerificationTest`, `CineSlate_M2_E2E_IntegrationTest`) via `--dry-run` (`RunSpecifiedTests`) | **`10/10` Methods Passing (`0` Failed, `45,982ms` test time / `48.71s` total)** (`M2C 5/5`, `M2D 4/4`, `E2E 1/1`) | `0` Apex persisted (`APEX_CLASSES=0`, `APEX_TRIGGERS=0`) |
| `0AfgL00000jc3RBSAY` & `0AfgL00000jc5CrSAI` | 2-Pass Isolated Scheduled Reminder Idempotency (`SCHED-TMP` + isolated synthetic user, `0` unrelated users notified) | **Pass 1 (`13:51:10.471Z`, `TimesTriggered=1`):** stamped `Sent=true` & `Sent_At=2026-12-23T13:51:12.000+0000`, skipped `Already Sent` & `3` demo Shoot Days. **Pass 2 (`13:54:13.671Z`, `TimesTriggered=1`):** preserved exact `13:51:12.000+0000` timestamp (`0` duplicate updates/alerts) | Purged (`REMAINING_SCHED_* = 0`, `TEMP_ACTIVE_USERS = 0`) |
| `0AfgL00000jc8DxSAI` | Permanent activation of `CineSlate_Shoot_Day_Call_Sheet_Reminder` (`Daily`, `06:00:00.000Z` LA Org TZ = `14:00:00Z` UTC / `19:30 IST` PST) | **`VersionNumber = 5`, `IsActive = true`**, single `CronTrigger` (`CineSlate_Shoot_Day_Call_Sheet_Reminder-5`, `totalSize = 1`), `PreviousFireTime = 2026-12-23T14:00:33.653+0000` (`0` demo rows affected), **`NextFireTime = 2026-12-24T14:00:00.000+0000`**, `State = WAITING` | Permanent active schedule (`0` SMTP emails; bell-only) |
| `0AfgL00000jboYbSAI` -> `0AfgL00000jbDKZSA2` | Owner-authorized isolated Expense email alert test (`[REDACTED-OWNER-INBOX]` ONLY, scoped strictly to `[EMAIL-TMP-AUTH]` description token) + restore | **Salesforce Side Verified:** `3/3` WorkflowRules `Active=True` during test; `EXP-00010` (`$250`) `Approved` (`Approved_By__c` synced); `EXP-00011` (`$300`) `Rejected` (`Rejection_Reason__c = "EMAIL-TMP Missing vendor GST receipt detail"`); `TODAY_EMAIL_MESSAGE_COUNT = 0` (MTA dispatch; external Gmail receipt requires owner confirmation). Restored `3/3` `Active=False` (`0AfgL00000jbDKZSA2`) | Purged (`REMAINING_EMAIL_* = 0`, `REMAINING_TMP_* = 0`, `STD_PLATFORM_USED = 0`) |
| `m2d_async_live_step1` / `step2` | Isolated post-commit test of `CineSlate_Expense_Approval_Sync` (`0m` `scheduledPaths`) | **Passed:** `Approved_By__c == ProcessInstanceStep.ActorId` & `Rejection_Reason__c == Comments` | Purged (`RemainingTmpProds = 0`) |
| `0AfgL00000jZjraSAC` + REST Check | Deployed & verified all `7` `All` ListViews (`All Productions`..`All Expenses`) | **`7/7` `Created`**, REST `/results` & `/describe` returned `2, 3, 3, 5, 2, 2, 5` (`Scope = everything`) | Zero record mutations; `22` demo rows preserved |
| `0AfgL00000jUyBJSA0` | `CineSlate_M1_SecurityVerificationTest` (`AccessLevel.USER_MODE`, `WITH USER_MODE`, `Security.stripInaccessible`, `UserRecordAccess`) | **`4/4` Passed** (`6/6` security scenarios, `23/23` VRs) | `0` Apex persisted, `0` `Standard Platform User` `FieldPermissions` |

### Individual Method Timings (`0AfgL00000jbQZYSA2` — `10/10` Passed)
- `CineSlate_M2C_FlowVerificationTest.testCrewEmailNormalizationDuplicateAndBulk` (`1661ms`)
- `CineSlate_M2C_FlowVerificationTest.testExpenseSubmissionPrepSecurityAndBulk` (`2405ms`)
- `CineSlate_M2C_FlowVerificationTest.testProductionBudgetControlThresholdsDuplicateResetAndBulk` (`3382ms`)
- `CineSlate_M2C_FlowVerificationTest.testReminderQueryCriteriaInactiveFlowsAndTrainRegression` (`1159ms`)
- `CineSlate_M2C_FlowVerificationTest.testShootDayPrepRescheduleOvernightAndValidation` (`2034ms`)
- `CineSlate_M2D_ApprovalVerificationTest.testAsyncApprovalSyncExecutionAndMissingHistorySafety` (`2192ms`)
- `CineSlate_M2D_ApprovalVerificationTest.testFlsSecurityCrewDenyAndCallSheetReminderSafety` (`1870ms`)
- `CineSlate_M2D_ApprovalVerificationTest.testRejectResubmitStaleClearRecallAndNegativeEntryCases` (`8207ms`)
- `CineSlate_M2D_ApprovalVerificationTest.testValidApprovalLockingRollupPaidAndEmailTemplates` (`2686ms`)
- `CineSlate_M2_E2E_IntegrationTest.testEndToEndScenariosPlanningCrewApprovalBudgetReminderSecurityRegression` (`10053ms`)

## 2. Preserved `CineSlateDev` Final Post-Sprint State
- **CineSlate Demo Counts (`22` Total):** `Production__c=2`, `Shoot_Day__c=3`, `Crew_Member__c=3`, `Assignment__c=5`, `Location__c=2`, `Location_Booking__c=2`, `Expense__c=5`.
- **Active vs. Draft Flows (`7` Total):** `6` Active (`Crew_Email_Normalization` v1, `Shoot_Day_Prep` v1, `Expense_Submission_Prep` v2, `Production_Budget_Control` v2, `Expense_Approval_Sync` v1, **`Shoot_Day_Call_Sheet_Reminder` v5**), `1` Draft (`Assignment_Clash_Prevention` v1 for M3 Apex).
- **Approval & Email Safety:** `CineSlate_Expense_Approval` (`Active`), `WorkflowRule` `Expense_Notify_On_{Submitted,Approved,Rejected}` = `Active=False`, `EMAIL_TPL=5` (`Active=true`), `APP_CS=1`, `GROUP=3` (`0` temp members), `TEMP_ACTIVE_USERS=0`, `STD_PLAT_LEFTOVER_FP=0`.
- **Train Booking Protection:** `Train__c=2`, `Passenger__c=1` (`Valid_Age` intact), `Booking__c=0`, `APP_TRN=1`, `Passenger_Registration_Flow` (`Active=true`, v1).
