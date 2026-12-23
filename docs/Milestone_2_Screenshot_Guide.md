# CineSlate 360 – Milestone 1 & Milestone 2 Screenshot Evidence Guide

> **Org Alias:** `CineSlateDev` | **Screenshot Status:** **PENDING MANUAL CAPTURE** *(Zero fabricated screenshots)*  
> **Launch Command:** `sf org open -o CineSlateDev`

---

## Part A — Milestone 1 Screenshots (`[ ] Pending` — See Full Steps in [Milestone_1_Screenshot_Guide.md](./Milestone_1_Screenshot_Guide.md))
1. **CineSlate Lightning App (`CineSlate_360`):** **App Launcher -> `CineSlate 360`** (`#1B2234` header, all `10` tabs).
2. **Setup -> Object Manager:** All `7` CineSlate objects (`Production__c`, `Location__c`, `Crew_Member__c`, `Shoot_Day__c`, `Assignment__c`, `Expense__c`, `Location_Booking__c`) alongside untouched `Booking__c`.
3. **Fields & Relationships:** All `114` deployed fields across the 7 objects (`19+17+15+17+12+19+15`).
4. **Setup -> Schema Builder:** Clear All -> select ONLY the `7` CineSlate objects -> **Display Element Names** + **Relationships** -> capture ERD (`6` Master-Detail, `9` Lookups).
5. **Setup -> Permission Sets / Public Groups / Sharing Settings / Validation Rules:** `4` PermSets (`Admin` assigned solely to Project Owner), `3` Groups, `5` Sharing Criteria Rules (`Production__c` OWD Private, `Location__c`/`Crew_Member__c` Public Read Only, children Controlled by Parent), and `23` active Validation Rules.

---

## Part B — Milestone 2 Screenshots (`[ ] Pending Manual Capture`)

### 1. Flow Builder & Active Flow Inventory (`[ ] Pending`)
1. Open **Setup (Gear Icon) -> Quick Find -> `Flows`**.
2. Filter or sort to show all `7` `CineSlate_*` Flows alongside active `Passenger_Registration_Flow`:
   - `CineSlate Crew Email Normalization` (**Active v1**)
   - `CineSlate Shoot Day Prep` (**Active v1**)
   - `CineSlate Expense Submission Prep` (**Active v2**)
   - `CineSlate Production Budget Control` (**Active v2**)
   - `CineSlate Expense Approval Sync` (**Active v1**)
   - `CineSlate Assignment Clash Prevention` (**Inactive / Draft v1**)
   - `CineSlate Shoot Day Call Sheet Reminder` (**Inactive / Draft v1**)
3. Click **`CineSlate Expense Submission Prep`** and **`CineSlate Crew Email Normalization`** to open **Flow Builder** and capture full canvas layout + trigger criteria.

### 2. Production Budget Control Flow (`[ ] Pending`)
1. From **Setup -> Flows**, click **`CineSlate Production Budget Control`** (v2) to open **Flow Builder**.
2. Capture the full canvas highlighting `Capture Budget State Snapshot`, `Check Tier Transition Needed`, `Update Budget Alert State`, `Check Alert Escalation Required`, and `Send Budget Alert Bell` (`CineSlate_Alert_Notification`).

### 3. Scheduled Call Sheet Reminder Configuration (`[ ] Pending`)
1. From **Setup -> Flows**, click **`CineSlate Shoot Day Call Sheet Reminder`** (**Draft v1**).
2. Click the **Start (`Scheduled`)** card and capture the side panel showing:
   - `Object`: `Shoot Day (Shoot_Day__c)`
   - `Schedule`: `Daily`, Start Date `2026-12-23`, Time `06:00 AM` (`14:00:00Z` PST / `19:30 IST`)
   - `Condition Requirements`: `Call_Sheet_Due_Tomorrow__c = True` AND `Call_Sheet_Reminder_Sent__c = False`
3. Capture the downstream canvas (`Get Active Assignments` `!= Cancelled / No-Show`, deduplication loop, `Send Call Sheet Bell`, `Mark Reminder Dispatched`, and fault connector).

### 4. Native Expense Approval Process (`[ ] Pending`)
1. Navigate to **Setup -> Quick Find -> `Approval Processes`**.
2. Select Manage Approval Processes For: **`Expense`** (`Expense__c`).
3. Capture the **Active Approval Processes** list showing **`CineSlate Expense Approval Process` (`Active`)**.
4. Open **`CineSlate Expense Approval Process`** and capture:
   - **Entry Criteria**, **Allowed Submitters** (`Creator`, `CineSlate_Finance_Team`, `CineSlate_Scheduler_Team`), and **Record Editability** (`Administrators ONLY`)
   - **Initial Submission Actions** (`5` Field Updates)
   - **Step 1 (`Finance or Production Admin Approval` -> Related User: `Assigned_Approver__c`)**
   - **Final Approval Actions** (`Unlock` + `Approved` + `Approved_Date__c`), **Final Rejection Actions** (`Unlock` + `Rejected`), and **Recall Actions** (`Draft`).

### 5. Email Templates & Safely Gated Workflow Rules (`[ ] Pending`)
1. Navigate to **Setup -> Quick Find -> `Classic Email Templates`**.
2. Switch **Folder** dropdown to **`CineSlate Email Templates`** and capture all `5` templates (`CineSlate_Expense_Submitted`, `CineSlate_Expense_Approved`, `CineSlate_Expense_Rejected`, `CineSlate_Budget_Alert`, `CineSlate_Call_Sheet_Reminder`). Open one template to capture subject/merge body.
3. *(Safety Proof)* Navigate to **Setup -> Quick Find -> `Workflow Rules`** and capture `Expense_Notify_On_Submitted`, `Expense_Notify_On_Approved`, `Expense_Notify_On_Rejected` shown with **`Active` unchecked (`Inactive`)**, proving outbound emails are gated safely.

### 6. Live Lightning Demo: Expense Approval, Rejection, History & Budget States (`[ ] Pending`)
*(Use only a clean isolated test `Production__c` / `Expense__c` record inside `CineSlate 360` and delete or reset after screenshotting to keep `CS_RECS=22` clean.)*
1. **Approval & History:** Open an `Expense` record on **CineSlate 360 -> Expenses**:
   - Click **Submit for Approval**, confirm `Approval Status = Submitted`, `Locked` indicator, and `Pending` row under the **Approval History** (`RelatedProcessHistoryList`) related list.
   - Approve (`Approve` + comment), capture **Approval History** showing `Approved`, actual **Actor**, and populated `Approved By` + `Approved Date` (after async sync refreshes page).
   - Repeat with a rejected expense (`Reject` + comment) showing `Rejected` status, unlocked record, and synced `Rejection Reason`.
2. **Budget Warning (`Warning`) & Critical (`Critical`) States:**
   - Open the test **Production** details panel after approving expenses to `>= 80%` (`Budget Alert Status = Warning`, `Last Budget Alert Date` stamped) and `>= 100%` (`Budget Alert Status = Critical`), plus the in-app **Notification Bell** (`CineSlate_Alert_Notification`) in the top-right header.
