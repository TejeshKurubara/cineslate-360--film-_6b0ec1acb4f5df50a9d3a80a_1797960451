# CineSlate 360 – Milestone 2 Automation Architecture

> [!NOTE]
> **Final M2E/M2F Reconciliation:** This M2B architecture blueprint was implemented through Phases M2C–M2E; `CineSlate_Expense_Approval` (`Active`), `CineSlate_Expense_Approval_Sync` (`Active` v1), `CineSlate_Expense_Submission_Prep` (`Active` v2), and `CineSlate_Production_Budget_Control` (`Active` v2) are deployed live, while `CineSlate_Assignment_Clash_Prevention` (`Draft`), `CineSlate_Shoot_Day_Call_Sheet_Reminder` (`Draft`), and `Expense_Notify_On_*` Workflow Rules (`Inactive`) remain safely gated. See [Milestone_2_Final_Implementation_Report.md](./Milestone_2_Final_Implementation_Report.md) and [Milestone_2_Flow_Activation_Matrix.md](./Milestone_2_Flow_Activation_Matrix.md) for final deployed specs.

> **Phase:** `M2B Ready Blueprint` *(Revised per M2A Review)* | **Target Org:** `CineSlateDev` (`API 68.0`) | **Branch:** `milestone-2` | **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git` | **Owner:** `Tejesh Kurubara`

---

## 1. Corrected Milestone 2 Automation Inventory
To preserve strict separation between Milestone 2 Flows/Approvals and Milestone 3 Apex triggers while maintaining Milestone 1 security, Milestone 2 comprises **`7` single-purpose Flows** (`CineSlate_Assignment_Clash_Prevention` kept **inactive/isolated** strictly for M2 demonstration, never running in production alongside M3 Apex), **`1` Approval Process**, **`5` Classic Email Templates** in `CineSlate_Email_Templates`, **`1` Custom Notification Type**, **`6` supporting fields** (`required=false`), and **Page Layout / Permission Set updates**.

| # | Developer API Name | Type & Object | Timing / State | Primary Purpose |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `CineSlate_Crew_Email_Normalization` | Record-Triggered Flow (`Crew_Member__c`) | **Before-Save** (`Active` in M2C) | Normalizes `Email_Normalized__c = LOWER(TRIM(Email__c))` before validation & unique index enforcement. |
| 2 | `CineSlate_Assignment_Clash_Prevention` | Record-Triggered Flow (`Assignment__c`) | **Before-Save** (**Inactive / Test-Isolated** in M2C) | Interim declarative single-record clash demonstration (`Start < NewEnd && End > NewStart`, `Id != $Record.Id`); kept inactive / isolated from M3 permanent Apex trigger (`Esai Raghava`). |
| 3 | `CineSlate_Shoot_Day_Prep` | Record-Triggered Flow (`Shoot_Day__c`) | **Before-Save** (`Active` in M2C) | Resets `Call_Sheet_Reminder_Sent__c = false` & clears `Call_Sheet_Reminder_Sent_At__c` when `Shoot_Date__c` shifts to a future `Scheduled` date (`>= TODAY()`). |
| 4 | `CineSlate_Expense_Submission_Prep` | Record-Triggered Flow (`Expense__c`) | **Before-Save** (`Active` in M2C) | Populates/validates authorized `Assigned_Approver__c` (never arbitrary/unprivileged selection) and clears stale `Approved_Date__c` on resubmission. |
| 5 | `CineSlate_Production_Budget_Control` | Record-Triggered Flow (`Production__c`) | **After-Save** (`Active` in M2C) | Evaluates `Budget_Utilization_Pct__c` (`Warning >= 80`, `Critical >= 100`), updates `Budget_Alert_Status__c` only on tier change (`0` recursion), and notifies `Producer__c`/`OwnerId` on upward escalation. No unrequested hard budget cap. |
| 6 | `CineSlate_Expense_Approval_Sync` | Record-Triggered Flow (`Expense__c`) | **After-Save** (`Active` in M2C) | Queries native **`ProcessInstanceStep`** (`StepStatus = 'Approved'` or `'Rejected'`) to populate **`Approved_By__c = ActorId`** (never assuming `$User.Id`) and copy `Comments` to `Rejection_Reason__c` if blank. |
| 7 | `CineSlate_Shoot_Day_Call_Sheet_Reminder` | **Scheduled Flow** (`Shoot_Day__c`) | **Daily `06:00 AM` (`America/Los_Angeles`)** | Queries `Call_Sheet_Due_Tomorrow__c = true`, collects active assigned crew (`Status__c` not `Cancelled`/`No-Show`/`Completed`), fires in-app + safe-mode call sheet reminders, and stamps `Call_Sheet_Reminder_Sent__c = true`. |
| 8 | `CineSlate_Expense_Approval` | **Approval Process** (`Expense__c`) | User Submission (`Active` in M2C) | 1-step Finance/Admin approval using validated `Assigned_Approver__c` (`relatedUserField` — zero `<type>adhoc</type>`, zero hardcoded IDs), lock/unlock on approval & rejection, and Email Alerts. |

---

## 2. Record-Triggered Flow Specifications

### A. Production Budget Control (`CineSlate_Production_Budget_Control`)
- **Trigger Object & Timing:** `Production__c`, **After-Save (`RecordAfterSave`)**.
  - Roll-up summaries (`Total_Actual_Spend__c`) commit parent `Production__c` saves cleanly when `Expense__c` (`Approved` / `Paid`) or `Total_Budget__c` updates.
- **Entry Condition:** `Total_Budget__c > 0 && (ISNEW() || ISCHANGED(Total_Actual_Spend__c) || ISCHANGED(Total_Budget__c))`
- **Verified Percent Semantics (`CineSlateDev`):** `Budget_Utilization_Pct__c` evaluates `20,000 / 500,000` as **`4.00`** (`0`–`100+` scale).
  - **Normal:** `< 80` (`< 80.00%`)
  - **Warning:** `>= 80 && < 100` (`80.00% – 99.99%`)
  - **Critical:** `>= 100` (`>= 100.00%`)
- **Anti-Recursion & Anti-Duplicate Guarantee:** Compare computed tier against `$Record.Budget_Alert_Status__c` (explicitly treating **`ISBLANK($Record.Budget_Alert_Status__c)` as `Normal`**, because pre-existing M1 records such as `CS360-T01` retain `null` until their first evaluation while newly inserted records default to `Normal`).
  - **Only if effective prior tier != computed tier:**
    1. Update `Production__c.Budget_Alert_Status__c = computedTier` and `Last_Budget_Alert_Date__c = NOW()` (only setting `Last_Budget_Alert_Date__c` when alerting). Because the Entry Condition inspects *only* `Total_Actual_Spend__c` and `Total_Budget__c`, updating `Budget_Alert_Status__c` triggers **0 recursion**. Upward transitions (`Normal/Blank -> Warning`, `Normal/Blank/Warning -> Critical`) send `CineSlate_Alert_Notification` + optional gated email alert; downward resets (`Critical -> Normal` after budget increase) update state silently. No hard budget cap blocker is introduced here.

### B. Interim Assignment Crew Clash Prevention (`CineSlate_Assignment_Clash_Prevention` — Inactive / Isolated)
- **Architectural Boundary:** Official SkillWallet deliverables explicitly require an **Apex trigger** preventing crew double-booking in **Milestone 3 (`Esai Raghava`)**.
- **Milestone 2 Handling:** To support M2 reference demonstration without conflicting with Milestone 3 Apex, `CineSlate_Assignment_Clash_Prevention` (`Assignment__c` Before-Save with `Custom Error`, `Start_Time__c < {!$Record.End_Time__c}`, `End_Time__c > {!$Record.Start_Time__c}`, `Status__c NOT IN ('Cancelled','No-Show')`, `Id != {!$Record.Id}`) is designed strictly as an **inactive / test-isolated reference Flow** (`Status = Draft` / deactivated outside isolated Flow interview verification). It is **not** left active concurrently in production once Milestone 3 `AssignmentTrigger` (`AssignmentClashService`) deploys.

### C. Crew Email Normalization (`CineSlate_Crew_Email_Normalization`)
- **Trigger Object & Timing:** `Crew_Member__c`, **Before-Save (`RecordBeforeSave`)** (`Active`).
- **Behavior:** Whenever `Email__c` is non-blank and new/changed/`Email_Normalized__c` mismatched, assigns `Email_Normalized__c = LOWER(TRIM(Email__c))` in System Context before `Require_Crew_Email` and Salesforce unique-index checks run, keeping all PII FLS restrictions intact.

---

## 3. Scheduled Flow Architecture & Timezone Governance (`CineSlate_Shoot_Day_Call_Sheet_Reminder`)
- **Timezone Specification (No Global Org Modification):**
  - `CineSlateDev` global organization timezone is **`America/Los_Angeles`** (`PDT`/`PST`). Scheduled Flows run in this existing org timezone (`06:00 AM America/Los_Angeles` daily) — no global org timezone change is performed or needed.
  - Because `Shoot_Day__c.Shoot_Date__c` is a calendar `Date` and `Start_Time__c` is UTC `DateTime` formatted in `America/Los_Angeles`, `Call_Sheet_Due_Tomorrow__c` (`ISPICKVAL(Status__c, "Scheduled") && NOT(Call_Sheet_Reminder_Sent__c) && Shoot_Date__c = TODAY() + 1`) targets every `Scheduled` shoot occurring tomorrow in the org's local production calendar—catching both early `06:00 AM` calls and `18:00 PM` overnight shoots equally without 24h boundary drift.
- **Anti-Duplicate & Test-Safe Delivery:**
  - Queries child `Assignment__c` (`Status__c` not `Cancelled`, `No-Show`, `Completed`) where `Crew_Member__r.Active__c = TRUE` and `Email__c` is populated.
  - Dispatches In-App `CineSlate_Alert_Notification` (`Crew_Member__r.User__c` + `Production__r.Producer__c`/`OwnerId`); Email Call Sheet delivery enforces strict test suppression (`.invalid` test records / suppression guard, chunked `<= 5` recipients/call for Developer Edition compliance, **zero real emails sent**).
  - Sets `Call_Sheet_Reminder_Sent__c = TRUE` and `Call_Sheet_Reminder_Sent_At__c = {!$Flow.CurrentDateTime}`; `CineSlate_Shoot_Day_Prep` resets the flag only if `Shoot_Date__c` is updated forward (`>= TODAY()`).

---

## 4. Expense Approval Process & Native Approval History (`CineSlate_Expense_Approval`)
- **Process Name:** `CineSlate_Expense_Approval` (`Expense__c`).
- **Entry Criteria:** `(ISPICKVAL(Approval_Status__c, "Draft") || ISPICKVAL(Approval_Status__c, "Rejected")) && Amount__c > 0 && (Amount__c < 100 || Receipt_Attached__c = TRUE)`.
- **Approver Authorization & Routing Guardrails (Strict Security):**
  - `Expense__c` is `ControlledByParent` under `Production__c` (no `OwnerId` or Queues).
  - **`<type>adhoc</type>` arbitrary approver selection is disallowed.** Step 1 routes exclusively via `<type>relatedUserField</type>` on `Expense__c.Assigned_Approver__c`.
  - **Authorized Assignment Rule:** `Assigned_Approver__c` is **Read-Only (`editable=false`)** on `CineSlate_Scheduler_Coordinator` (and `Expense__c` remains inaccessible to `CineSlate_Crew_Read_Only`). At creation/submission, `CineSlate_Expense_Submission_Prep` (System Context) sets `Assigned_Approver__c`:
    1. Checks `Production__r.Producer__c` first **only if** a `PermissionSetAssignment` (`CineSlate_Finance_Controller` / `CineSlate_Production_Admin`) or `System Administrator` profile proves the Producer is authorized to approve expenses;
    2. Otherwise assigns an active authorized `CineSlate_Finance_Controller` (or active `System Administrator`) via `PermissionSetAssignment` lookup — **zero hardcoded User IDs** and **zero unauthorized approver routing**.
    3. If a Finance/Admin user manually changes `Assigned_Approver__c` (`isEditable=true`), a Before-Save check (`CineSlate_Expense_Submission_Prep`) verifies the chosen `User` is `IsActive = true` and holds `CineSlate_Finance_Controller`, `CineSlate_Production_Admin`, or `System Administrator` profile — blocking unauthorized target users via `Custom Error`!
- **Authoritative Approver From Native Approval History:**
  - Rather than assuming `$User.Id` represents the approving actor (which breaks in asynchronous/batch/delegated approval contexts), **`CineSlate_Expense_Approval_Sync`** queries native **`ProcessInstance`** (`TargetObjectId = $Record.Id`) -> latest **`ProcessInstanceStep`** (`StepStatus IN ('Approved', 'Rejected')`, `ORDER BY CreatedDate DESC LIMIT 1`) and populates **`Expense__c.Approved_By__c = {!ProcessInstanceStep.ActorId}`** (for `Approved`) and `Rejection_Reason__c = {!ProcessInstanceStep.Comments}` (for `Rejected`, if `Rejection_Reason__c` is blank).
- **Locking & Validation Rule Compatibility:**
  - Pending record editability = `Administrators OR Currently Assigned Approver`.
  - **Final Approval Actions:** `Approval_Status__c = "Approved"`, `Approved_Date__c = NOW()`, **`Unlock the record`** (allowing Finance to mark `Approved -> Paid`), send `CineSlate_Expense_Approved` template.
  - **Final Rejection Actions:** `Approval_Status__c = "Rejected"`, clear `Approved_Date__c`, **`Unlock the record`** (allowing Coordinator edits & resubmission), send `CineSlate_Expense_Rejected` template.
  - Both transitions pass `Prevent_Unauthorized_Approval_Change` because only users holding `$Permission.CineSlate_Approve_Expenses` or `System Administrator` can be assigned or finalize approval steps.

---

## 5. Supporting Fields & Notification Metadata (`M2B Scope`)

| Metadata / Object | API Name | Spec / FLS Protection | Justification |
| :--- | :--- | :--- | :--- |
| `Production__c` | `Budget_Alert_Status__c` | Picklist (`Normal` [default], `Warning`, `Critical`), `required=false`, `trackHistory=true`; FLS: Admin `R/RO`, Finance `R/RO`, Scheduler/Crew `Hidden` | Prevents duplicate budget alerts and Flow recursion; Read-Only FLS prevents manual spoofing. |
| `Production__c` | `Last_Budget_Alert_Date__c` | `DateTime`, `required=false`; FLS: Admin `R/RO`, Finance `R/RO`, Scheduler/Crew `Hidden` | Audit timestamp of latest alert. |
| `Shoot_Day__c` | `Call_Sheet_Reminder_Sent__c` | `Checkbox` (default `false`), `trackHistory=true`; FLS: Admin/Finance/Scheduler `R/RO`, Crew `Hidden` | Prevents duplicate scheduled reminders; Read-Only FLS prevents manual clearing/spoofing. |
| `Shoot_Day__c` | `Call_Sheet_Reminder_Sent_At__c` | `DateTime`, `required=false`; FLS: Admin/Finance/Scheduler `R/RO`, Crew `Hidden` | Audit timestamp of reminder run. |
| `Shoot_Day__c` | `Call_Sheet_Due_Tomorrow__c` | Formula (`Checkbox`): `ISPICKVAL(Status__c,"Scheduled") && NOT(Call_Sheet_Reminder_Sent__c) && Shoot_Date__c = TODAY() + 1`; FLS: Admin/Finance/Scheduler `R/RO`, Crew `Hidden` | Selective Scheduled Flow Start filter covering daytime & `18:00` overnight next-day shoots. |
| `Expense__c` | `Assigned_Approver__c` | `Lookup(User)`, `required=false`, `trackHistory=true`; FLS: Admin/Finance `R/E`, Scheduler `R/RO`, Crew `No Access` | Enables authorized `relatedUserField` Approval routing without hardcoded IDs; Read-Only for Coordinators. |
| `CustomNotificationType` | `CineSlate_Alert_Notification` | `Desktop = true`, `Mobile = true` | In-app notifications avoiding Developer Edition email exhaustion. |
| `EmailFolder` + `5` Templates | `CineSlate_Email_Templates/*` | Classic `text` templates (`Public` `ReadOnly` folder) | Merge-field templates (`Submitted`, `Approved`, `Rejected`, `Budget_Alert`, `Call_Sheet_Reminder`) with zero hardcoded emails/IDs. |
