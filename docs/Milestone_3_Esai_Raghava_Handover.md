# CineSlate 360 – Milestone 3 Technical Handover (Esai Raghava)

> **Milestone 3 Owner:** Esai Raghava | **Milestone 1–2 Owner:** Tejesh Kurubara | **Target Org:** `CineSlateDev` (`API 68.0`)  
> **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`  
> **Verified Baseline Commit (`main` & `milestone-3`):** **`601621f`** (`601621f5637c90c0572fe8acffb517a1cbab43ba` — `Merge pull request #2 from TejeshKurubara/fix/m1-m2-list-views`, integrating `7a20004`, `900e580`, `8f4914d`). Final M1/M2 closure verification (`0AfgL00000jboAQSAY` `221/221`, `0AfgL00000jbQZYSA2` `10/10`, 2-pass Scheduled Reminder idempotency + permanent `Active v5` daily `06:00 AM` LA Org TZ via `0AfgL00000jc8DxSAI`, isolated `[REDACTED-OWNER-INBOX]` expense alert test + `Inactive` restore via `0AfgL00000jbDKZSA2`) is on `chore/m1-m2-final-closure` — fast-forward `milestone-3` once merged into `main`.

---

## 1. Current Deployed Baseline Entering Milestone 3
- **Org Cleanliness for Apex:** `0` Custom Apex Classes (`APEX_CLASSES=0`) and `0` Custom Apex Triggers (`APEX_TRIGGERS=0`) are currently deployed in `CineSlateDev`. Verified M2 test classes live cleanly outside `force-app/` in [verification/tests/](../verification/tests/README.md).
- **Verified List Views & Demo Baseline (`0AfgL00000jZjraSAC`):** All `7` `All` list views (`Production__c`, `Shoot_Day__c`, `Crew_Member__c`, `Assignment__c`, `Location__c`, `Location_Booking__c`, `Expense__c`) are live and pinned across all `22` verified demo records (`2, 3, 3, 5, 2, 2, 5`); see [CineSlate360_List_View_Verification_Report.md](./CineSlate360_List_View_Verification_Report.md) and [CineSlate360_M1_M2_Final_Completion_Report.md](./CineSlate360_M1_M2_Final_Completion_Report.md).
- **Schema (`7` Custom Objects, `114` Custom Fields):** See complete field API catalog in [CineSlate360_Data_Dictionary.md](./CineSlate360_Data_Dictionary.md):
  1. `Production__c` (`19` fields; `Name` = Text): `Start_Date__c`, `End_Date__c` *(use `End_Date__c` for M3 date bounds)*, `Actual_Wrap_Date__c`, `Total_Budget__c`, `Total_Actual_Spend__c`, `Pending_Expense_Amount__c`, `Remaining_Budget__c`, `Budget_Utilization_Pct__c`, `Budget_Alert_Status__c` (`Normal`/`Warning`/`Critical`), `Last_Budget_Alert_Date__c`, `Total_Shoot_Days__c`, `Completed_Shoot_Days__c`, `Producer__c`, `Status__c`, `Production_Code__c`, `Production_Type__c`, `Genre__c`, `Contingency_Reserve__c`, `Logline__c`.
  2. `Location__c` (`17` fields; `Name` = Text): `Location_Code__c`, `Location_Type__c`, `Status__c`, `Daily_Rate__c`, `Permit_Required__c`, `Power_Available__c`, `Max_Capacity__c`, `Parking_Capacity__c`, address/contact fields.
  3. `Crew_Member__c` (`15` fields; `Name` = Text): `Crew_Code__c`, `User__c`, `Email__c`, `Email_Normalized__c` (`Unique Case-Insensitive Text(255)`), `Phone__c`, `Department__c`, `Primary_Role__c`, `Union_Affiliation__c`, `Day_Rate__c`, `Overtime_Hourly_Rate__c`, `Availability_Status__c`, `Emergency_Contact_Name__c`, `Emergency_Contact_Phone__c`, `Active__c`, `Active_Assignment_Count__c`.
  4. `Shoot_Day__c` (`17` fields; `Name` = Text Shoot Day Title): `Production__c` (M-D), `Primary_Location__c` (Lookup), `Day_Number__c`, `Shoot_Date__c` (Date), `Start_Time__c` (DateTime), `End_Time__c` (DateTime), `Actual_End_Time__c` (DateTime), `Status__c` (`Draft`/`Scheduled`/`In Progress`/`Wrapped`/`Postponed`/`Cancelled`), `Unit_Type__c`, `Scene_Numbers__c`, `Daily_Budget_Cap__c`, `Assigned_Crew_Count__c`, `Weather_Backup_Plan__c`, `Shoot_Notes__c`, `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Reminder_Sent_At__c`, `Call_Sheet_Due_Tomorrow__c`.
  5. `Assignment__c` (`12` fields; `Name` = AutoNumber `ASN-{00000}`): `Shoot_Day__c` (M-D), `Crew_Member__c` (M-D), `Role_On_Day__c`, `Start_Time__c` (DateTime), `End_Time__c` (DateTime), `Status__c` (`Proposed`/`Confirmed`/`Checked In`/`Completed`/`No-Show`/`Cancelled`), `Agreed_Day_Rate__c`, `Overtime_Hours__c`, `Department__c` (Formula), `Shoot_Date__c` (Formula), `Estimated_Pay__c` (Formula `BlankAsBlank`), `Notes__c`.
  6. `Expense__c` (`19` fields; `Name` = AutoNumber `EXP-{00000}`): `Production__c` (M-D), `Shoot_Day__c`, `Crew_Member__c`, `Location__c`, `Category__c`, `Description__c`, `Expense_Date__c`, `Amount__c`, `Vendor_Name__c`, `Invoice_Number__c`, `Payment_Method__c`, `Approval_Status__c` (`Draft`/`Submitted`/`Approved`/`Paid`/`Rejected`), `Receipt_Attached__c`, `Submitted_Date__c`, `Assigned_Approver__c`, `Approved_By__c`, `Approved_Date__c`, `Rejection_Reason__c`, `Notes__c`.
  7. `Location_Booking__c` (`15` fields; `Name` = AutoNumber `BKG-{00000}`): **Use `Location_Booking__c`, NEVER `Booking__c`** (`Booking__c` belongs to untouched Train Booking). Dual M-D `Production__c`, `Location__c`; `Shoot_Day__c` Lookup; `Booking_Status__c`, `Start_Date__c`, `End_Date__c`, `Daily_Call_Time__c`, `Daily_Vacate_Time__c`, `Negotiated_Daily_Rate__c`, `Security_Deposit__c`, `Permit_Status__c`, `Permit_Reference__c`, `Booking_Days__c`, `Estimated_Total_Cost__c` (`BlankAsBlank`), `Special_Requirements__c`.

---

## 2. Existing Declarative Rules Already Enforced (Do Not Duplicate)
All `23` M1 Validation Rules remain active (`Production__c`: `Valid_End_Date`, `Valid_Actual_Wrap_Date`, `Positive_Budget`, `Require_Production_Core_Fields`; `Location__c`: `Valid_Location_Rates_And_Cap`; `Crew_Member__c`: `Require_Crew_Email`, `Valid_Crew_Rates`, `Require_Crew_Core_Fields`; `Shoot_Day__c`: `Valid_Day_Number`, `Valid_Shoot_Date_Range`, `Valid_Shoot_DateTime_Window`, `Valid_Actual_End_Time`, `Non_Negative_Daily_Budget_Cap`; `Assignment__c`: `Valid_Assignment_Time_Window`, `Non_Negative_Pay_And_Hours`; `Expense__c`: `Require_Approval_Status`, `Positive_Expense_Amount`, `Receipt_Required_On_Submit`, `Prevent_Unauthorized_Approval_Change`; `Location_Booking__c`: `Valid_Booking_Dates`, `Permit_Required_Before_Confirm`, `Non_Negative_Booking_Pricing`, `Require_Booking_Core_Fields`).

---

## 3. Flow vs. Apex Ownership Boundaries (Conflict Prevention)

| Automation Domain | Active M2 Owner | Required M3 Apex Owner (Esai) | Conflict Rule |
| :--- | :--- | :--- | :--- |
| **`Assignment__c` Crew Double-Booking** | **`CineSlate_Assignment_Clash_Prevention` (`Draft` / Inactive)** | **`AssignmentTrigger` (`before insert`, `before update`) + `AssignmentClashService`** | Keep `CineSlate_Assignment_Clash_Prevention` **Inactive/`Draft`** permanently once M3 Apex deploys (or remove in M3) so users never see duplicate errors or double SOQL |
| **Crew Email Normalization** | `CineSlate_Crew_Email_Normalization` (`Active`, Before-Save) | Optional / Coordinate cleanly | Flow already writes `LOWER(TRIM(Email__c))` before save (`before insert`/`before update` triggers also run alongside Before-Save Flows). Do not write contradictory normalization logic |
| **Production & Shoot Day Dates** | Validation Rules (`Valid_End_Date`, `Valid_Shoot_Date_Range`) + `CineSlate_Shoot_Day_Prep` (`Active`) | `ProductionTrigger` / `ShootDayTrigger` + Service (`ShootDayValidationService`, `ProductionService`) | Preserve M1 Validation Rules & `CineSlate_Shoot_Day_Prep`; implement cross-record checks in Apex (e.g., tightening `Production__c.Start_Date__c`/`End_Date__c` must reject if existing child `Shoot_Day__c` records now fall outside the new range—something row-level M1 VRs cannot check on parent updates!) |
| **Expense Approval & Sync** | `CineSlate_Expense_Submission_Prep` (`Active` v2), `CineSlate_Expense_Approval` (`Active`), `CineSlate_Expense_Approval_Sync` (`Active`) | **Do NOT re-implement approval lock/routing in Apex** | Preserve M2 Before-Save `Approved_By__c` clearing and post-commit `ProcessInstanceStep.ActorId` async sync |
| **Budget Threshold Monitoring** | `CineSlate_Production_Budget_Control` (`Active` v2) | Query roll-ups cleanly; no competing status mutator | Let Flow v2 own `Budget_Alert_Status__c` transitions & bell notifications |

---

## 4. Detailed Milestone 3 Apex Requirements for Esai Raghava

### A. Crew Double-Booking Prevention (`AssignmentTrigger` + `AssignmentClashService`)
- **Trigger Events:** `before insert`, `before update`.
- **Eligibility Filter:** Skip check when candidate record has `Crew_Member__c == null || Start_Time__c == null || End_Time__c == null || Status__c IN ('Cancelled', 'No-Show')`.
- **Bulk Database Overlap Query (`1` SOQL for entire batch):**
  1. Collect `Set<Id> crewIds`, `Set<Id> excludeIds`, min `Start_Time__c`, and max `End_Time__c` across all eligible `Trigger.new` records.
  2. Query committed `Assignment__c` rows (`WHERE Crew_Member__c IN :crewIds AND Status__c NOT IN ('Cancelled', 'No-Show') AND Id NOT IN :excludeIds AND Start_Time__c < :maxEnd AND End_Time__c > :minStart`).
- **Same-Transaction Bulk Sibling Overlap Check (Why M3 Apex Replaces Flow 2!):**
  - Compare every eligible candidate in `Trigger.new` against:
    a) Existing committed DB rows for that `Crew_Member__c`, **AND**
    b) Prior eligible sibling rows inside the **same `Trigger.new` batch** (`StartA < EndB && EndA > StartB`)!
- **Overnight & Boundary Logic:**
  - Always evaluate full `DateTime` values (`Start_Time__c < otherEnd && End_Time__c > otherStart`), supporting overnight shifts crossing midnight (e.g., `22:00 Day 1 -> 04:00 Day 2`) AND allowing exact back-to-back shifts (`08:00–12:00` + `12:00–16:00`, where strict inequality `12:00 < 12:00` = `false`).
  - Handle status transitions cleanly: reviving an existing `'Cancelled'`/`'No-Show'` Assignment to `'Confirmed'` MUST trigger overlap validation (`old.Status__c != new.Status__c` as well as time/crew changes).

### B. Production Date & Shoot Day Date Integrity (`Production__c` & `Shoot_Day__c`)
- **Parent Date Narrowing Guard (`ProductionTrigger` `before update`):** If `Production__c.Start_Date__c` increases or `End_Date__c` shrinks, bulk query child `Shoot_Day__c` (`Shoot_Date__c < newStart || Shoot_Date__c > newEnd`) — and optionally `Location_Booking__c` windows if scoped — and call `addError(...)` cleanly so child Shoot Days never become orphaned outside the parent window.
- **Child Date & Window Checks (`ShootDayTrigger`):** Complement (never conflict with) `Valid_Shoot_Date_Range` and `Valid_Shoot_DateTime_Window`; always use **`Production__c.End_Date__c`** (NOT removed `Target_Wrap_Date__c`).

### C. Security, Code Quality & Unit Testing Requirements
- **Bulk-Safe & Governor-Safe:** Zero SOQL or DML inside `for` loops; group handler logic behind a single clean trigger-per-object + Dispatcher + Service pattern with recursion guards where needed.
- **User-Mode Respect & Trigger Execution Context:** Ensure services respect FLS where UI controllers invoke them (M4 `@AuraEnabled` controllers MUST enforce `WITH USER_MODE` / `AccessLevel.USER_MODE`) while keeping validation triggers accurate regardless of whether `Scheduler` or `Admin` inserts assignments (note `Scheduler` lacks FLS on pay fields, so Assignment triggers must NEVER touch restricted rate fields unnecessarily!).
- **Minimum Apex Coverage & Test Matrix (`>= 75%`, aim for `>= 90%`):**
  - **Positive tests:** Back-to-back shifts (`End == next Start`), multi-crew simultaneous shoots, overnight non-overlapping shifts, `Cancelled`/`No-Show` shifted records not blocking new assignments, bulk `200`-record non-overlapping insert, valid `Production` / `Shoot_Day__c` schedule extensions.
  - **Negative tests:** Same-day overlap (`insert` & `update`), overnight midnight-crossing overlap, **same-transaction bulk duplicate sibling insert (`Trigger.new` vs `Trigger.new`)**, reviving `Cancelled -> Confirmed` into an existing slot, shrinking `Production__c.End_Date__c` inside existing child `Shoot_Day__c.Shoot_Date__c`.
- **Preserved M2 Verification Regression:** After deploying M3 Apex classes/triggers, verify zero regressions across all existing M1/M2 suites:
  ```powershell
  sf project deploy start -o CineSlateDev --dry-run `
    --source-dir verification/tests/classes `
    --test-level RunSpecifiedTests `
    --tests CineSlate_M2C_FlowVerificationTest CineSlate_M2D_ApprovalVerificationTest CineSlate_M2_E2E_IntegrationTest `
    --wait 15
  ```
- **Train Booking Protection (Mandatory):** Never touch `Booking__c`, `Train__c`, `Passenger__c`, `Passenger_Registration_Flow`, `Train_Booking_Management`, `Fare_Editor`, `Valid_Age`, or their org data.
