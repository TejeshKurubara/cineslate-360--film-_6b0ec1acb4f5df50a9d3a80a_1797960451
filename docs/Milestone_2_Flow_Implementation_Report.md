# CineSlate 360 – Milestone 2 Flow Implementation Report (Phase M2C)

> [!NOTE]
> **Final M2E/M2F Reconciliation:** Subsequent to Phase M2C, Phase M2D deployed `CineSlate_Expense_Approval` (`Active`, `0AfgL00000jVzjdSAC`), activated `CineSlate_Expense_Approval_Sync` (`Active` v1) and `CineSlate_Expense_Submission_Prep` (`Active` v2) via `0AfgL00000jW2ETSA0`, bringing live Flows to **5 Active / 2 Draft**. `CineSlate_Assignment_Clash_Prevention` (M3 Apex handover) and `CineSlate_Shoot_Day_Call_Sheet_Reminder` (scheduled daily reminder awaiting owner approval) remain `Draft`. See [Milestone_2_Flow_Activation_Matrix.md](./Milestone_2_Flow_Activation_Matrix.md) and [Milestone_2_Final_Implementation_Report.md](./Milestone_2_Final_Implementation_Report.md).

> **Team Member:** Tejesh Kurubara | **Target Org Alias:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Branch:** `milestone-2`  
> **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`

---

## 1. Executive Summary & Deployment Record
Phase M2C implemented, validated, deployed, and selectively verified all **7 Milestone 2 Salesforce Flows** in `force-app/main/default/flows/` under strict least-privilege security, zero-email/zero-real-user-notification testing rules, and strict M2D/M3 dependency gating.

| Step | Command / Scope | Deploy ID | Result | Notes |
| :--- | :--- | :--- | :---: | :--- |
| Initial 7-Flow Validation | `sf project deploy start --dry-run` (`flows`) | `0AfgL00000jV2RrSAK` | `5/7` | Caught `CustomError` token expansion length in Flow 2 and element grouping order in Flow 7; also hardened Notification/Update/TZ XML across Flows 5, 6, 7 |
| Final 7-Flow Validation | `sf project deploy start --dry-run` (`flows`) | `0AfgL00000jVUxaSAG` | `7/7` (`100%`) | `0` errors (`27.98s`) |
| 7-Flow Production Deploy | `sf project deploy start` (`flows`) | `0AfgL00000jVmsrSAC` | `7/7` (`100%`) | `4` Active (v1), `3` Draft/Inactive (v1) (`27.51s`) |
| Flow 5 Bugfix Validation | `sf project deploy start --dry-run` (`CineSlate_Production_Budget_Control`) | `0AfgL00000jVKtPSAW` | `1/1` (`100%`) | Fixed after test suite caught `$Record` mutation hiding `fxIsUpwardEscalation` (`8.27s`) |
| Flow 5 Bugfix Deploy | `sf project deploy start` (`CineSlate_Production_Budget_Control`) | `0AfgL00000jVrEESA0` | `1/1` (`100%`) | Promoted **Version `2` (`Active`)** (`11.42s`) |
| Rolled-Back Runtime Verification | `--dry-run --test-level RunSpecifiedTests` (`CineSlate_M2C_FlowVerificationTest`) | `0AfgL00000jVv05SAC` | `5/5` (`100%`) | Zero Apex persisted, zero test records persisted, zero real users notified (`20.29s`) |

---

## 2. Detailed 7-Flow Architecture Inventory

### Flow 1: `CineSlate_Crew_Email_Normalization` (`Active`, v1)
- **Type & Object:** `RecordBeforeSave` (`CreateAndUpdate`) on `Crew_Member__c` (`force-app/main/default/flows/CineSlate_Crew_Email_Normalization.flow-meta.xml`).
- **Entry Condition:** `NOT(ISBLANK($Record.Email__c)) && (ISNEW() || ISCHANGED($Record.Email__c) || ISBLANK($Record.Email_Normalized__c) || $Record.Email_Normalized__c != LOWER(TRIM($Record.Email__c)))`.
- **Implementation:** Handles non-blank email safely via `fxNormalizedEmail = LOWER(TRIM($Record.Email__c))` before save, allowing Salesforce's case-insensitive unique index on `Email_Normalized__c` to reject duplicates cleanly while keeping `Email_Normalized__c` hidden from non-Admin personas (`CineSlate_Crew_Read_Only`, `CineSlate_Scheduler_Coordinator`, `CineSlate_Finance_Controller`).

### Flow 2: `CineSlate_Assignment_Clash_Prevention` (`Draft` / Inactive, v1)
- **Type & Object:** `RecordBeforeSave` (`CreateAndUpdate`) on `Assignment__c` (`force-app/main/default/flows/CineSlate_Assignment_Clash_Prevention.flow-meta.xml`).
- **Entry Condition:** Overlapping-check eligible records where `Crew_Member__c`, `Start_Time__c`, and `End_Time__c` are populated and `Status__c` is neither `Cancelled` nor `No-Show`.
- **Implementation:** Single indexed `Get Records` checking `Crew_Member__c = $Record.Crew_Member__c`, `Status__c != 'Cancelled'`, `Status__c != 'No-Show'`, `Start_Time__c < $Record.End_Time__c`, `End_Time__c > $Record.Start_Time__c`, `Id != $Record.Id`, with fault handling (`Report_Clash_Query_Fault`) and concise `< 255`-char `Custom Error` (`Block_Overlapping_Assignment`).
- **Boundary & Known Limitation:** Intentionally kept **`Draft`** because permanent double-booking prevention (including **same-transaction bulk sibling overlap checks**) belongs exclusively to **Esai Raghava's Milestone 3 Apex (`AssignmentTrigger`)**. Flow `Get Records` inspects persisted database rows only and cannot compare unsaved sibling records inside the same DML transaction.

### Flow 3: `CineSlate_Shoot_Day_Prep` (`Active`, v1)
- **Type & Object:** `RecordBeforeSave` (`Update`) on `Shoot_Day__c` (`force-app/main/default/flows/CineSlate_Shoot_Day_Prep.flow-meta.xml`).
- **Entry Condition:** `Call_Sheet_Reminder_Sent__c = TRUE && NOT(ISPICKVAL(Status__c, "Wrapped")) && NOT(ISPICKVAL(Status__c, "Cancelled")) && NOT(ISBLANK(Shoot_Date__c)) && Shoot_Date__c >= TODAY() && (ISCHANGED(Shoot_Date__c) || ISCHANGED(Start_Time__c) || ISCHANGED(End_Time__c) || (ISCHANGED(Status__c) && ISPICKVAL(Status__c, "Scheduled")))`.
- **Implementation:** Resets `Call_Sheet_Reminder_Sent__c = false` and clears `Call_Sheet_Reminder_Sent_At__c = null` only when a notified future Shoot Day is rescheduled or reopened to `Scheduled`. Skips note-only edits and `Wrapped`/`Cancelled` records cleanly.

### Flow 4: `CineSlate_Expense_Submission_Prep` (`Active`, v1)
- **Type & Object:** `RecordBeforeSave` (`CreateAndUpdate`) on `Expense__c` (`force-app/main/default/flows/CineSlate_Expense_Submission_Prep.flow-meta.xml`).
- **Entry Condition:** `ISBLANK($Record.Assigned_Approver__c) || ISNEW() || ISCHANGED($Record.Assigned_Approver__c) || (ISCHANGED($Record.Approval_Status__c) && ISPICKVAL($Record.Approval_Status__c, "Submitted"))`.
- **Implementation:**
  1. Clears stale `Approved_Date__c` when a `Rejected` expense transitions back to `Submitted`.
  2. When `Assigned_Approver__c` is manually provided, validates that the target `User` is `IsActive = true` AND either holds the `System Administrator` Profile OR holds `PermissionSetAssignment` for `CineSlate_Finance_Controller` / `CineSlate_Production_Admin`. Unauthorized or inactive targets are blocked via field-level `Custom Error` on `Assigned_Approver__c`.
  3. When `Assigned_Approver__c` is blank, resolves in priority order: active authorized `Production__c.Producer__c` -> active `CineSlate_Finance_Controller` assignee -> active `CineSlate_Production_Admin` assignee -> active `System Administrator` user -> safe blank exit (no fault if none present). Bulk-safe without SOQL or DML inside loops (`colFinanceUserIds` / `colAdminUserIds` queried via `IN`).

### Flow 5: `CineSlate_Production_Budget_Control` (`Active`, v2)
- **Type & Object:** `RecordAfterSave` (`CreateAndUpdate`) on `Production__c` (`force-app/main/default/flows/CineSlate_Production_Budget_Control.flow-meta.xml`).
- **Entry Condition:** `ISNEW() || ISCHANGED($Record.Total_Actual_Spend__c) || ISCHANGED($Record.Total_Budget__c)`. Excludes `Budget_Alert_Status__c` from entry criteria to prevent recursive firing.
- **Implementation & Runtime Fix (v2):** Captures `varComputedTier`, `varPriorTier` (`BLANKVALUE(TEXT($Record.Budget_Alert_Status__c), "Normal")`), `varIsUpwardEscalation`, and `varNextAlertTimestamp` in `Capture_Budget_State_Snapshot` **before** `Update_Budget_Alert_State` mutates `$Record` (v1 evaluated `fxIsUpwardEscalation` after `$Record.Budget_Alert_Status__c` updated in memory, suppressing timestamps and alerts; fixed and deployed as **v2**).
  - `< 80%` (or zero/blank budget): `Normal`
  - `80% to < 100%`: `Warning`
  - `>= 100%`: `Critical` (alerting/monitoring only; **zero** hard budget cap introduced)
  - Dispatches in-app `CineSlate_Alert_Notification` ONLY on upward escalation (`Normal -> Warning/Critical`, `Warning -> Critical`) to deduplicated active `Producer__c` and `OwnerId` users. Fault-handled via `Ignore_NonFatal_Notification_Fault`.

### Flow 6: `CineSlate_Expense_Approval_Sync` (`Draft` / Inactive, v1)
- **Type & Object:** `RecordAfterSave` (`Update`) on `Expense__c` with **`scheduledPaths` (`Post_Approval_Commit_Sync`, `offsetNumber=0`, `offsetUnit=Minutes`, `timeSource=RecordTriggerEvent`)** (`force-app/main/default/flows/CineSlate_Expense_Approval_Sync.flow-meta.xml`).
- **Trigger Condition:** `doesRequireRecordChangedToMeetCriteria = true`, `(ISPICKVAL($Record.Approval_Status__c, "Approved") || ISPICKVAL($Record.Approval_Status__c, "Rejected")) && (ISBLANK($Record.Approved_By__c) || (ISPICKVAL($Record.Approval_Status__c, "Rejected") && ISBLANK($Record.Rejection_Reason__c)))`.
- **Architecture Decision & Limitation Addressed:** Synchronous After-Save execution during Salesforce Approval Field Updates can run before `ProcessInstanceStep` commits to the database. Configuring a **`0`-minute post-commit async `scheduledPaths`** branch reads committed `ProcessInstance` + `ProcessInstanceStep` (`StepStatus IN ('Approved','Rejected')`, sorted descending by `CreatedDate`) and syncs actual `ActorId` (never assuming `$User.Id`) into `Approved_By__c` and `Comments` into `Rejection_Reason__c` when blank.
- **Activation Gate:** Kept **`Draft`** until native `CineSlate_Expense_Approval` deploys and is end-to-end tested in **Phase M2D**.

### Flow 7: `CineSlate_Shoot_Day_Call_Sheet_Reminder` (`Draft` / Inactive, v1)
- **Type & Object:** `Scheduled` Flow (`Daily`, start date `2026-12-23`, start time `14:00:00.000Z`) on `Shoot_Day__c` (`force-app/main/default/flows/CineSlate_Shoot_Day_Call_Sheet_Reminder.flow-meta.xml`).
- **Entry Filter:** `Call_Sheet_Due_Tomorrow__c = true AND Call_Sheet_Reminder_Sent__c = false`.
- **Implementation:** Collects non-`Cancelled`, non-`No-Show` `Assignment__c` rows -> single `IN` query for active `Crew_Member__c` (`Active__c = true`, `User__c != null`) -> single `IN` query for `IsActive = true` `User` rows -> `RemoveAll` + `Add` deduplication -> in-app `customNotificationAction` (`CineSlate_Alert_Notification`) -> updates `Call_Sheet_Reminder_Sent__c = true` & `Call_Sheet_Reminder_Sent_At__c = $Flow.CurrentDateTime` **only on notification success connector** (fault path `Handle_Notification_Dispatch_Fault` prevents premature flag marking).
- **Timezone Documentation:** `CineSlateDev` global timezone remains untouched at `America/Los_Angeles` (`PST UTC-8` / `PDT UTC-7`). `14:00:00.000Z` executes at **`06:00 AM` PST (`19:30` IST same calendar day)** during winter (`+13.5h`) and `07:00 AM` PDT (`19:30` IST) during US Daylight Saving Time (`+12.5h`); India-based coordinators testing at IST morning/afternoon should account for `TODAY()` rolling over 12.5–13.5 hours later in LA.
- **Activation Gate:** Kept **`Draft`** until recipient safety & schedule approval in Phase M2D.

---

## 3. Org Isolation & Boundaries
- **Expense Approval Process:** `0` Custom Approval Processes deployed (`CS_APPROVAL_PROCESSES=0`). Deferred to **Phase M2D**.
- **Apex Boundaries:** `0` custom Apex Triggers and `0` custom Apex Classes persisted (`ORG_APEX_TRIGGERS=0`, `ORG_APEX_CLASSES=0`). Permanent double-booking trigger remains reserved for **Milestone 3 (Esai Raghava)**.
- **Train Booking Protection:** `Passenger_Registration_Flow` (`Active`, v1), `Train__c=2`, `Passenger__c=1`, `Booking__c=0` verified completely unchanged.
- **Demo Records & Global Org Settings:** `Production__c=2` (`CS360-T01` `4.00%`, `CS360-T02` `0.00%`), `Location__c=2`, `Crew_Member__c=3`, `Shoot_Day__c=3`, `Assignment__c=5`, `Expense__c=5`, `Location_Booking__c=2` and `America/Los_Angeles` org TZ remain untouched.
