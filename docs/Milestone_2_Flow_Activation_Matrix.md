# CineSlate 360 – Milestone 2 Flow & Approval Activation Matrix (Final M1/M2 Closure)

> **Target Org Alias:** `CineSlateDev` | **Closure Branch:** `chore/m1-m2-final-closure` | **Final Post-Activation Snapshots:** `0AfgL00000jboAQSAY` (`221/221`), `0AfgL00000jbQZYSA2` (`10/10`), `0AfgL00000jc8DxSAI`, `0AfgL00000jbDKZSA2`

---

## 1. Deployed CineSlate Flows (`6 Active` / `1 Draft`)

| # | Flow API Name | Object | Type | Deployed Ver. | Live Org Status | Rationale / Gate |
| :-: | :--- | :--- | :--- | :-: | :---: | :--- |
| 1 | `CineSlate_Crew_Email_Normalization` | `Crew_Member__c` | `RecordBeforeSave` (`CreateAndUpdate`) | `v1` | **`Active`** | Independent; runtime & `100`-row bulk tests passed (`0AfgL00000jbQZYSA2`) |
| 2 | `CineSlate_Assignment_Clash_Prevention` | `Assignment__c` | `RecordBeforeSave` (`CreateAndUpdate`) | `v1` | **`Draft` (Inactive)** | Reserved for Esai Raghava's Milestone 3 Apex (`AssignmentTrigger`); isolated M2 reference only |
| 3 | `CineSlate_Shoot_Day_Prep` | `Shoot_Day__c` | `RecordBeforeSave` (`Update`) | `v1` | **`Active`** | Resets reminder status only on forward schedule/time/reopen changes (`0AfgL00000jbQZYSA2`) |
| 4 | `CineSlate_Expense_Submission_Prep` | `Expense__c` | `RecordBeforeSave` (`CreateAndUpdate`) | `v2` | **`Active`** | Clears `Approved_By__c` lookup + stale dates/reasons synchronously on submission/rejection and guards `Assigned_Approver__c` (`0AfgL00000jbQZYSA2`) |
| 5 | `CineSlate_Production_Budget_Control` | `Production__c` | `RecordAfterSave` (`CreateAndUpdate`) | `v2` | **`Active`** | Normal/Warning/Critical alerting via pre-update snapshot variables (`0AfgL00000jbQZYSA2`) |
| 6 | `CineSlate_Expense_Approval_Sync` | `Expense__c` | `RecordAfterSave` + `0m` `scheduledPaths` (`Update`) | `v1` | **`Active`** | Syncs `Approved_By__c = ProcessInstanceStep.ActorId`, `Approved_Date__c`, and `Rejection_Reason__c`; verified in isolated async test & `EMAIL-TMP` Submit/Approve/Reject cycle |
| 7 | `CineSlate_Shoot_Day_Call_Sheet_Reminder` | `Shoot_Day__c` | `Scheduled` (`Daily`, `06:00:00.000Z` LA Org TZ = `14:00:00Z` UTC PST / `19:30 IST`; `13:00:00Z` / `18:30 IST` PDT) | **`v5`** | **`Active`** | **Permanently activated (`0AfgL00000jc8DxSAI`)** after 2-pass idempotency verification (`0AfgL00000jc3RBSAY` -> `0AfgL00000jc5CrSAI`); single `CronTrigger`, `NextFireTime = 2026-12-24T14:00:00.000+0000`; bell-only (`0` SMTP emails) |

---

## 2. Approval Process & Restored Workflow Alert Rules

| Component API Name | Type | Live Org Status | Notes |
| :--- | :---: | :---: | :--- |
| `Expense__c.CineSlate_Expense_Approval` | `ApprovalProcess` | **`Active`** | Verified across rolled-back `0AfgL00000jbQZYSA2` & live `EXP-00010`/`EXP-00011` approval/rejection cycle |
| `Expense_Notify_On_Submitted` (`Expense_Submitted_Alert`) | `WorkflowRule` + `WorkflowAlert` | **`Inactive` (Restored)** | Tested in isolation against `[REDACTED-OWNER-INBOX]` (`0AfgL00000jboYbSAI`), then restored `Inactive` (`0AfgL00000jbDKZSA2`) |
| `Expense_Notify_On_Approved` (`Expense_Approved_Alert`) | `WorkflowRule` + `WorkflowAlert` | **`Inactive` (Restored)** | Tested on `EXP-00010` (`Approved`, `$250`), then restored `Inactive` (`0AfgL00000jbDKZSA2`) |
| `Expense_Notify_On_Rejected` (`Expense_Rejected_Alert`) | `WorkflowRule` + `WorkflowAlert` | **`Inactive` (Restored)** | Tested on `EXP-00011` (`Rejected`, `$300`, async `Rejection_Reason__c` populated), then restored `Inactive` (`0AfgL00000jbDKZSA2`) |

---

## 3. Non-CineSlate Preservation Check
- **`Passenger_Registration_Flow`**: `Active`, Version `1` — **100% Untouched**.

---

## 4. Closure & Milestone 3 Boundary Summary
1. **Tejesh (Milestones 1 & 2):** Metadata validated (`221/221`), suites passed (`10/10`), Scheduled Call Sheet Reminder permanently active (`v5`), outbound expense email rules safely restored `Inactive` after isolated `[REDACTED-OWNER-INBOX]` verification. Remaining manual actions: confirm Gmail receipt, capture `.png` screenshots, merge closure PR, and submit in SkillWallet.
2. **Esai Raghava (Milestone 3):** `CineSlate_Assignment_Clash_Prevention` stays **`Draft` (Inactive)** so `AssignmentTrigger` can own same-transaction bulk double-booking checks without conflict.
