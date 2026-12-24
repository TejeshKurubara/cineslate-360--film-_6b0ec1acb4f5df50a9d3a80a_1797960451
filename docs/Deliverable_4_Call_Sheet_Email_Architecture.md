# CineSlate 360 — Deliverable #4: Call-Sheet Email Automation Architecture

**Branch:** `feat/call-sheet-email-automation` (branched from `origin/main` commit `6dbd571`)  
**Target Org:** `CineSlateDev` (API `68.0` / Winter '27, Org Timezone `America/Los_Angeles`)  
**Deployment Status:** Additive fields, permission sets, layout, `CallSheetBccSender`, `CallSheetEmailDispatcher`, and all **three** Record-Triggered Flows deployed and **permanently activated** in sequence (`0AfgL00000jnmUdSAI`, `0AfgL00000joCIbSAM`, `0AfgL00000joCSHSA2`). Zero pending interviews (`FlowInterview = 0`); full metadata validation `276/276` (`0AfgL00000joDBRSA2`).

---

## 1. Live Platform Limits & API Verification (API v68.0)

Before authoring Flow metadata, `/services/data/v68.0/actions/standard/emailSimple`, `Messaging.SingleEmailMessage`, and `sf org list limits` were verified against `CineSlateDev`:

| Platform Constraint / Capability | Verified Live Behavior on `CineSlateDev` | Architectural Consequence |
| :--- | :--- | :--- |
| **Standard `emailSimple` BCC-only limitation** | Returns *"Zero Recipients For Email Action"* if `emailAddresses`/`recipientId` are omitted even when `bccRecipientAddressCollection` (`maxOccurs: 150`) is populated. | Replaced with invocable **`CallSheetBccSender.cls`** calling `Messaging.SingleEmailMessage.setBccAddresses(...)` so zero `To`/`CC` recipients are required or exposed. |
| **Apex `SingleEmailMessage` BCC chunk cap** | `setBccAddresses(...)` enforces a **`25`-BCC-recipient max per message object**. | Both `CallSheetBccSender` and `CineSlate_Shoot_Day_Call_Sheet_Email` chunk recipients into batches of **`<= 25`**. |
| **`emailSimple` `emailTemplateId` constraint** | Requires `recipientId` (`Lead`, `Contact`, or `PersonAccount`) | Because CineSlate crew members reside on custom object `Crew_Member__c`, `ttCallSheetBody` + `fxCallSheetSubject` mirror [CineSlate_Call_Sheet_Reminder.email](../force-app/main/default/email/CineSlate_Email_Templates/CineSlate_Call_Sheet_Reminder.email) directly. |
| **Developer Edition `SingleEmail` quota** | `15` per 24 hours (`DailyWorkflowEmails`: `8040/8040`; `MassEmail`: `10/10`) | Batching keeps invocation overhead minimal; production fleets require Enterprise/Production limits. |
| **Apex/Flow transaction email invocation cap** | `Limits.getLimitEmailInvocations() = 10` | Multi-chunk `Messaging.sendEmail(...)` sends fit multiple BCC messages inside one invocation. |
| **Scheduled Path queue capacity** | `ScheduledPathRunLimit`: `250,000` | Supports queueing future scheduled Shoot Days cleanly. |

---

## 2. Additive Schema & Security (`Shoot_Day__c`)

Four dedicated email tracking fields were added to `Shoot_Day__c` so the existing daily `06:00 AM` Bell Reminder Flow (`CineSlate_Shoot_Day_Call_Sheet_Reminder` v5, tracking `Call_Sheet_Reminder_Sent__c` / `Call_Sheet_Reminder_Sent_At__c`) continues operating cleanly without state collisions:

| Field API Name | Label | Type | Default / History | Permission Set FLS |
| :--- | :--- | :--- | :--- | :--- |
| `Call_Sheet_Email_Sent__c` | Call Sheet Email Sent | Checkbox | `false`; `trackHistory=true` | Admin/Finance/Scheduler: **Read-Only**; Crew Read Only: **Hidden** |
| `Call_Sheet_Email_Sent_At__c` | Call Sheet Email Sent At | DateTime | `null`; `trackHistory=true` | Admin/Finance/Scheduler: **Read-Only**; Crew Read Only: **Hidden** |
| `Call_Sheet_Email_Recipient_Count__c` | Call Sheet Email Recipient Count | Number(4, 0) | `0` | Admin/Finance/Scheduler: **Read-Only**; Crew Read Only: **Hidden** |
| `Call_Sheet_Email_Status__c` | Call Sheet Email Status | Text(255) | `null`; `trackHistory=true` | Admin/Finance/Scheduler: **Read-Only**; Crew Read Only: **Hidden** |

- All four fields are exposed read-only in [Shoot_Day__c-Shoot Day Layout.layout-meta.xml](../force-app/main/default/layouts/Shoot_Day__c-Shoot Day Layout.layout-meta.xml) under **Calculations & Summaries**.
- Record-Triggered Flows run in system context when updating the triggering `Shoot_Day__c`, preventing manual UI tampering while allowing automated tracking updates.

---

## 3. Record-Triggered Flows (Deployed in `Draft`)

### Flow 1 — `CineSlate_Call_Sheet_Email_Prep` (`RecordBeforeSave`, `CreateAndUpdate` on `Shoot_Day__c`)
- **Preserves** existing active [CineSlate_Shoot_Day_Prep.flow-meta.xml](../force-app/main/default/flows/CineSlate_Shoot_Day_Prep.flow-meta.xml) (Bell state reset) without modifying it.
- Evaluates three clean before-save branches:
  1. `Rescheduled_Or_Updated_Future_Shoot`: When an already-emailed (`Call_Sheet_Email_Sent__c = true`) future `Scheduled` shoot changes `Shoot_Date__c`, `Start_Time__c`, `End_Time__c`, `Primary_Location__c`, or transitions back into `Status__c = Scheduled`, resets `Call_Sheet_Email_Sent__c = false`, clears `Call_Sheet_Email_Sent_At__c`, resets `Call_Sheet_Email_Recipient_Count__c = 0`, and sets `Call_Sheet_Email_Status__c = 'Rescheduled / Details Updated - Requeued'`.
  2. `Moved_Away_From_Scheduled`: When an unsent Shoot Day leaves `Scheduled` (e.g., `Cancelled`, `Postponed`, `Draft`), marks `Call_Sheet_Email_Status__c = 'Cancelled / Unscheduled'`.
  3. `Entered_Scheduled_Queue`: Initializes `Call_Sheet_Email_Status__c = 'Queued (24h Before Start)'` when a Shoot Day enters `Scheduled` with a future `Start_Time__c` (including future schedule updates that clear an earlier `Skipped`/`Cancelled` state).

### Flow 2 — `CineSlate_Shoot_Day_Call_Sheet_Email` (`RecordAfterSave`, `CreateAndUpdate` on `Shoot_Day__c`)
- **Entry Filter (`doesRequireRecordChangedToMeetCriteria = true`):** `Status__c = Scheduled` AND `Call_Sheet_Email_Sent__c = false` AND `Start_Time__c != null`. Does **not** fire on existing unchanged records upon activation, and cancels pending Scheduled Path interviews automatically if `Status__c` leaves `Scheduled` before `T-24h`.
- **Scheduled Path:** `Send_Call_Sheet_Email_24h_Before` — `offsetNumber = -24`, `offsetUnit = Hours`, `timeSource = RecordField`, `recordField = Start_Time__c`.
- **Dispatch-Time Pipeline (when Scheduled Path fires):**
  1. **Live Re-Query:** Re-queries current `Shoot_Day__c`, parent `Production__c`, and `Location__c` (if `Primary_Location__c != null`). Re-checks `Status__c = 'Scheduled'`, `Call_Sheet_Email_Sent__c = false`, and `Start_Time__c > NOW()` so stale/cancelled/past shoots abort cleanly.
  2. **Partial Failure Recovery Ledger:** If `Call_Sheet_Email_Status__c` starts with `Partial`, loads the most recent `Task` (`WhatId = Shoot_Day__c.Id`, `Subject = 'CineSlate Call Sheet Email Ledger'`) containing semicolon-delimited `;email;` tokens for already-sent batches.
  3. **Eligible Assignment & Crew Filtering:** Queries `Assignment__c` for `Shoot_Day__c` with `Status__c NOT IN ('Cancelled', 'No-Show')` and `Crew_Member__c != null`; collects unique Crew IDs; queries `Crew_Member__c` with `Active__c = true` and `Email__c != null`.
  4. **Normalization, Safety Exclusion & Case-Insensitive Deduplication:** Copies loop fields into explicit Flow variables, resolves `Email_Normalized__c` (falling back to `Email__c`), applies `LOWER(TRIM(...))`, skips blank, malformed, `.invalid`/`.example` synthetic addresses, and ledger-covered `;email;` tokens; uses `RemoveAll` + `Add` on `colRecipientEmails` to guarantee uniqueness.
  5. **Privacy-Preserving BCC Dispatch (`CallSheetBccSender`, `25` BCC/message):** Accumulates up to `25` addresses into `colBatchToSend` and invokes `CallSheetBccSender` (`Messaging.SingleEmailMessage.setBccAddresses(...)`, `setSaveAsActivity(false)`). Zero `To`/`CC` addresses are set or exposed.
  6. **Audit & Fault Handling:**
     - On full batch success, persists or updates `Task` (`Subject = 'CineSlate Call Sheet Email Ledger'`) with `varSentLedger` **before** stamping `Call_Sheet_Email_Sent__c = true`, `Call_Sheet_Email_Sent_At__c = $Flow.CurrentDateTime`, `Call_Sheet_Email_Recipient_Count__c = fxTotalDeliveredCount`, and `Call_Sheet_Email_Status__c = 'Sent (N crew recipients via BCC)'`.
     - On partial batch fault (`varDispatchedCount > 0`), persists the ledger `Task` and sets `Call_Sheet_Email_Sent__c = false`, `Call_Sheet_Email_Status__c = 'Partial Dispatch (...)'`.
     - On Batch 1 fault (`varDispatchedCount == 0`), sets `Call_Sheet_Email_Sent__c = false` and `Call_Sheet_Email_Status__c = LEFT('Failed: ' & FaultMessage, 255)`.

### Flow 3 — `CineSlate_Assignment_Late_Call_Sheet_Email` (`RecordAfterSave`, `CreateAndUpdate` on `Assignment__c`)
- **Purpose:** Addresses crew assigned **after** the initial `-24h` call-sheet email already dispatched (`Call_Sheet_Email_Sent__c = true` on an upcoming `Scheduled` `Shoot_Day__c`).
- **Execution:** Delegates to bulk-safe invocable **`CallSheetEmailDispatcher.cls`**, which reads the Shoot Day's `CineSlate Call Sheet Email Ledger` `Task`, skips previously notified recipients and split-shift duplicates, excludes `Cancelled`/`No-Show`/inactive/`.invalid`/`.example` entries, dispatches BCC-only delta emails (`<= 25` per message), appends sent tokens to the ledger, and leaves Milestone 3 `AssignmentTrigger` validation completely untouched.

---

## 4. Lifecycle Edge Cases & Boundaries

| Scenario | Behavior |
| :--- | :--- |
| **Shoot Cancelled / Postponed before `T-24h`** | Entry criteria become false (`Status__c != Scheduled`), dropping the queued Scheduled Path interview automatically; Prep Flow sets `Cancelled / Unscheduled`; live re-query also aborts if a race occurs. |
| **Shoot Rescheduled (`Shoot_Date__c`, `Start_Time__c`, `End_Time__c`, `Primary_Location__c`)** | Before `T-24h`, Scheduled Path recalculates from updated `Start_Time__c`. After prior email dispatch (`Call_Sheet_Email_Sent__c = true`), future reschedule/location update resets `Call_Sheet_Email_Sent__c = false`, clears `Call_Sheet_Email_Sent_At__c` and `Call_Sheet_Email_Recipient_Count__c`, and sets `Rescheduled / Details Updated - Requeued`. |
| **Late Crew Assignment (`>= 24h` before shoot)** | Picked up automatically when the Scheduled Path re-queries `Assignment__c` and `Crew_Member__c` at `T-24h`. |
| **Late Crew Assignment (`< 24h` before shoot / after email dispatch)** | Handled by `CineSlate_Assignment_Late_Call_Sheet_Email` -> `CallSheetEmailDispatcher` (currently **`Draft`**), notifying **only** newly eligible crew absent from the ledger `Task` without resending to previously notified crew. |
| **Deleted Demo / Legacy Past Shoot Day** | Existing demo row `CS360-TEST Day 02 - Pier Overnight` (`Status__c = Scheduled`, `Start_Time__c` in the past) will not trigger upon activation (`doesRequireRecordChangedToMeetCriteria = true`) and is blocked by `fxIsFutureShootStart` even if edited. |
| **Preserved Components** | Active Bell Flow v5 (`CineSlate_Shoot_Day_Call_Sheet_Reminder`), active `CineSlate_Shoot_Day_Prep`, draft `CineSlate_Assignment_Clash_Prevention`, inactive Expense workflow email rules, all `22` demo records, M3 Apex, M4 LWCs/dashboards, and `Train Booking` (`2` Trains, `1` Passenger, `0` Bookings) remain completely untouched. |
