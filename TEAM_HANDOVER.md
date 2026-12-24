# CineSlate 360 – Team Handover Guide

> **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git` | **Salesforce API Version:** `68.0` (`Winter '27`) | **Target Org Alias:** `CineSlateDev` | **Current Baseline:** `Milestones 1–4 Technical Implementation & Org Deployment Complete (Staged on milestone-4 for Nitin Singh Authorized Commit)`

---

## 1. Project Overview & Repository Structure
**CineSlate 360** is a native Salesforce Film Production Scheduling & Crew Command Center built strictly with Salesforce Platform metadata, Flows, Apex, and Lightning Web Components.

```text
CineSlate360/
├── force-app/main/default/
│   ├── applications/         # CineSlate_360 Lightning App (Standard Navigation, 10 tabs)
│   ├── approvalProcesses/    # Expense__c.CineSlate_Expense_Approval (Active)
│   ├── customPermissions/    # CineSlate_Approve_Expenses
│   ├── email/                # CineSlate_Email_Templates folder + 5 Classic Text templates
│   ├── flows/                # 7 Flows (5 Active, 2 Draft: Clash Prevention & Call Sheet Reminder)
│   ├── groups/               # 3 Public Groups (Finance, Scheduler, Crew)
│   ├── layouts/              # 7 Page Layouts (Expense Layout includes RelatedProcessHistoryList)
│   ├── notificationtypes/    # CineSlate_Alert_Notification (Desktop + Mobile)
│   ├── objects/              # 7 Objects, 114 Custom Fields, 7 Compact Layouts, 23 Validation Rules
│   ├── permissionsets/       # 4 Persona Permission Sets (updated for M2 FLS)
│   ├── sharingRules/         # 5 Sharing Criteria Rules (Production__c, Crew_Member__c, Location__c)
│   ├── tabs/                 # 7 Custom Object Tabs
│   └── workflows/            # Expense__c Field Updates (10), Alerts (3), Inactive Email Rules (3)
├── verification/tests/       # Preserved M2C/M2D/E2E @isTest suites outside deployable tree
├── docs/                     # M1/M2 Data Dictionary, Checklists, Test/Safety/Screenshot Reports, M3 Handover
├── config/                   # Scratch org definition template
├── scripts/                  # Sample helper script stubs
├── sfdx-project.json         # SFDX project configuration (package directory: "force-app", API 68.0)
├── README.md                 # Project overview, test instructions & architecture links
└── TEAM_HANDOVER.md          # Team setup, branch workflow, governance & M2-M4 handoff guide
```

### Non-Conflicting Schema Decision (`Location_Booking__c`)
To preserve existing **Train Booking** components (`Booking__c`, `Train__c`, `Passenger__c`, `Train_Booking_Management`, `Passenger_Registration_Flow`, `Fare_Editor`), CineSlate location reservations use **`Location_Booking__c`** across all Milestone 1–4 development.

---

## 2. Project Setup & Git Clone Instructions

### Prerequisites
- **Git** (`>= 2.40`)
- **Salesforce CLI** (`sf` CLI v2+, Node LTS)
- **Visual Studio Code** + **Salesforce Extension Pack**
- *(Optional for LWC/Lint/Prettier checks in M3/M4)* **Node.js** + `npm install`

### Clone the Repository
```powershell
git clone https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git
cd cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451
```

Checkout your active milestone branch (see Branch Workflow below):
```powershell
git fetch origin
git checkout milestone-2   # Example for Milestone 2 contributor
```

---

## 3. Git Branch Workflow

| Branch | Purpose & Ownership | Protection / Merge Rule |
| :--- | :--- | :--- |
| **`main`** | Clean, verified capstone integration branch (currently synced with verified Milestone 1). | Never commit untested metadata directly; integrate via reviewed PRs only. **Never force-push.** |
| **`milestone-1`** | Locked Milestone 1 baseline (Data Model, Relationships, Validations, Security, App, Audit Docs). | Frozen reference baseline; bugfixes only if critical to downstream milestones. |
| **`milestone-2`** | Record-Triggered Flows, Scheduled Call Sheet Reminders, Expense Approval Process & Email Templates, `Email_Normalized__c` Before-Save Flow. | Branch off `milestone-2` using `feat/m2-<short-topic>`; PR back to `milestone-2`, then integrate to `main`. |
| **`milestone-3`** | Bulkified Apex Triggers, Trigger Handlers, Service Classes & Positive/Negative Unit Tests (`>= 75%` coverage). | Branch off `milestone-3` using `feat/m3-<short-topic>`; PR back to `milestone-3` after `main` includes verified M2 dependencies. |
| **`milestone-4`** | Interactive Shoot Calendar LWC, Date Navigation, Filtering/Search, Executive/Budget/Crew Dashboards & Reports. | Branch off `milestone-4` using `feat/m4-<short-topic>`; PR back to `milestone-4`. |

### Standard Daily Git Workflow
```powershell
git checkout milestone-2
git pull origin milestone-2
git checkout -b feat/m2-expense-approval
# Make focused edits & test in Salesforce
git status
git add force-app docs
git commit -m "feat(m2): add Expense approval process and email alert"
git push -u origin feat/m2-expense-approval
```
- **Never commit** `.sf/`, `.sfdx/`, auth tokens, credentials, debug logs, CSV exports with PII, or temporary `mdapi/`/`retrieved/` folders.

---

## 4. Salesforce CLI Authentication Instructions

Each contributor authenticates locally with their own Salesforce Developer Edition session (never share tokens, session IDs, passwords, or `.sf`/`.sfdx` files):

```powershell
# Authenticate via browser OAuth (creates local auth cache outside Git tracking)
sf org login web --alias CineSlateDev --set-default

# Confirm authenticated connection (safe check — never commit org auth tokens/URLs)
sf org list
sf org display --target-org CineSlateDev
```

> **Windows PowerShell Note:** If Node 20+ hits intermittent IPv6 `fetch failed` on `sf` CLI network calls, run `$env:NODE_OPTIONS='--dns-result-order=ipv4first'` in your local PowerShell session before running `sf`.

> **Security Reminder:** Never run `sf org display --verbose` into tracked files or paste SFDX Auth URLs (`force://...`) into commits, PR descriptions, or documentation.

---

## 5. Data Dictionary & Reference Schema
All `7` Custom Objects, **`114` Custom Fields** (`108` M1 + `6` M2), `6` Master-Detail relationships (`writeRequiresMasterRead=true`), `9` Lookups, `6` Roll-Up Summaries, `8` Formulas, `23` Validation Rules, `4` Permission Sets, `3` Public Groups, `5` Sharing Criteria Rules, and `1` Custom Permission are documented in:
- **[CineSlate360_Data_Dictionary.md](./docs/CineSlate360_Data_Dictionary.md)**

### Quick API Baseline for Downstream Developers
- `Production__c`: `Start_Date__c`, `End_Date__c` *(use `End_Date__c` for M3 date checks)*, `Actual_Wrap_Date__c`, `Total_Budget__c`, `Total_Actual_Spend__c`, `Pending_Expense_Amount__c`, `Remaining_Budget__c`, `Budget_Utilization_Pct__c`, `Budget_Alert_Status__c` (`Normal`, `Warning`, `Critical`), `Last_Budget_Alert_Date__c`
- `Shoot_Day__c`: `Name` *(Text: Shoot Day Title)*, `Production__c` *(M-D)*, `Shoot_Date__c`, `Start_Time__c` (`DateTime`), `End_Time__c` (`DateTime`), `Status__c`, `Assigned_Crew_Count__c`, `Shoot_Notes__c`, `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Reminder_Sent_At__c`, `Call_Sheet_Due_Tomorrow__c`
- `Assignment__c`: `Shoot_Day__c` *(M-D)*, `Crew_Member__c` *(M-D)*, `Start_Time__c` (`DateTime`), `End_Time__c` (`DateTime`), `Status__c` (`Cancelled`, `No-Show`), `Estimated_Pay__c` (`BlankAsBlank`)
- `Crew_Member__c`: `Email__c`, `Email_Normalized__c` *(Unique CI Text(255) — populated by active Flow `CineSlate_Crew_Email_Normalization`)*, `Day_Rate__c`, `Overtime_Hourly_Rate__c`, `Active_Assignment_Count__c`
- `Location__c`: `Daily_Rate__c`, `Permit_Required__c`, `Status__c`
- `Location_Booking__c`: `Production__c` *(M-D)*, `Location__c` *(M-D)*, `Booking_Status__c`, `Start_Date__c`, `End_Date__c`, `Booking_Days__c`, `Estimated_Total_Cost__c` (`BlankAsBlank`), `Permit_Status__c`
- `Expense__c`: `Production__c` *(M-D)*, `Approval_Status__c` (`Draft`, `Submitted`, `Approved`, `Paid`, `Rejected`), `Amount__c`, `Receipt_Attached__c`, `Assigned_Approver__c`, `Approved_By__c`, `Approved_Date__c`, `Rejection_Reason__c`

---

## 6. Deployment Safety Rules
1. **Validate First (`--dry-run`):** Always validate before real deployment:
   ```powershell
   sf project deploy start -o CineSlateDev --source-dir force-app/main/default --dry-run --wait 15
   ```
2. **Scoped Deployments Only:** Deploy only CineSlate components under `force-app/main/default`. Never run org-wide destructive deployments (`--purge-on-delete` or `sf project delete source`) without explicit team lead review.
3. **Zero Touch on Existing Org Assets:** Never retrieve, overwrite, or delete Train Booking objects (`Booking__c`, `Train__c`, `Passenger__c`), `Train_Booking_Management`, `Passenger_Registration_Flow`, `Fare_Editor`, `Booking Agent`, `Station Manager`, or unrelated existing records.
4. **Preserve Required-via-VR FLS Design:** Do **not** switch the `9` core operational fields (`Production__c`: `Status__c`, `Start_Date__c`, `End_Date__c`; `Crew_Member__c`: `Department__c`, `Primary_Role__c`, `Availability_Status__c`; `Location_Booking__c`: `Booking_Status__c`, `Start_Date__c`, `End_Date__c`) back to `<required>true</required>` — doing so re-breaks `CineSlate_Finance_Controller` Read-Only FLS and causes Salesforce to auto-grant profile FLS on `Standard Platform User`.
5. **Keep Demo Data Isolated:** Preserve `CS360-TEST-*` baseline records or create clearly prefixed test records with `.invalid` emails when validating Flows/Apex.

---

## 7. Milestone Ownership & Scope Boundaries

| Milestone | Scope Summary | Status | Branch |
| :--- | :--- | :--- | :--- |
| **Milestone 1** *(Owner: Tejesh Kurubara)* | 7 Objects, 108 M1 Fields, 6 M-D, 8 Lookups, 6 Roll-Ups, 7 Formulas, 23 Validation Rules, `CineSlate_360` App, 4 PermSets, 3 Groups, 5 Sharing Rules | **Technical Implementation Complete** *(Manual UI screenshots pending)* | `milestone-1` |
| **Milestone 2** *(Owner: Tejesh Kurubara)* | 6 M2 Support Fields (`114` total), 7 Flows (`5 Active`, `2 Draft`), Active `CineSlate_Expense_Approval`, 10 WorkflowFieldUpdates, 3 Email Alerts (`3` Inactive Rules), `CineSlate_Alert_Notification`, 5 Email Templates, Preserved E2E Tests (`10/10`) | **Technical Implementation Complete** *(Pending PR review + owner activation/screenshot capture)* | `milestone-2` |
| **Milestone 3** *(Owner: Esai Raghava)* | Bulk-safe Apex Triggers (`ProductionTrigger`, `ShootDayTrigger`, `AssignmentTrigger`), Handlers & Services (`AssignmentService` with permanent double-booking prevention & `WITH SYSTEM_MODE`, `ProductionService`, `CallSheetService`, `CineSlateConstants`) + `17/17` Unit Tests | **Merged (`7861476` on `origin/main`)** | `milestone-3` |
| **Milestone 4** *(Owner: Nitin Singh)* | `CineSlateCalendarController` (`95.26%`), `cineSlateShootCalendar` & `cineSlateCommandCenter` LWCs, `CineSlate_Command_Center` AppPage/Tab, `5` Report Types, `11` Native Reports, `3` `LoggedInUser` Dynamic Dashboards, Folder Sharing, `96%` Org Coverage | **Technical Implementation & Org Deployment Complete (`0AfgL00000jkKLCSA2`)** *(Staged locally on `milestone-4`; awaits Nitin's authorized commit/push/PR & screenshots)* — See [Milestone_4_Final_Completion_Report.md](./docs/Milestone_4_Final_Completion_Report.md) | `milestone-4` |

---

## 8. Shared Salesforce Org Coordination (`CineSlateDev`)
1. **Sync Before Editing Shared Metadata:** If multiple developers deploy to `CineSlateDev`, run `git pull` AND inspect existing metadata via `sf project retrieve preview` before modifying shared `PermissionSets`, `Layouts`, `Production__c`, or `CineSlate_360.app-meta.xml`.
2. **Coordinate License Usage:** The org currently holds `6` free `Salesforce Platform` licenses (`0/6` in use after M1 cleanup). Any temporary test users created in M2/M3 security tests MUST use `.invalid` emails, `triggerUserEmail = false`, and be deactivated cleanly after testing.
3. **Zero Unreviewed Org Click-Edits:** Any declarative changes made in Setup UI (Flows, Approval Processes, Email Templates, Dashboards, Reports) during M2/M4 MUST be retrieved (`sf project retrieve start`), reviewed for clean diff (zero unrelated metadata), and committed to the corresponding `milestone-*` branch.

---

## 9. Milestone 2 & Milestone 3 Automation Conflict Prevention
1. **Before-Save Email Normalization (`Crew_Member__c.Email_Normalized__c`):**
   - `Email_Normalized__c` is a unique case-insensitive `Text(255)` field permanently populated before save by the active Milestone 2 Flow **`CineSlate_Crew_Email_Normalization`**.
   - Do **not** rebuild duplicate email normalization inside M3 `CrewMemberTrigger` without retiring the Flow first.
2. **Crew Clash & Overnight Shift Validation (`Assignment__c` & `Shoot_Day__c`):**
   - Always check exact `DateTime` overlap windows (`Start_Time__c` < candidate `End_Time__c` AND `End_Time__c` > candidate `Start_Time__c`) — never assume `Start_Time__c` and `End_Time__c` fall on the same date, because overnight shoots span midnight.
   - Exclude `Cancelled` and `No-Show` records from overlap checks (`Status__c` not `Cancelled`/`No-Show`), matching `Assigned_Crew_Count__c` and `Active_Assignment_Count__c`.
   - **`CineSlate_Assignment_Clash_Prevention`** remains **`Draft` (`Inactive`)** intentionally because permanent bulk same-transaction double-booking prevention belongs to **Esai Raghava's Milestone 3 `AssignmentTrigger`**.
3. **Expense Approval Process & Validation Compatibility (`Expense__c`):**
   - `Expense__c.Prevent_Unauthorized_Approval_Change` enforces:
     `(ISNEW() || ISCHANGED(Approval_Status__c)) && (ISPICKVAL(Approval_Status__c, "Approved") || ISPICKVAL(Approval_Status__c, "Paid") || ISPICKVAL(Approval_Status__c, "Rejected")) && NOT($Permission.CineSlate_Approve_Expenses) && $Profile.Name != "System Administrator"`.
   - Native **`CineSlate_Expense_Approval`**, **`CineSlate_Expense_Submission_Prep`** (`v2`), and **`CineSlate_Expense_Approval_Sync`** (`v1`, reading `ProcessInstanceStep.ActorId`) are active; do not duplicate status/approver updates in M3 Apex.
4. **Budget Guard Triggers / Flows:**
   - `CineSlate_Production_Budget_Control` (`v2`, active) evaluates `Total_Actual_Spend__c` (`Approved` + `Paid`) against `Total_Budget__c` (`<80%` Normal, `80–<100%` Warning, `>=100%` Critical) without introducing an unrequested hard budget cap.

---

## 10. Integration Strategy (`M1 -> M2 -> M3 -> M4 -> main`)
1. **Sequential Milestone Integration:**
   - **Step 1:** `milestone-2` builds on `main` (`milestone-1` baseline), validates in `CineSlateDev`, and merges to `main` via PR.
   - **Step 2:** `milestone-3` pulls updated `main` (receiving verified M2 Flows/Approval metadata), implements bulkified Apex triggers/services + tests (`>= 75%` coverage), keeps `CineSlate_Assignment_Clash_Prevention` inactive, and merges to `main`.
   - **Step 3:** `milestone-4` pulls updated `main`, implements `@AuraEnabled(cacheable=true)` Apex controllers (respecting `WITH USER_MODE` / `Security.stripInaccessible` per M1 security matrix!) + LWC Calendar + Dashboards/Reports, and merges to `main`.
2. **Release Gate Before Every PR to `main`:**
   - `sf project deploy start --dry-run` passes with `0` errors.
   - Preserved M2 verification suites (`verification/tests/classes`) + M3 Apex tests pass cleanly (`>= 75%` coverage).
   - All `23` M1 validation rules, `8` cumulative formulas, `6` roll-ups, and FLS/Sharing restrictions pass regression checks.
   - Zero Train Booking files or unrelated org components appear in `git diff`.
   - Documentation in `docs/` is updated alongside new metadata.

---

### Milestone 1 & Milestone 2 Reference Documents
- [CineSlate360_Data_Dictionary.md](./docs/CineSlate360_Data_Dictionary.md)
- [Milestone_1_Final_Checklist.md](./docs/Milestone_1_Final_Checklist.md)
- [Milestone_2_Final_Checklist.md](./docs/Milestone_2_Final_Checklist.md)
- [Milestone_2_Final_Implementation_Report.md](./docs/Milestone_2_Final_Implementation_Report.md)
- [Milestone_2_Final_Test_Report.md](./docs/Milestone_2_Final_Test_Report.md)
- [Milestone_2_Notification_Safety_Report.md](./docs/Milestone_2_Notification_Safety_Report.md)
- [Milestone_2_Screenshot_Guide.md](./docs/Milestone_2_Screenshot_Guide.md)
- [Milestone_3_Esai_Raghava_Handover.md](./docs/Milestone_3_Esai_Raghava_Handover.md)
- [Preserved Verification Tests](./verification/tests/README.md)

### Milestone 3 Reference & Milestone 4 Handover Documents
- [Milestone_3_Requirements_Mapping.md](./docs/Milestone_3_Requirements_Mapping.md)
- [Milestone_3_Apex_Architecture.md](./docs/Milestone_3_Apex_Architecture.md)
- [Milestone_3_Business_Logic.md](./docs/Milestone_3_Business_Logic.md)
- [Milestone_3_Bulkification_Report.md](./docs/Milestone_3_Bulkification_Report.md)
- [Milestone_3_Unit_Test_Report.md](./docs/Milestone_3_Unit_Test_Report.md)
- [Milestone_3_Code_Coverage_Report.md](./docs/Milestone_3_Code_Coverage_Report.md)
- [Milestone_3_Deployment_Report.md](./docs/Milestone_3_Deployment_Report.md)
- [Milestone_3_Security_Verification_Report.md](./docs/Milestone_3_Security_Verification_Report.md)
- [Milestone_3_Screenshot_Guide.md](./docs/Milestone_3_Screenshot_Guide.md)
- [Milestone_3_Final_Completion_Report.md](./docs/Milestone_3_Final_Completion_Report.md)
- [Milestone_4_Nitin_Singh_Handover.md](./docs/Milestone_4_Nitin_Singh_Handover.md)
- [evidence/milestone-3/README.md](./evidence/milestone-3/README.md)

### Milestone 4 Reference & Capstone Completion Documents
- [Milestone_4_LWC_Architecture.md](./docs/Milestone_4_LWC_Architecture.md)
- [Milestone_4_Calendar_Technical_Specification.md](./docs/Milestone_4_Calendar_Technical_Specification.md)
- [Milestone_4_Reports_Dashboards_Guide.md](./docs/Milestone_4_Reports_Dashboards_Guide.md)
- [Milestone_4_Command_Center_Guide.md](./docs/Milestone_4_Command_Center_Guide.md)
- [Milestone_4_Unit_Test_Report.md](./docs/Milestone_4_Unit_Test_Report.md)
- [Milestone_4_Security_Verification_Report.md](./docs/Milestone_4_Security_Verification_Report.md)
- [Milestone_4_Deployment_Report.md](./docs/Milestone_4_Deployment_Report.md)
- [Milestone_4_Screenshot_Guide.md](./docs/Milestone_4_Screenshot_Guide.md)
- [Milestone_4_Final_Completion_Report.md](./docs/Milestone_4_Final_Completion_Report.md)
- [CineSlate360_Final_Capstone_Summary.md](./docs/CineSlate360_Final_Capstone_Summary.md)
- [CineSlate360_Final_Completion_Checklist.md](./docs/CineSlate360_Final_Completion_Checklist.md)
- [evidence/milestone-4/README.md](./evidence/milestone-4/README.md)
