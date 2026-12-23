# CineSlate 360 – Milestone 2 vs Milestone 3 Ownership Matrix

> **Milestone 2 Owner:** `Tejesh Kurubara` (`milestone-2`) | **Milestone 3 Owner:** `Esai Raghava` (`milestone-3`) | **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`

---

## 1. Explicit Automation Ownership Matrix

| Business Rule / Capability | M1 Foundation | M2 Scope (`Tejesh Kurubara`) | M3 Scope (`Esai Raghava`) | Authoritative Ownership & Deconfliction Rule |
| :--- | :--- | :--- | :--- | :--- |
| **Field integrity & range checks** (`23` rules: dates, positive amounts, overnight `End > Start`, `Receipt_Required_On_Submit`, `Prevent_Unauthorized_Approval_Change`) | `23` Validation Rules | Preserved unchanged | Preserved unchanged | **M1 Validation Rules** — permanent across all milestones. |
| **Production spend, shoot counts & formulas** (`Total_Actual_Spend__c`, `Budget_Utilization_Pct__c`, `Estimated_Pay__c`, `BlankAsBlank`) | `6` Roll-Ups, `7` Formulas | Preserved unchanged | Preserved unchanged | **M1 Roll-Ups & Formulas.** |
| **Crew email normalization** (`LOWER(TRIM(Email__c))` -> `Email_Normalized__c`) | Unique CI field `Email_Normalized__c` deployed | **`CineSlate_Crew_Email_Normalization` (Before-Save Flow)** | Do **not** rebuild inside `CrewMemberTrigger` | **Permanent M2 Before-Save Flow** — runs in System Context prior to validation and unique index enforcement. |
| **Expense Approval Process & native Approval History sync** (`Draft -> Submitted -> Approved/Rejected -> Paid`) | Approval fields + `CineSlate_Approve_Expenses` + VR | **`CineSlate_Expense_Approval` + `CineSlate_Expense_Submission_Prep` + `CineSlate_Expense_Approval_Sync` (`ProcessInstanceStep.ActorId`) + `5` Email Templates** | Do **not** duplicate status transitions, approver routing, or approval notifications in Apex triggers | **Permanent M2 Approval Process & Sync Flows** (reads actual `ActorId` from native `ProcessInstanceStep`). |
| **Production budget monitoring & escalation alerts** (`Warning >= 80%`, `Critical >= 100%`) | `Total_Budget__c`, `Total_Actual_Spend__c`, `Budget_Utilization_Pct__c` | **`CineSlate_Production_Budget_Control` (After-Save Flow + `Budget_Alert_Status__c`)** | Do **not** duplicate warning/critical threshold alerts in Apex; do **not** add an unrequested hard budget cap | **Permanent M2 After-Save Flow** — evaluates utilization tiers and alerts without recursion or hard blocking unless officially required later. |
| **Crew double-booking / overlap clash prevention** (`Assignment__c` DateTime overlaps across midnight, excluding `Cancelled`/`No-Show`) | `Valid_Assignment_Time_Window` (`End_Time__c > Start_Time__c`) | **`CineSlate_Assignment_Clash_Prevention` (Before-Save Flow) kept Inactive / Test-Isolated only** | **Mandatory Official Deliverable: `AssignmentTrigger` + `AssignmentClashService`** (bulk + intra-batch + DB overlap check) | **Permanent M3 Apex Trigger Ownership (`Esai Raghava`).** Interim M2 Flow stays **inactive/isolated** in org so Apex and Flow never enforce or duplicate blocking logic simultaneously. |
| **Production date range vs Shoot Day consistency** (`Shoot_Day__c.Shoot_Date__c` inside parent bounds) | `Valid_Shoot_Date_Range` (`Shoot_Day__c` VR on child save) | Unchanged | **M3 `ProductionTrigger` + `ProductionScheduleService` + `ShootDayTrigger`** (bulk checks when parent `Production__c.Start_Date__c` / `End_Date__c` tightens) | **M3 Apex** handles parent-to-child date window validation cleanly (`Shoot_Day__c` VR handles direct child edits). |
| **Scheduled daily Call Sheet reminder (`TODAY() + 1`)** | `Shoot_Day__c` schedule fields | **Permanent M2 `CineSlate_Shoot_Day_Call_Sheet_Reminder` (Scheduled Flow @ `06:00 AM America/Los_Angeles`) + `CineSlate_Shoot_Day_Prep` Before-Save Reset** | Optional M3 Invocable Apex helper only if multi-unit formatting requires Apex | **Permanent M2 Scheduled Flow** (`Call_Sheet_Reminder_Sent__c` dedup + formula filter). |

---

## 2. Handover Contract & Responsibilities for Esai Raghava (Milestone 3)

### 1. Required Assignment Double-Booking Apex Architecture (`AssignmentTrigger`)
Per official SkillWallet Milestone 3 requirements, **Esai Raghava** owns permanent enforcement of crew double-booking prevention:
- **Trigger & Service:** `AssignmentTrigger` (`before insert, before update`) delegating to bulkified `AssignmentClashService`.
- **Verification of M2 Flow Isolation:** Confirm `CineSlate_Assignment_Clash_Prevention` remains **Inactive** (or delete/retire the M2 demo Flow cleanly if desired) so there is zero double-execution, duplicate error text, or extra SOQL count.
- **Overnight DateTime Overlap Formula:** Two intervals `[Start_Time__c, End_Time__c)` overlap iff `existing.Start_Time__c < candidate.End_Time__c && existing.End_Time__c > candidate.Start_Time__c`. Back-to-back shifts (`18:00 == 18:00`) are allowed cleanly.
- **Status Exclusions & Self-Exclusion:** Ignore records where `Status__c IN ('Cancelled', 'No-Show')` both in `Trigger.new` and DB queries; exclude `existing.Id != candidate.Id` on `update`; detect **intra-batch overlaps** among same-crew assignments in `Trigger.new`.

### 2. Production Date Shrink & Security Compatibility
- **Parent Date Validation:** Implement bulkified `ProductionScheduleService` preventing `Production__c.Start_Date__c` / `End_Date__c` updates from orphaning non-`Cancelled` child `Shoot_Day__c` records.
- **No Unrequested Hard Budget Cap:** Do not introduce hard expense blocking triggers unless explicitly confirmed in official SkillWallet requirements; preserve M2 `CineSlate_Production_Budget_Control` warning (`>= 80%`) and critical (`>= 100%`) notifications cleanly.
- **Milestone 1 & M2 Security Preservation:**
  - Respect `WITH USER_MODE`, `AccessLevel.USER_MODE`, and `Security.stripInaccessible` in all user-facing services.
  - Maintain `<required>false</required>` on all `9` M1 VR-enforced core fields and all `6` M2 supporting fields (`Budget_Alert_Status__c`, `Last_Budget_Alert_Date__c`, `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Reminder_Sent_At__c`, `Call_Sheet_Due_Tomorrow__c`, `Assigned_Approver__c`).
  - Maintain `>= 75%` unit test coverage (`200`-record bulk positive + negative tests using `.invalid` emails), preserving all Train Booking objects, flows, users, and records untouched.
