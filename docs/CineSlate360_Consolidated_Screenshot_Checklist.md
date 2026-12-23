# CineSlate 360 – Consolidated Screenshot & Evidence Checklist (`M1 & M2`)

> **Org Alias:** `CineSlateDev` (`orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com`) | **Automated CLI Launch:** `sf org open -o CineSlateDev`  
> **Drop Folders:** [evidence/milestone-1/](../evidence/milestone-1/README.md) & [evidence/milestone-2/](../evidence/milestone-2/README.md)  
> **Verified Automated Test Ledger:** [CineSlate_M1_M2_Verified_Test_Summary.md](../evidence/test-logs/CineSlate_M1_M2_Verified_Test_Summary.md)

*(Zero fabricated screenshots. Because Setup & Lightning UI require interactive owner authentication and MFA, save real `.png` captures using the filenames below.)*

---

## Part A — Milestone 1 & List Views (`evidence/milestone-1/`)

| Target Filename | Exact Salesforce Setup / Lightning Path | Required Visual Proof | Status |
| :--- | :--- | :--- | :---: |
| `m1-01-cineslate-360-app.png` | **App Launcher (`9-dot`) -> `CineSlate 360`** | `#1B2234` header branding and all `10` tabs (`Home`, `Productions`, `Shoot Days`, `Crew Members`, `Assignments`, `Locations`, `Location Bookings`, `Expenses`, `Reports`, `Dashboards`) | `[ ] Pending Save` *(Verified live manually)* |
| `m1-02-listviews-pinned.png` | Open **Productions**, **Shoot Days**, **Crew Members**, **Assignments**, **Locations**, **Location Bookings**, **Expenses** tabs (e.g. `.../lightning/o/Shoot_Day__c/list?filterName=All`) | Pinned `All ...` views showing `2`, `3`, `3`, `5`, `2`, `2`, `5` = `22` `CS360-TEST` records | `[ ] Pending Save` *(Verified & pinned manually)* |
| `m1-03-object-manager-objects.png` | **Setup (Gear) -> Object Manager** -> Quick Find / open each of the `7` CineSlate objects (**Details** + **Fields & Relationships**) | All `7` objects, `114` total custom fields (`19+17+15+17+12+19+15`), `6` M-D, `9` Lookups, `6` Roll-Ups, `8` Formulas | `[ ]` |
| `m1-04-schema-builder-erd.png` | **Setup -> Quick Find: `Schema Builder`** -> **Clear All** -> select **only `7` CineSlate objects** -> **View Options** (`Display Element Names`, `Relationships`) -> **Auto-Layout** | Clean `7`-object ERD showing `6` red Master-Detail connectors and Lookup links | `[ ]` |
| `m1-05-validation-rules.png` | **Setup -> Object Manager -> `<Object>` -> Validation Rules** | All `23` active rules (`Production`: `4`, `Location`: `1`, `Crew`: `3`, `Shoot Day`: `5`, `Assignment`: `2`, `Expense`: `4`, `Location Booking`: `4`) | `[ ]` |
| `m1-06-permission-sets.png` | **Setup -> Quick Find: `Permission Sets`** + open **`CineSlate_Production_Admin` -> Manage Assignments** + **Quick Find: `Custom Permissions`** | `4` `CineSlate_*` Permission Sets, owner-only `Production Admin` assignment, `CineSlate_Approve_Expenses` | `[ ]` |
| `m1-07-sharing-and-groups.png` | **Setup -> Quick Find: `Sharing Settings`** & **Quick Find: `Public Groups`** | `Production` (`Private`), `Crew Member` & `Location` (`Public Read Only`), `Controlled by Parent`, `5` criteria rules, `3` Public Groups (`0` temp users) | `[ ]` |
| `m1-08-train-booking-protection.png` | **Object Manager -> `Booking`** + **App Manager -> `Train Booking Management`** + **Flows -> `Passenger Registration Flow`** | Existing `Booking__c` (`Train__c`, `Passenger__c`), app, and active flow completely untouched | `[ ]` |

---

## Part B — Milestone 2 Automation & Approvals (`evidence/milestone-2/`)

| Target Filename | Exact Salesforce Setup / Lightning Path | Required Visual Proof | Status |
| :--- | :--- | :--- | :---: |
| `m2-01-flows-inventory.png` | **Setup -> Quick Find: `Flows`** -> sort/filter `CineSlate` | `6 Active` Flows (`Email Normalization`, `Shoot Day Prep`, `Expense Submission Prep` v2, `Production Budget Control` v2, `Expense Approval Sync`, `Shoot Day Call Sheet Reminder` v5) & `1 Draft` Flow (`Assignment Clash Prevention`) | `[ ]` |
| `m2-02-budget-control-flow.png` | **Setup -> Flows -> `CineSlate Production Budget Control`** (v2) | Full Flow Builder canvas showing `Capture Budget State Snapshot`, tier transitions (`<80%`, `80–<100%`, `>=100%`), and `Send Budget Alert Bell` (`CineSlate_Alert_Notification`) | `[ ]` |
| `m2-03-scheduled-reminder-flow.png` | **Setup -> Flows -> `CineSlate Shoot Day Call Sheet Reminder`** (**Active v5**) + **Setup -> `Scheduled Jobs`** | `Daily`, Start Date `2026-12-23`, Time `06:00 AM` (`06:00:00.000Z` LA PST = `14:00 UTC` / `19:30 IST`), `Call_Sheet_Due_Tomorrow__c = True && Call_Sheet_Reminder_Sent__c = False`, status **`Active`**, plus `Scheduled Jobs` entry (`NextFireTime = 2026-12-24 14:00 UTC`) | `[ ]` |
| `m2-04-approval-process-setup.png` | **Setup -> Quick Find: `Approval Processes` -> Manage: `Expense` -> `CineSlate Expense Approval Process`** | `Active`, Entry Criteria, `Allowed Submitters`, `AdminOnly` record lock, `Finance_Or_Admin_Approval` (`Assigned_Approver__c`), Approval/Rejection/Recall actions | `[ ]` |
| `m2-05-email-templates-and-inactive-rules.png` | **Setup -> `Classic Email Templates` (`CineSlate Email Templates`)** & **Setup -> `Workflow Rules`** | All `5` templates visible; all `3` `Expense_Notify_On_*` Workflow Rules shown with **`Active` unchecked (`Inactive`)** | `[ ]` |
| `m2-06-approval-history-and-budget-bell.png` | On `CineSlate 360` using **1 temporary** isolated `Production` & `Expense` (*delete temp records afterward to keep `CS_RECS=22`!*): click **Submit for Approval** -> **Approve** -> push budget `80%`/`100%` | **Approval History** (`RelatedProcessHistoryList`), synced `Approved By` + `Approved Date`, `Budget Alert Status = Warning / Critical`, top-right Notification Bell | `[ ]` |
