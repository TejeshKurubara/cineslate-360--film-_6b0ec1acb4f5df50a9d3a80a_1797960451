# CineSlate 360 – Milestone 2 Foundation Deployment Report (Phase M2B)

> [!NOTE]
> **Final M2E/M2F Reconciliation:** The M2B foundation components (`0AfgL00000jVVFKSA4`, 6 custom fields, 1 custom notification type, 5 email templates, 4 updated permission sets, 3 updated layouts) remain intact and are now paired with the M2C Flows and M2D Approval Process/Sync/Workflow Rules (`114` total custom fields). See [Milestone_2_Metadata_Inventory.md](./Milestone_2_Metadata_Inventory.md) and [Milestone_2_Final_Implementation_Report.md](./Milestone_2_Final_Implementation_Report.md).

> **Target Org Alias:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Branch:** `milestone-2` (clean tracking `origin/milestone-2` at `2cb63c7`) | **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git` | **Date:** `2026-12-22`

---

## 1. Executive Deployment Summary
- **Dry-Run Validation (`0AfgL00000jUyRSSA0`):** **Succeeded (`20/20` Components, `100%`, `15.22s`)** — including `Approval History` (`RelatedProcessHistoryList`) on `Expense__c-Expense Layout`.
- **Actual Scoped Deployment (`0AfgL00000jVVFKSA4`):** **Succeeded (`20/20` Components, `100%`, `11.07s`)** against `CineSlateDev` targeting only approved M2B supporting metadata (`0` unrelated components deployed).
- **Live Field, Formula, FLS & Scale Verification (`0AfgL00000jUzgtSAC` + SOQL):**
  - `CineSlate_M2B_FoundationVerifyTest` (`--dry-run`, `2/2` Passing, `0` Failures, `0` persisted Apex classes).
  - Total CineSlate custom fields verified live: **`114`** (`108` M1 + `6` M2B: `Production__c=19`, `Location__c=17`, `Crew_Member__c=15`, `Shoot_Day__c=17`, `Assignment__c=12`, `Expense__c=19`, `Location_Booking__c=15`).
  - `Standard Platform User` profile `FieldPermissions` count on all `7` CineSlate objects verified **`0`**.
- **Scope Boundaries Enforced:** `0` Flows deployed/activated, `0` Approval Processes deployed/activated, `0` Apex triggers deployed, `0` external emails sent, `0` production/synthetic records modified, and Git commit/push intentionally held pending Phase M2B review.

---

## 2. Deployment & Validation Ledger (`CineSlateDev`)

| Step | Deploy ID | Scope / Test Suite | Result | Duration |
| :--- | :--- | :--- | :--- | :---: |
| **Dry-Run Validation** | `0AfgL00000jUyRSSA0` | `20` M2B metadata components (`6` CustomFields, `1` CustomNotificationType, `1` EmailFolder, `5` EmailTemplates, `3` Layouts, `4` PermissionSets) | **Succeeded (`20/20`)** | `15.22s` |
| **Actual Deployment** | `0AfgL00000jVVFKSA4` | Scoped deployment of same `20` approved M2B components (`25` source files including `.email` + `.email-meta.xml` pairs) | **Succeeded (`20/20`)** | `11.07s` |
| **User-Mode Runtime Test** | `0AfgL00000jUzgtSAC` | `CineSlate_M2B_FoundationVerifyTest` (`--dry-run`, `RunSpecifiedTests`): `testM2BFieldDefaultsSemanticsAndFormula` & `testM2BFieldLevelSecurityInUserMode` | **Succeeded (`2/2` Passing)** | `6.63s` |

---

## 3. Supporting Fields Verification & Live Semantics (`6` Fields)

| Object | Field API Name | Data Type | `required` / Default | Runtime Findings Verified in Org |
| :--- | :--- | :--- | :--- | :--- |
| `Production__c` | `Budget_Alert_Status__c` | Picklist (Restricted: `Normal`, `Warning`, `Critical`) | `false` / `Normal` | Verified `Normal` default on newly created Productions (`testM2BFieldDefaultsSemanticsAndFormula`). **M2C Caveat Observed:** Pre-existing `CS360-T01` and `CS360-T02` hold `null` until edited, so M2C Budget Control Flow must treat `ISBLANK(Budget_Alert_Status__c)` as `Normal`. |
| `Production__c` | `Last_Budget_Alert_Date__c` | `DateTime` | `false` / `null` | Confirmed `nillable=true`, Read-Only FLS across all `4` PermSets. |
| `Shoot_Day__c` | `Call_Sheet_Reminder_Sent__c` | `Checkbox` | default `false` (`trackHistory=true`) | Confirmed `false` default across new & existing `Shoot_Day__c` records; Read-Only FLS on Admin/Finance/Scheduler, hidden on Crew. |
| `Shoot_Day__c` | `Call_Sheet_Reminder_Sent_At__c` | `DateTime` | `false` / `null` | Confirmed `nillable=true`, Read-Only FLS on Admin/Finance/Scheduler, hidden on Crew. |
| `Shoot_Day__c` | `Call_Sheet_Due_Tomorrow__c` | Formula (`Checkbox`) | Calculated | Verified formula returns `true` for `Scheduled` `Shoot_Date__c = TODAY()+1` while `Sent=false`, and flips `false` once `Call_Sheet_Reminder_Sent__c = true`. Returns `false` on all `3` existing `CS360-TEST` Shoot Days. |
| `Expense__c` | `Assigned_Approver__c` | `Lookup(User)` | `false` (`trackHistory=true`) | Editable by `Production_Admin` & `Finance_Controller`; strictly Read-Only (`E=false`) for `Scheduler_Coordinator` and denied (`No Access`) on `Crew_Read_Only`. |

- **Confirmed Budget Percentage Threshold Semantics:** Both `CS360-T01` (`$20,000 / $500,000` -> `Budget_Utilization_Pct__c = 4.00`) and rolled-back test case (`$8,000 / $10,000` -> `Budget_Utilization_Pct__c = 80.00`) confirm `Budget_Utilization_Pct__c` evaluates on a `0`–`100+` scale (so `>= 80` = Warning, `>= 100` = Critical).
- **Master-Detail Update Finding Verified:** During `testM2BFieldDefaultsSemanticsAndFormula`, updating a previously inserted in-memory `Shoot_Day__c` object still carrying Master-Detail `Production__c` failed without `reparentableMasterDetail`, whereas updating an Id-scoped `Shoot_Day__c` instance succeeded. M2C Flows (`$Record` updates) and M3 Apex must keep `Production__c` un-rewritten during updates.

---

## 4. Security, Permission Sets & Profile Verification (`4` CineSlate Permission Sets Only)

| Metadata Field | `CineSlate_Production_Admin` | `CineSlate_Finance_Controller` | `CineSlate_Scheduler_Coordinator` | `CineSlate_Crew_Read_Only` | `Standard Platform User` Profile |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `Production__c.Budget_Alert_Status__c` | `R=true, E=false` | `R=true, E=false` | `R=false, E=false` | `R=false, E=false` | `0` grants |
| `Production__c.Last_Budget_Alert_Date__c` | `R=true, E=false` | `R=true, E=false` | `R=false, E=false` | `R=false, E=false` | `0` grants |
| `Shoot_Day__c.Call_Sheet_Reminder_Sent__c` | `R=true, E=false` | `R=true, E=false` | `R=true, E=false` | `R=false, E=false` | `0` grants |
| `Shoot_Day__c.Call_Sheet_Reminder_Sent_At__c` | `R=true, E=false` | `R=true, E=false` | `R=true, E=false` | `R=false, E=false` | `0` grants |
| `Shoot_Day__c.Call_Sheet_Due_Tomorrow__c` | `R=true, E=false` | `R=true, E=false` | `R=true, E=false` | `R=false, E=false` | `0` grants |
| `Expense__c.Assigned_Approver__c` | `R=true, E=true` | `R=true, E=true` | `R=true, E=false` | *No `Expense__c` Access* | `0` grants |

- Verified via **`AccessLevel.USER_MODE`**, **`WITH USER_MODE`**, **`Security.stripInaccessible`**, and **`Schema` Describe**: Finance cannot edit `Budget_Alert_Status__c`; Scheduler cannot view `Budget_Alert_*` or edit `Call_Sheet_Reminder_Sent*` / `Assigned_Approver__c`; Crew Read-Only cannot access any M2B field.

---

## 5. Notification, Email Templates & Layout Verification
- **`CineSlate_Alert_Notification` (`CustomNotificationType`):** Active in org (`Desktop=true`, `Mobile=true`).
- **`CineSlate_Email_Templates` Folder:** Active (`Type=Email`, `AccessType=Public`, `IsReadonly=true`), ensuring templates remain readable by Flows/Approvals and protected from edits by non-Admin profiles.
- **`5` Classic Text Templates (`IsActive=true`, `TemplateType=text`, valid merge fields, zero hardcoded emails/IDs):**
  `CineSlate_Expense_Submitted`, `CineSlate_Expense_Approved`, `CineSlate_Expense_Rejected`, `CineSlate_Budget_Alert`, `CineSlate_Call_Sheet_Reminder`.
- **Page Layouts (`3` updated cleanly):**
  - `Production__c-Production Layout`: Added `Budget_Alert_Status__c` & `Last_Budget_Alert_Date__c` (`Readonly`) to `Calculations & Summaries`.
  - `Shoot_Day__c-Shoot Day Layout`: Added `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Due_Tomorrow__c`, and `Call_Sheet_Reminder_Sent_At__c` (`Readonly`) to `Calculations & Summaries`.
  - `Expense__c-Expense Layout`: Added `Assigned_Approver__c` (`Edit` on layout; restricted by FLS for Coordinators) and **`RelatedProcessHistoryList` (`Approval History` related list)**.

---

## 6. Known Limitations & Phase M2C Dependencies
1. **No Live Flows / Approvals Active Yet:** M2B intentionally leaves `CINESLATE_FLOWS = 0`, `APPROVAL_PROCS = 0`, and `CUSTOM_TRIGGERS = 0`.
2. **Pre-Existing Records Have Null `Budget_Alert_Status__c`:** Existing `CS360-T01`/`CS360-T02` hold `null` until updated; M2C `CineSlate_Production_Budget_Control` must evaluate `ISBLANK($Record.Budget_Alert_Status__c)` as `Normal`.
3. **Developer Edition Email Limits (`OWEA_COUNT=0`, `DAILY_EMAIL_LIMIT=10`):** M2C testing will keep real external email delivery suppressed and prioritize `CineSlate_Alert_Notification` + `.invalid` test recipients.
4. **Approver Authorization Rule Enforcement Pending M2C:** Scheduler tamper is already blocked via Read-Only FLS; M2C `CineSlate_Expense_Submission_Prep` will additionally verify any Admin/Finance-selected `Assigned_Approver__c` actively holds `CineSlate_Finance_Controller` / `CineSlate_Production_Admin` / `System Administrator`.
5. **Lightning `Submit for Approval` Action Availability:** `RelatedProcessHistoryList` is deployed on `Expense__c-Expense Layout`; once `CineSlate_Expense_Approval` deploys in M2C, verify Lightning **Submit for Approval** quick action visibility in Experience/Object Manager.
