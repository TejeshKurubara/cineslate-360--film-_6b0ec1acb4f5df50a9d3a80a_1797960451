# CineSlate 360 – Milestone 4 Technical Handover (Nitin Singh)

> **Milestone 4 Owner:** Nitin Singh (`ZOROsingh077`) | **M3 Completed By:** Esai Raghava (`esairaghava-star`) | **M1–M2 Completed By:** Tejesh Kurubara (`TejeshKurubara`)  
> **Target Org:** `CineSlateDev` (`Developer Edition`, `API 68.0`, `America/Los_Angeles`)  
> **Official Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`  
> **Recommended GitHub Baseline for `milestone-4`:** Merge/sync `milestone-4` with `main` **after Milestone 3 PR (`milestone-3 -> main`) merges cleanly** (currently M3 verified metadata is live on `CineSlateDev` at `0AfgL00000je6T1SAI` / `0AfgL00000jecKpSAI` `236/236 Unchanged`).

---

## 1. Deployed M1–M3 Architecture Entering Milestone 4
1. **Data Model (`7` Custom Objects, `114` Fields, `23` VRs, `7` `All` ListViews):**
   - Use **`Location_Booking__c`**, never `Booking__c` (`Booking__c`, `Train__c`, `Passenger__c` belong to untouched Train Booking).
   - Reference full field API names in [CineSlate360_Data_Dictionary.md](./CineSlate360_Data_Dictionary.md). Key calendar/dashboard fields:
     - `Production__c`: `Name` (Text), `Start_Date__c`, **`End_Date__c`**, `Status__c`, `Total_Budget__c`, `Total_Actual_Spend__c`, `Pending_Expense_Amount__c`, `Remaining_Budget__c`, `Budget_Utilization_Pct__c` (percent scale `0–100+`, e.g., `80.00` = `80%`), `Budget_Alert_Status__c` (`Normal`, `Warning`, `Critical`), `Total_Shoot_Days__c`, `Completed_Shoot_Days__c`.
     - `Shoot_Day__c`: `Name` (Text Shoot Day Title), `Production__c` (M-D), `Primary_Location__c`, `Day_Number__c`, `Shoot_Date__c` (`Date`), `Start_Time__c` (`DateTime`), `End_Time__c` (`DateTime`), `Status__c` (`Draft`, `Scheduled`, `In Progress`, `Wrapped`, `Postponed`, `Cancelled`), `Unit_Type__c`, `Assigned_Crew_Count__c`, `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Due_Tomorrow__c`.
     - `Assignment__c`: `Name` (`ASN-{00000}`), `Shoot_Day__c` (M-D, `reparentableMasterDetail=false`), `Crew_Member__c` (M-D, `reparentableMasterDetail=false`), `Role_On_Day__c`, `Start_Time__c` (`DateTime`), `End_Time__c` (`DateTime`), `Status__c` (`Proposed`, `Confirmed`, `Checked In`, `Completed`, `No-Show`, `Cancelled`), `Department__c` (Formula), `Shoot_Date__c` (Formula), `Estimated_Pay__c` (Formula `BlankAsBlank`).
2. **Synchronous M3 Triggers & Service Layer (`98%` Org Coverage; `98.62%` M3 Apex Coverage):**
   - `ProductionTrigger` -> `ProductionTriggerHandler` -> `ProductionService`: checks `End_Date__c >= Start_Date__c` and prevents narrowing `Production__c` dates inside existing child `Shoot_Day__c` dates.
   - `ShootDayTrigger` -> `ShootDayTriggerHandler` -> `CallSheetService`: enforces `Shoot_Date__c` within `[Production__c.Start_Date__c, Production__c.End_Date__c]` (boundaries inclusive) and `End_Time__c > Start_Time__c` (overnight allowed).
   - `AssignmentTrigger` -> `AssignmentTriggerHandler` -> `AssignmentService` (`without sharing` + `WITH SYSTEM_MODE` + `FOR UPDATE`): prevents overlapping active crew assignments (`existingStart < proposedEnd && existingEnd > proposedStart`) across DB and same-batch saves while allowing back-to-back shifts and excluding `Cancelled` / `No-Show`.
3. **M2 Declarative Automation Baseline:**
   - `6 Active Flows` (`CineSlate_Crew_Email_Normalization`, `CineSlate_Shoot_Day_Prep`, `CineSlate_Expense_Submission_Prep` v2, `CineSlate_Production_Budget_Control` v2, `CineSlate_Expense_Approval_Sync`, `CineSlate_Shoot_Day_Call_Sheet_Reminder` v5 Daily `06:00 AM` LA Org TZ).
   - `1 Draft Flow` (`CineSlate_Assignment_Clash_Prevention` — keep `Draft` permanently; M3 `AssignmentTrigger` owns clash validation).
   - `CineSlate_Expense_Approval` (`Active`). **Known Deferred Limitation:** The `3` `Expense_Notify_On_*` outbound Workflow Email Rules stay **`Inactive`** (`Active=False`) while `CineSlateDev` Email Deliverability remains `All email`, pending external owner confirmation/production cutover.

---

## 2. LWC Calendar & Dashboard Integration Guidance for Nitin Singh (M4)

> **Scope Boundary:** No M4 components (`LWC`, user-facing `@AuraEnabled` calendar controllers, reports, or dashboards) were started in M3. All items below belong strictly to Milestone 4.

1. **User-Facing `@AuraEnabled` Calendar Controllers MUST Enforce FLS & Sharing:**
   - Always declare M4 LWC controllers `public with sharing` and enforce `WITH USER_MODE` / `AccessLevel.USER_MODE` / `Security.stripInaccessible`.
   - **Never expose restricted financial or Crew PII fields unconditionally!** Remember:
     - `CineSlate_Scheduler_Coordinator`: cannot read `Production__c` budget fields (`Total_Budget__c`, `Budget_Alert_Status__c`, `Remaining_Budget__c`), `Crew_Member__c.Day_Rate__c`, or `Assignment__c.Estimated_Pay__c`.
     - `CineSlate_Crew_Read_Only`: has zero access to `Expense__c`, hidden financial formulas, or Crew PII (`Email__c`, `Phone__c`).
   - Do **not** return conflicting assignment production names inside LWC pre-check helpers; let `AssignmentTrigger` remain the authoritative server-side double-booking blocker (and surface its `AuraHandledException` message cleanly on calendar drag/drop/create!).
2. **Scheduling, Overnight Shifts & Non-Reparentable Master-Detail:**
   - Render calendar blocks using `Start_Time__c` / `End_Time__c` (`DateTime` in user TZ / org TZ `America/Los_Angeles`) so overnight shoots/assignments spanning midnight render accurately across two calendar dates.
   - Because `Assignment__c.Shoot_Day__c` and `Crew_Member__c`, and `Shoot_Day__c.Production__c`, are non-reparentable Master-Detail fields (`reparentableMasterDetail=false`), LWC edit/reschedule save payloads should include **`Id` + `Start_Time__c` / `End_Time__c` / `Shoot_Date__c` / `Status__c` ONLY** — never send unchanged parent Master-Detail fields during `updateRecord`/`Apex update`!
3. **Preserved Demonstration Data & Regression Safety:**
   - Do not modify or delete the `22` `CS360-TEST*` demonstration records (`Production=2, ShootDay=3, Crew=3, Assignment=5, Location=2, LocBooking=2, Expense=5`), and never touch Train Booking (`Booking__c`, `Train__c`, `Passenger__c`, `Train_Booking_Management`, `Passenger_Registration_Flow`).
   - Existing reports/tabs already live in `CineSlate_360` (`Reports`, `Dashboards` tabs included); wire new M4 Executive, Budget Monitoring, and Crew Scheduling dashboards cleanly into `CineSlate_360` App / Lightning Command Center page without modifying existing Permission Set restrictions.
   - After deploying M4 Apex/LWCs, run both M3 Apex suites (`ProductionServiceTest`, `CallSheetServiceTest`, `AssignmentServiceTest`, `CineSlate_M3_IntegrationTest`) and preserved M2 suites (`verification/tests/classes` `--dry-run`) to confirm `>= 75%` org coverage and zero regressions.
