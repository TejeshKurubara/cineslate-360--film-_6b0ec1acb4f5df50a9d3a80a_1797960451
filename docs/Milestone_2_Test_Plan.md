# CineSlate 360 – Milestone 2 Verification & Test Plan

> **Target Org Alias:** `CineSlateDev` | **Branch:** `milestone-2` | **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git` | **Total Planned Test Cases:** **`23`** (`M2B–M2D`)

---

## 1. Testing Principles & Guardrails
- **Zero Real Emails:** All test `Crew_Member__c` and test `User` records use non-routable `.invalid` addresses (`triggerUserEmail = false`). Automated/manual M2 testing verifies notification records, email template rendering, suppression toggles, and `ProcessInstance` logs without sending external emails or exhausting Developer Edition quotas.
- **Timezone Fidelity:** Scheduled tests evaluate `America/Los_Angeles` org timezone (`Today = Date.today()` in org TZ) without modifying global org timezone settings.
- **User-Mode Security Testing:** Validate restricted personas (`Finance`, `Scheduler`, `Crew Read-Only`, `Production Admin`) using `AccessLevel.USER_MODE`, `WITH USER_MODE`, and temporary isolated `Standard Platform User` contexts cleaned up immediately after verification (`IsActive = false`, zero leftover PermSet/Group/Profile `FieldPermissions`).
- **Train Booking Zero-Impact Check:** Run post-M2 regression checks proving `Booking__c`, `Train__c`, `Passenger__c`, `Train_Booking_Management`, active `Passenger_Registration_Flow`, `Fare_Editor`, `Passenger__c.Valid_Age`, and counts (`Train__c=2, Passenger__c=1, Booking:0`) remain untouched.

---

## 2. Comprehensive Milestone 2 Test Matrix (`23` Planned Cases)

| Test ID | Area | Scenario Type | Preconditions & Test Data | Expected Outcome |
| :--- | :--- | :--- | :--- | :--- |
| **M2-BUD-01** | Production Budget Control | **Boundary (`< 80%`)** | `Production__c` `Total_Budget__c = $100,000`, `Budget_Alert_Status__c = Normal`; approve `Expense__c` totaling `$79,999.00` (`79.99` on `Budget_Utilization_Pct__c`). | `Budget_Alert_Status__c` stays `Normal`; `Last_Budget_Alert_Date__c` remains null; `0` alerts fired. |
| **M2-BUD-02** | Production Budget Control | **Boundary (`= 80%`) & Warning** | Approve `$1.00` Expense pushing `Total_Actual_Spend__c` to `$80,000.00` (`80.00`). | `Budget_Alert_Status__c` moves to `Warning`; `Last_Budget_Alert_Date__c` set; **1** `CineSlate_Alert_Notification` sent to `Producer__c`/`OwnerId`. |
| **M2-BUD-03** | Production Budget Control | **Anti-Duplicate Warning** | Approve another `$5,000.00` Expense (`85.00`, still in `[80, 100)`). | Flow sees `Budget_Alert_Status__c` already `Warning` -> **0 duplicate alerts** and zero recursion. |
| **M2-BUD-04** | Production Budget Control | **Boundary (`>= 100%`) Critical** | Approve Expense pushing spend to `$100,000.00` (`100.00`) or `$105,000.00` (`105.00`). | `Budget_Alert_Status__c` moves to `Critical`; **1** Critical escalation notification sent. *(Verify utilization warning/alert without unrequested hard cap.)* |
| **M2-BUD-05** | Production Budget Control | **Budget Increase Reset & Bulk** | Increase `Total_Budget__c` to `$200,000` (`52.50`); also bulk-approve `25` Expenses across `3` Productions in one DML call. | `Budget_Alert_Status__c` resets to `Normal` silently; bulk batch succeeds cleanly with zero governor/recursion errors. |
| **M2-CLH-01** | Interim Clash Demo *(Isolated)* | **Negative (Same-Day Overlap)** | In isolated Flow verification test only (`CineSlate_Assignment_Clash_Prevention` inactive in normal org operation), insert overlapping `14:00–18:00` over `10:00–16:00`. | Interim Flow `Custom Error` blocks overlap; afterwards confirm Flow stays **Inactive/Isolated** for M3 Apex handover. |
| **M2-CLH-02** | Interim Clash Demo *(Isolated)* | **Negative (Overnight Boundary)** | Existing `Dec 20 18:00 -> Dec 21 04:00`; test overlap `Dec 21 03:30 -> Dec 21 11:00` in isolated Flow test. | Overlap `Dec 20 18:00 < Dec 21 11:00 && Dec 21 04:00 > Dec 21 03:30` detected & blocked. |
| **M2-CLH-03** | Interim Clash Demo *(Isolated)* | **Positive (Exact Boundary Back-to-Back)** | Existing `Dec 20 08:00 -> Dec 20 18:00`; insert `Dec 20 18:00 -> Dec 21 02:00`. | Strict inequality (`18:00 > 18:00 = false`) allows consecutive back-to-back shift. |
| **M2-CLH-04** | Interim Clash Demo *(Isolated)* | **Positive (`Cancelled`/`No-Show` Excl.)** | Existing shift `10:00–16:00` is `Cancelled`/`No-Show`, OR new shift is `Cancelled`. | Clash check ignores `Cancelled`/`No-Show` -> allowed cleanly. |
| **M2-CLH-05** | Interim Clash Demo *(Isolated)* | **Positive (Update Without Self-Match)** | Update existing shift (`10:00–16:00` -> `10:00–17:00`). | `Id != $Record.Id` prevents self-match -> allowed cleanly. |
| **M2-CLH-06** | Interim Clash Demo *(Isolated)* | **Bulk Limits & M3 Handover Check** | Test `50` non-overlapping assignments; verify M2 Flow stays **Inactive** post-test awaiting Esai's M3 `AssignmentTrigger`. | `50` non-overlapping assignments succeed; org confirms `CineSlate_Assignment_Clash_Prevention` inactive for M3 zero-conflict handover. |
| **M2-EML-01** | Crew Email Normalization | **Positive (Normalize + Trim)** | Insert Crew with `Email__c = '  Elena.Test@Example.Invalid  '` and update mixed case on another. | Before-Save Flow writes `Email_Normalized__c = 'elena.test@example.invalid'`, preserving hidden PII FLS on restricted personas. |
| **M2-EML-02** | Crew Email Normalization | **Negative (Case-Insensitive Duplicate)** | Insert second Crew with `'ELENA.TEST@example.invalid'`. | Before-Save populates identical `Email_Normalized__c` -> Salesforce unique constraint rejects duplicate cleanly. |
| **M2-EML-03** | Crew Email Normalization | **Bulk (`100+` Records)** | Insert `100` unique mixed-case Crew Members + `1` case-variant duplicate in rolled-back bulk batch. | Valid rows normalize accurately; duplicate row rejected within Flow bulk transaction. |
| **M2-REM-01** | Call Sheet Reminder (Scheduled) | **Positive (Daytime & Overnight Tomorrow)** | `Shoot_Day__c` (`Scheduled`, `Shoot_Date__c = TODAY()+1`, `Start_Time__c = 18:00`, `Call_Sheet_Reminder_Sent__c = false`) with active `Confirmed`, `Cancelled`, and `Inactive` crew. | `Call_Sheet_Due_Tomorrow__c = true`; notifies ONLY active non-cancelled crew in suppressed test mode; sets `Call_Sheet_Reminder_Sent__c = true` and `Call_Sheet_Reminder_Sent_At__c`. |
| **M2-REM-02** | Call Sheet Reminder (Scheduled) | **Negative (Duplicate Prevention & Skips)** | Re-run Flow on notified Shoot Day (`Call_Sheet_Reminder_Sent__c = true`) plus `Draft` / `Postponed` / `TODAY()+3`. | `0` duplicate notifications; ineligible Shoot Days skipped cleanly. |
| **M2-REM-03** | Call Sheet Reminder (Rescheduled) | **Positive (Rescheduled Date Re-Arm)** | Update `Shoot_Date__c` on notified `Scheduled` Shoot Day to a later future date (`>= TODAY()`). | `CineSlate_Shoot_Day_Prep` resets `Call_Sheet_Reminder_Sent__c = false` and clears timestamp so rescheduled call sheet fires later. |
| **M2-APR-01** | Expense Approval Process | **Positive (Submit -> Approve -> Paid & Actor Sync)** | Scheduler submits `$500` Expense (`Receipt_Attached__c = true`); Finance Controller (`CineSlate_Approve_Expenses`) clicks **Approve**, then marks `Paid`. | Initial submission sets `Submitted` & `Submitted_Date__c`; `Approved` unlocks record; `Approved_By__c` populated from native **`ProcessInstanceStep.ActorId`** (not assumed `$User.Id`); Finance updates `Approved -> Paid`. |
| **M2-APR-02** | Expense Approval Process | **Negative (Unreceipted >= $100)** | Attempt Submit for Approval on `$150` `Draft` Expense (`Receipt_Attached__c = false`). | Entry Criteria & `Receipt_Required_On_Submit` block submission cleanly. |
| **M2-APR-03** | Expense Approval Process | **Positive (Reject with Native Reason & Resubmit)** | Finance Rejects `$300` Expense with Approval Step comments; Coordinator edits & clicks Submit again; Finance Approves. | Rejection sets `Rejected`, syncs `Rejection_Reason__c` from `ProcessInstanceStep.Comments`, unlocks record; resubmission succeeds cleanly. |
| **M2-APR-04** | Expense Approval & Security | **Negative (Approver Tampering & Unauthorized Approval)** | Scheduler tries setting `Assigned_Approver__c` in `AccessLevel.USER_MODE` OR tries approving/rejecting; Finance tries assigning an unprivileged User to `Assigned_Approver__c`. | Scheduler `Assigned_Approver__c` edit blocked by Read-Only FLS (`E=false`); unprivileged target approver blocked by authorization validation; unprivileged save blocked by `Prevent_Unauthorized_Approval_Change`. |
| **M2-SEC-01** | Security & M1/M2 FLS Regression | **Regression Across 4 Personas (`USER_MODE`)** | Verify FLS on all `6` new M2 fields (`Budget_Alert_*`, `Call_Sheet_*`, `Assigned_Approver__c`) and `108` M1 fields across all 4 PermSets + `Standard Platform User`. | Unauthorized personas cannot view budget alert fields or tamper with reminder/approver fields; `Standard Platform User` retains `0` CineSlate `FieldPermissions`. |
| **M2-TRN-01** | Train Booking Protection | **Regression Protection** | Inspect `Booking__c`, `Train__c`, `Passenger__c`, `Train_Booking_Management`, active `Passenger_Registration_Flow`, `Fare_Editor`, `Valid_Age`, record counts. | `100%` unchanged (`Train:2, Passenger:1, Booking:0`, `Passenger_Registration_Flow` active). |

---

## 3. Phase M2C, M2D & M2E Cumulative Execution Snapshot (`0AfgL00000jVcK2SAK` `10/10`)

All `23` planned test cases (`M2-BUD-01`..`05`, `M2-CLH-01`..`06`, `M2-EML-01`..`03`, `M2-REM-01`..`03`, `M2-APR-01`..`04`, `M2-SEC-01`, `M2-TRN-01`) remain accounted for without replacement, backed by the preserved `verification/tests/` classes (`0AfgL00000jVcK2SAK` `10/10`):
- **Runtime Passed (`15` Planned Test Cases):**
  - Budget Control (`5`): `M2-BUD-01`..`05` (`0AfgL00000jVcK2SAK`)
  - Email Normalization (`3`): `M2-EML-01`..`03` (`0AfgL00000jVcK2SAK`)
  - Reminder Reschedule Reset (`1`): `M2-REM-03` (`0AfgL00000jVcK2SAK`)
  - Expense Approval Lifecycle & Async History Sync (`4`): `M2-APR-01`..`04` (`0AfgL00000jVcK2SAK` + isolated live post-commit async sync `m2d_async_live_step1` / `step2`, plus `renderStoredEmailTemplate` across all `5` templates; `WorkflowRule` outbound SMTP stays inactive until explicit approval)
  - Security FLS & Train Booking Regression (`2`): `M2-SEC-01`, `M2-TRN-01` (`0AfgL00000jVcK2SAK`)
- **Criteria Parity Passed + Scheduled Batch Execution Deferred (`2` Planned Test Cases):** `M2-REM-01`, `M2-REM-02` (`Call_Sheet_Due_Tomorrow__c`, Assignment/Crew dedup, duplicate guard, and missing-recipient guard verified; live Scheduled batch stays `Draft` pending owner approval).
- **Isolated / Handed Off to Milestone 3 (`6` Planned Test Cases):** `M2-CLH-01`..`06` (`CineSlate_Assignment_Clash_Prevention` metadata validated/deployed as `Draft`; permanent double-booking Apex trigger & bulk tests owned by Esai Raghava in Milestone 3).
- *See [Milestone_2_Final_Test_Report.md](Milestone_2_Final_Test_Report.md), [Milestone_2_Approval_Test_Report.md](Milestone_2_Approval_Test_Report.md), and [Milestone_2_Flow_Test_Report.md](Milestone_2_Flow_Test_Report.md).*
