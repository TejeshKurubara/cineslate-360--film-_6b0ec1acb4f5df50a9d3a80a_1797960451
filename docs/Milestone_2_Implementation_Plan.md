# CineSlate 360 – Milestone 2 Implementation Plan

> [!NOTE]
> **Final M2E/M2F Reconciliation:** All planned Milestone 2 phases (M2A Architecture, M2B Supporting Schema/Templates, M2C Flows, M2D Native Approval & Async Sync, M2E/M2F Integration Verification & Handover) are complete. Current live status and handover checklists are maintained in [Milestone_2_Final_Implementation_Report.md](./Milestone_2_Final_Implementation_Report.md), [Milestone_2_Final_Test_Report.md](./Milestone_2_Final_Test_Report.md), and [Milestone_2_Final_Checklist.md](./Milestone_2_Final_Checklist.md).

> **Phase Roadmap:** `M2A (Complete)` -> `M2B (Foundation Setup — Active)` -> `M2C (Flows & Approval Process)` -> `M2D (Testing & Handover)` | **Branch:** `milestone-2` | **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`

---

## 1. Implementation Roadmap

### Phase M2B – Automation Foundation (Current Phase)
1. **Create `6` Justified Custom Fields (`<required>false</required>` across all M2 fields):**
   - `Production__c`: `Budget_Alert_Status__c` (`Picklist`: `Normal` [default], `Warning`, `Critical`), `Last_Budget_Alert_Date__c` (`DateTime`).
   - `Shoot_Day__c`: `Call_Sheet_Reminder_Sent__c` (`Checkbox`, default `false`), `Call_Sheet_Reminder_Sent_At__c` (`DateTime`), `Call_Sheet_Due_Tomorrow__c` (`Formula Checkbox`).
   - `Expense__c`: `Assigned_Approver__c` (`Lookup(User)`).
2. **Permission Sets (`4` CineSlate Sets Only — Least Privilege):**
   - Internal automation status fields (`Budget_Alert_Status__c`, `Last_Budget_Alert_Date__c`, `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Reminder_Sent_At__c`, `Call_Sheet_Due_Tomorrow__c`) remain **Read-Only (`editable=false`)** on all PermSets and hidden on unauthorized personas.
   - `Expense__c.Assigned_Approver__c` is `R/E` only for `CineSlate_Production_Admin` and `CineSlate_Finance_Controller`, `R/RO` for `CineSlate_Scheduler_Coordinator`, and omitted (`No Access`) on `CineSlate_Crew_Read_Only`.
3. **Notifications & Email Templates (`Zero Hardcoded IDs/Emails, Zero Delivery`):**
   - `CineSlate_Alert_Notification` (`CustomNotificationType`, Desktop & Mobile).
   - `CineSlate_Email_Templates` folder (`Public` `ReadOnly`) + `5` Classic Text Email Templates (`CineSlate_Expense_Submitted`, `CineSlate_Expense_Approved`, `CineSlate_Expense_Rejected`, `CineSlate_Budget_Alert`, `CineSlate_Call_Sheet_Reminder`).
4. **Page Layouts (`3` Layouts Updated, Train Booking Untouched):**
   - Expose new M2B fields in existing `Calculations & Summaries` / `Information` sections on `Production`, `Shoot Day`, and `Expense` layouts; include `Approval History` (`RelatedProcessHistoryList`) on `Expense Layout` if supported pre-Approval-Process (else document for M2C).
5. **Validate, Deploy & Verify M2B (`CineSlateDev`) — Hold Git Commit/Push Until Review.**

### Phase M2C – Flows & Expense Approval Process Implementation (Next Phase)
1. **Before-Save Flows (`RecordBeforeSave`):**
   - `CineSlate_Crew_Email_Normalization` (`Crew_Member__c`: `Active`).
   - `CineSlate_Shoot_Day_Prep` (`Shoot_Day__c`: `Active` date-change reminder reset).
   - `CineSlate_Expense_Submission_Prep` (`Expense__c`: `Active` authorized approver defaulting & authorization validation).
   - `CineSlate_Assignment_Clash_Prevention` (`Assignment__c`: kept **Inactive / Isolated** strictly for M2 Flow demo & documentation; permanent double-booking trigger belongs to Esai Raghava's Milestone 3).
2. **After-Save Flows (`RecordAfterSave`):**
   - `CineSlate_Production_Budget_Control` (`Production__c`: `Active`, Warning `>= 80%` / Critical `>= 100%` alerts without recursion or unrequested hard cap).
   - `CineSlate_Expense_Approval_Sync` (`Expense__c`: `Active`, queries native **`ProcessInstanceStep`** for `ActorId` -> `Approved_By__c` and `Comments` -> `Rejection_Reason__c`).
3. **Scheduled Flow (`ScheduledFlow`):**
   - `CineSlate_Shoot_Day_Call_Sheet_Reminder` (`Shoot_Day__c`, daily `06:00 AM America/Los_Angeles`, without modifying global org timezone).
4. **Approval Process:**
   - `Expense__c.CineSlate_Expense_Approval` (`relatedUserField`: `Assigned_Approver__c` ONLY, zero `adhoc` selection, Lock/Unlock rules, Email Alerts).

### Phase M2D – Verification, Regression Audit & PR Readiness
1. Execute all **`23`** test cases in [Milestone_2_Test_Plan.md](./Milestone_2_Test_Plan.md) with `.invalid` emails, suppressed external email delivery, user-mode FLS verification, and temporary test user cleanup (`IsActive = false`).
2. Update `CineSlate360_Data_Dictionary.md`, generate M2 Test & Screenshot guides, verify Train Booking unchanged, review Git diff, and commit/push `milestone-2` upon review.

---

## 2. Estimated Implementation Effort (`M2B + M2C + M2D`)

| Workstream Phase | Scope | Estimated Effort |
| :--- | :--- | :---: |
| **Phase M2B** *(Current)* | `6` supporting fields, FLS across `4` PermSets, `CustomNotificationType`, `EmailFolder` + `5` Templates, `3` Layout updates, `--dry-run`, deploy & FLS/M1/Train verification | `2.0 – 3.0 hrs` |
| **Phase M2C** | Author & validate `7` Flows (with `CineSlate_Assignment_Clash_Prevention` inactive/isolated & native `ProcessInstanceStep` approval sync) + `CineSlate_Expense_Approval`, deploy | `4.5 – 6.0 hrs` |
| **Phase M2D** | Execute all `23` test cases (including bulk, overnight, user-mode FLS & Train Booking regressions), M2 reports & PR handover | `3.0 – 4.0 hrs` |
| **Remaining M2 Total (`M2B–M2D`)** | End-to-end Milestone 2 implementation & verification | **`9.5 – 13.0 hrs`** |

---

## 3. Risks & Mitigations

| Risk / Constraint Audited | Severity | Mitigation Enforced Across M2B–M2D |
| :--- | :---: | :--- |
| **Unauthorized manual editing of automation flags or `Assigned_Approver__c`** | **High** | Set `editable=false` FLS on internal automation fields across PermSets and keep `Assigned_Approver__c` Read-Only on Coordinators; validate target approver authorization in M2C without `adhoc` override. |
| **M2/M3 Assignment Clash double enforcement** | **High** | Keep M2 `CineSlate_Assignment_Clash_Prevention` inactive/isolated during normal operation; hand permanent Apex double-booking trigger solely to Esai Raghava (M3). |
| **Incorrect `$User.Id` assumption in Approval Sync** | **Medium** | Retrieve actual approver ID from native **`ProcessInstanceStep.ActorId`** rather than `$User.Id`. |
| **Developer Edition email quota (`0` OWEA; `DAILY_EMAIL_LIMIT=10`)** | **High** | Use `CineSlate_Alert_Notification` in-app alerts + `.invalid` test recipients + suppression controls (`0` real external emails sent). |
| **`Approval History` layout dependency before Approval Process exists** | **Medium** | Validate `RelatedProcessHistoryList` on `Expense Layout` via `--dry-run` in M2B; add immediately in M2B if supported or right after Approval Process creation in M2C if Salesforce requires active process presence. |
| **`Budget_Utilization_Pct__c` stored on `0–100+` scale (`4.00` = `4%`)** | **Medium** | Confirmed live scale in M1 (`CS360-T01 = 4.00`); evaluate `>= 80` (`Warning`) and `>= 100` (`Critical`). |
