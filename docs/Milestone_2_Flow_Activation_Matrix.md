# CineSlate 360 – Milestone 2 Flow & Approval Activation Matrix (Phase M2D)

> **Target Org Alias:** `CineSlateDev` | **Branch:** `milestone-2` | **Verified Snapshot After Deployments:** `0AfgL00000jVrEESA0`, `0AfgL00000jVrMISA0`, `0AfgL00000jVzjdSAC`, `0AfgL00000jW2ETSA0`

---

## 1. Deployed CineSlate Flows (`5 Active` / `2 Draft`)

| # | Flow API Name | Object | Type | Deployed Ver. | Live Org Status | Rationale / Gate |
| :-: | :--- | :--- | :--- | :-: | :---: | :--- |
| 1 | `CineSlate_Crew_Email_Normalization` | `Crew_Member__c` | `RecordBeforeSave` (`CreateAndUpdate`) | `v1` | **`Active`** | Independent; runtime & 100-row bulk tests passed (`0AfgL00000jVPUtSAO`) |
| 2 | `CineSlate_Assignment_Clash_Prevention` | `Assignment__c` | `RecordBeforeSave` (`CreateAndUpdate`) | `v1` | **`Draft` (Inactive)** | Reserved for Esai Raghava's Milestone 3 Apex (`AssignmentTrigger`); isolated M2 reference only |
| 3 | `CineSlate_Shoot_Day_Prep` | `Shoot_Day__c` | `RecordBeforeSave` (`Update`) | `v1` | **`Active`** | Resets reminder status only on forward schedule/time/reopen changes (`0AfgL00000jVPUtSAO`) |
| 4 | `CineSlate_Expense_Submission_Prep` | `Expense__c` | `RecordBeforeSave` (`CreateAndUpdate`) | `v2` | **`Active`** | Upgraded in M2D to clear `Approved_By__c` lookup + stale dates/reasons synchronously on submission/rejection and guard `Assigned_Approver__c` (`0AfgL00000jW1NGSA0`, `0AfgL00000jVPUtSAO`) |
| 5 | `CineSlate_Production_Budget_Control` | `Production__c` | `RecordAfterSave` (`CreateAndUpdate`) | `v2` | **`Active`** | Normal/Warning/Critical alerting via pre-update snapshot variables (`0AfgL00000jW1NGSA0`, `0AfgL00000jVPUtSAO`) |
| 6 | `CineSlate_Expense_Approval_Sync` | `Expense__c` | `RecordAfterSave` + `0m` `scheduledPaths` (`Update`) | `v1` | **`Active`** | Promoted in M2D after native Approval tests passed (`0AfgL00000jW2ETSA0`); verified post-commit `ActorId` & `Comments` sync (`m2d_async_live_step2`) |
| 7 | `CineSlate_Shoot_Day_Call_Sheet_Reminder` | `Shoot_Day__c` | `Scheduled` (`Daily`, `14:00:00Z` / `06:00 AM` PST) | `v1` | **`Draft` (Inactive)** | Safely gated until Phase M2E / explicit schedule & recipient approval |

---

## 2. Approval Process & Gated Workflow Alert Rules

| Component API Name | Type | Live Org Status | Notes |
| :--- | :---: | :---: | :--- |
| `Expense__c.CineSlate_Expense_Approval` | `ApprovalProcess` | **`Active`** | Promoted after validation (`0AfgL00000jVzjdSAC`); verified in `0AfgL00000jW1NGSA0` |
| `Expense_Notify_On_Submitted` (`Expense_Submitted_Alert`) | `WorkflowRule` + `WorkflowAlert` | **`Inactive` (Gated)** | Prevents real external emails while `CineSlateDev` global Deliverability stays `All email` |
| `Expense_Notify_On_Approved` (`Expense_Approved_Alert`) | `WorkflowRule` + `WorkflowAlert` | **`Inactive` (Gated)** | Integrates `CineSlate_Expense_Approved` template cleanly for M2E gate |
| `Expense_Notify_On_Rejected` (`Expense_Rejected_Alert`) | `WorkflowRule` + `WorkflowAlert` | **`Inactive` (Gated)** | Triggers on `Rejected && NOT(ISBLANK(Rejection_Reason__c))` once approved |

---

## 3. Non-CineSlate Preservation Check
- **`Passenger_Registration_Flow`**: `Active`, Version `1` — **100% Untouched**.

---

## 4. Phase M2E & Milestone 3 Handover Summary
1. **Phase M2E (Tejesh):** Final M2 polish, explicit sign-off on whether to enable gated outbound Email Alert rules and `CineSlate_Shoot_Day_Call_Sheet_Reminder`, final documentation/screenshot verification, and Git commit/push on `milestone-2`.
2. **Milestone 3 (Esai Raghava):** `CineSlate_Assignment_Clash_Prevention` stays **`Draft` (Inactive)** for conflict-free M3 `AssignmentTrigger` implementation.
