# CineSlate 360 – Milestone 2 Native Expense Approval Implementation Report (Phase M2D)

> **Team Member:** Tejesh Kurubara | **Target Org Alias:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Branch:** `milestone-2`  
> **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`

---

## 1. Executive Summary & Deployment Record
Phase M2D implemented, validated, deployed, and verified the native Salesforce Approval Process (**`Expense__c.CineSlate_Expense_Approval`**), its atomic Workflow Field Updates and safely gated Email Alerts (**`Expense__c.workflow-meta.xml`**), pre-submission clearing enhancements on **`CineSlate_Expense_Submission_Prep`** (`v2`), and post-commit native approval history synchronization on **`CineSlate_Expense_Approval_Sync`** (`v1`, `Active`).

| Deployment Step | Scope | Deploy ID | Result | Outcome / Order Gate |
| :--- | :--- | :--- | :---: | :--- |
| Initial M2D Dry-Run | `workflows`, `approvalProcesses`, Sync Flow | `0AfgL00000jVyKXSA0` | `18/21` | Caught `Null` operation unsupported on Lookup (`Approved_By__c`) in `WorkflowFieldUpdate` |
| Corrected M2D Dry-Run | `workflows`, `approvalProcesses` (`Draft`), `Expense_Approval_Sync` (`Draft`), `Expense_Submission_Prep` (`v2`) | `0AfgL00000jVyvdSAC` | `20/20` (`100%`) | Moved Lookup clear (`Approved_By__c = null`) into Before-Save Flow `CineSlate_Expense_Submission_Prep` (`16.61s`) |
| M2D Base Deploy | Same `20/20` package (`CineSlate_Expense_Approval` deployed inactive first) | `0AfgL00000jVrMISA0` | `20/20` (`100%`) | `Workflow`, `3` `WorkflowAlert`, `10` `WorkflowFieldUpdate`, `3` inactive `WorkflowRule`, `ApprovalProcess`, `2` Flows (`17.18s`) |
| Approval Process Activation | `Expense__c.CineSlate_Expense_Approval` (`<active>true</active>`) | `0AfgL00000jVzjdSAC` | `1/1` (`100%`) | Promoted native Approval Process to **`Active`** (`3.45s`) |
| Stage 1 Native Approval Tests | `CineSlate_M2D_ApprovalVerificationTest` (`3/3`, Approval Sync still `Draft`) | `0AfgL00000jUvS0SAK` | `3/3` (`100%`) | Verified native Submit/Lock/Approve/Unlock/Paid/Reject/Resubmit/Recall & Templates before activating Sync (`22.54s`) |
| Approval Sync Dry-Run & Deploy | `CineSlate_Expense_Approval_Sync` (`Active`, v1) | `0AfgL00000jW1tVSAS` / `0AfgL00000jW2ETSA0` | `1/1` (`100%`) | Activated Sync Flow only after Stage 1 end-to-end native Approval pass (`11.30s`) |
| Stage 2 Full M2D Suite | `CineSlate_M2D_ApprovalVerificationTest` (`4/4` rolled back) + isolated post-commit async check (`m2d_async_live_step1` / `step2`) | `0AfgL00000jW1NGSA0` | `4/4` (`100%`) + Live Async Pass | Verified post-commit `ProcessInstanceStep.ActorId` & `Rejection_Reason__c` sync; purged temp records (`25.56s`) |
| Post-M2D Regression Suite | `CineSlate_M2C_FlowVerificationTest` (`5/5` rolled back) | `0AfgL00000jVPUtSAO` | `5/5` (`100%`) | Confirmed M1 VRs, M2C Flows, FLS, and Train Booking intact (`17.96s`) |

---

## 2. Native Approval Process Configuration (`CineSlate_Expense_Approval`)
- **Source File:** `force-app/main/default/approvalProcesses/Expense__c.CineSlate_Expense_Approval.approvalProcess-meta.xml`
- **Object & Status:** `Expense__c` | **`Active`** | `allowRecall = true` | `showApprovalHistory = true` | `enableMobileDeviceAccess = true`
- **Entry Criteria Formula:**
  `(ISPICKVAL(Approval_Status__c, "Draft") || ISPICKVAL(Approval_Status__c, "Rejected")) && Amount__c > 0 && (Amount__c < 100 || Receipt_Attached__c = TRUE) && NOT(ISBLANK(Assigned_Approver__c)) && Assigned_Approver__r.IsActive = TRUE`
  - Blocks duplicate submissions (`Submitted`, `Approved`, `Paid`), missing/negative amounts, unreceipted expenses `>= $100`, missing approvers, and deactivated approvers.
- **Allowed Submitters (Least-Privilege):**
  - Record Creator (`<type>creator</type>`)
  - Public Groups `CineSlate_Finance_Team` and `CineSlate_Scheduler_Team` (excludes `CineSlate_Crew_Viewers` who also lack CRUD on `Expense__c`)
- **Record Editability & Locking:**
  - Pending approvals enforce `<recordEditability>AdminOnly</recordEditability>`, throwing `ENTITY_IS_LOCKED` if submitters or unauthorized users attempt edits while pending.
  - Both `<finalApprovalRecordLock>false</finalApprovalRecordLock>` and `<finalRejectionRecordLock>false</finalRejectionRecordLock>` **unlock** the record on completion so Finance Controllers can move `Approved -> Paid` and Coordinators/Finance can revise & resubmit `Rejected` records.
- **Step 1 Routing (`Finance_Or_Admin_Approval`):**
  - Routes strictly via `<type>relatedUserField</type>` (`Assigned_Approver__c`), with `<allowDelegate>false</allowDelegate>` (`whenMultipleApprovers = FirstResponse`). Arbitrary ad-hoc approver selection is disallowed.
  - `CineSlate_Expense_Submission_Prep` (`v2`, `RecordBeforeSave`) resolves active authorized approvers (`Producer__c` -> `CineSlate_Finance_Controller` -> `CineSlate_Production_Admin` -> `System Administrator`) and rejects unauthorized manual `Assigned_Approver__c` changes.

---

## 3. Lifecycle Actions & Lookup Field Architecture
- **Initial Submission Actions:** Sets `Approval_Status__c = "Submitted"`, `Submitted_Date__c = NOW()`, and clears `Approved_Date__c` and `Rejection_Reason__c`.
- **Recall Actions:** Resets `Approval_Status__c = "Draft"`, clears `Submitted_Date__c`, and unlocks the record.
- **Final Approval Actions:** Sets `Approval_Status__c = "Approved"`, stamps `Approved_Date__c = NOW()`, unlocks the record.
- **Final Rejection Actions:** Sets `Approval_Status__c = "Rejected"`, clears `Approved_Date__c`, unlocks the record.
- **Salesforce Lookup Null Constraint Handling:** Because Metadata API `WorkflowFieldUpdate` rejects `<operation>Null</operation>` on Lookup fields (`0AfgL00000jVyKXSA0`), clearing `Expense__c.Approved_By__c` (`Lookup(User)`) on submission, resubmission, and rejection transitions is handled synchronously inside `CineSlate_Expense_Submission_Prep` (`v2`), avoiding extra DML while preventing stale approver references.

---

## 4. Approval History Synchronization (`CineSlate_Expense_Approval_Sync`, `v1 Active`)
- **Source File:** `force-app/main/default/flows/CineSlate_Expense_Approval_Sync.flow-meta.xml`
- **Timing & Safety:** Triggers `RecordAfterSave` (`Update`, `doesRequireRecordChangedToMeetCriteria = true` on `Approval_Status__c = Approved OR Rejected`) and executes inside its **`0`-minute after-commit `scheduledPaths`** (`Post_Approval_Commit_Sync`) after `ProcessInstance` and `ProcessInstanceStep` have committed.
- **Behavior:**
  1. Queries latest completed `ProcessInstance` (`TargetObjectId = $Record.Id` and `Status IN ('Approved', 'Rejected')`, skipping Pending/Recalled instances).
  2. Queries latest `ProcessInstanceStep` (`StepStatus IN ('Approved', 'Rejected')`, `CreatedDate DESC LIMIT 1`).
  3. **Actor vs Assigned Distinction:** Leaves original `Assigned_Approver__c` intact for auditability and writes actual acting approver **`ProcessInstanceStep.ActorId`** into `Approved_By__c` (plus backfills `Approved_Date__c` via `fxSyncedApprovedDate` if ever blank), **never** assuming `$User.Id`.
  4. Writes `ProcessInstanceStep.Comments` into `Rejection_Reason__c` when rejected if blank.
  5. Gracefully exits without faulting (`No Native Process Instance`) if an expense status is updated manually outside an Approval Process.

---

## 5. Validation Rules, FLS & Remaining M2E Tasks
- All `4` Expense Validation Rules (`Positive_Expense_Amount`, `Prevent_Unauthorized_Approval_Change`, `Receipt_Required_On_Submit`, `Require_Approval_Status`) remain active and unmodified.
- Approval Process Initial/Final Field Updates execute in system context (preserving Scheduler `Read-Only` FLS on `Approval_Status__c` and `Assigned_Approver__c`) while `Prevent_Unauthorized_Approval_Change` verifies `$Permission.CineSlate_Approve_Expenses` (`true` on Finance Controller and Production Admin).
- **Remaining M2E Tasks:**
  1. Obtain explicit product-owner approval before activating outbound email delivery (`Expense_Notify_On_Submitted`, `Expense_Notify_On_Approved`, `Expense_Notify_On_Rejected`) or enabling the daily scheduled Flow `CineSlate_Shoot_Day_Call_Sheet_Reminder` against existing records.
  2. Keep `CineSlate_Assignment_Clash_Prevention` `Draft` for Esai Raghava's Milestone 3 Apex trigger handover.
  3. Final Milestone 2 review checklist, documentation sign-off, and approved Git commit/push on `milestone-2`.
