# CineSlate 360 — Deliverable #4 Verification & Controlled Live Test Plan

**Branch:** `feat/call-sheet-email-automation`  
**Phase C & D Status:** **COMPLETED, ACTIVATED & OWNER-CONFIRMED** (`1` authorized Gmail email received; `CS-EMAIL-TMP` purged; all `3` email Flows permanently **`Active`**)  
**Target Org:** `CineSlateDev` (API `68.0`, Dev Edition)

---

## 1. Final Deployment & Verification Summary

| Check | Command / Job ID | Scope & Actual Result | Notes |
| :--- | :--- | :--- | :--- |
| **Full Project Dry-Run (Post-Activation)** | `sf project deploy start --dry-run --source-dir force-app/main/default` (`0AfgL00000joDBRSA2`) | **`Succeeded` (`276/276`, `0` errors)** | Full metadata check after Phase D activation. |
| **Sequential Permanent Flow Activation** | `0AfgL00000jnmUdSAI` → `0AfgL00000joCIbSAM` → `0AfgL00000joCSHSA2` | **`Succeeded` (`3/3 Active`, `0` errors)** | `Prep` (`301gL00002PijWfQAJ`), `Email24h` (`301gL00002PijoPQAR`), `LateAssignment` (`301gL00002Pik1JQAR`). |
| **M2 + Deliverable #4 Verification Suites** | `sf project deploy start --dry-run` (`0AfgL00000joDo9SAE`) | **`13/13` Passed (`0` errors)** | `3/3` `CineSlate_CallSheetEmail_VerifyTest` (asserting all 3 active) + `10/10` M2 suites. |
| **Org-Wide M3 + M4 + Deliv #4 Regression (`RunLocalTests`)** | `sf apex run test --test-level RunLocalTests --code-coverage` (`707gL00001oUaxs`) | **`29/29` Passed (`0` failing, `96%` coverage)** | `888/923` lines covered; see [Deliverable_4_Final_Verification_Report.md](./Deliverable_4_Final_Verification_Report.md). |
| **M4 LWC Jest Check** | Local CLI check | **Not Run (`0` test files exist)** | No `package-lock.json`, `node_modules`, or `*.test.js` files under `force-app/main/default/lwc`. |
| **Controlled Live Scheduled-Path Email Test** | `a09gL00000qkmenQAA` (`2026-12-24T09:34:50Z`) | **Delivered & Confirmed in Gmail** | Dispatched `1` BCC email to `[REDACTED-OWNER-INBOX]`; Owner confirmed Gmail receipt; ledger Task `00TgL00000HQkevUAD` verified. |
| **Email Quota & Pending Queue Audit** | `sf org list limits` + SOQL | **`SingleEmail: 15/15`; `FlowInterview: 0`** | Clean post-cleanup state; `CS-EMAIL-TMP` purged (`0` remaining). |
| **Data & Train Booking Preservation** | Live SOQL counts | **All `22` Demo rows + Train Booking intact** | `Production__c=2, Location__c=2, Crew_Member__c=3, Shoot_Day__c=3, Assignment__c=5, Expense__c=5, Location_Booking__c=2`; `Train__c=2, Passenger__c=1, Booking__c=0`; `Passenger_Registration_Flow Active=true`. |

### Execution Notes
- Full Phase C execution timeline and non-dispatch Section 2 results are documented in [Deliverable_4_Phase_C_Live_Test_Report.md](./Deliverable_4_Phase_C_Live_Test_Report.md).
- Production activation remains gated on separate owner approval; do not represent the three `Draft` email Flows as live in production until activated.

---

## 2. Phase C — Controlled Live Email Test Plan (Awaiting Explicit Inbox Approval)

> **Gate:** **STOPPED before Flow activation and live email dispatch.** Provide the single approved recipient email address (e.g., owner test Gmail) and explicit approval before executing Phase C.

### Pre-Flight Safety Checks
1. Confirm approved test inbox from the user (single real address only; zero `.invalid` recipients sent to existing synthetic `.invalid` demo crew, which are already excluded by `fxIsEligibleAddress`).
2. Keep global **Setup -> Deliverability** unchanged.

### Step-by-Step Controlled Test Protocol
1. **Isolate Synthetic Test Records (`[CS-EMAIL-TMP]` Prefix):**
   - Create `Production__c` (`CS-EMAIL-TMP Prod`), valid window `TODAY .. TODAY + 5`.
   - Create `Location__c` (`CS-EMAIL-TMP Stage A`).
   - Create **3 synthetic `Crew_Member__c` records**:
     - `CS-EMAIL-TMP Active Approved`: `Active__c = true`, `Email__c = '<APPROVED-RECIPIENT-INBOX>'` (mixed case + trailing space to confirm normalization).
     - `CS-EMAIL-TMP Duplicate Inbox`: `Active__c = true`, `Email__c = '<APPROVED-RECIPIENT-INBOX>'` (verifies deduplication sends `1` email, not `2`).
     - `CS-EMAIL-TMP Inactive / Control`: `Active__c = false`, `Email__c = 'inactive.control@cineslate-test.invalid'` (verifies exclusion).
   - Create `Shoot_Day__c` (`CS-EMAIL-TMP Live Call Sheet`, `Status__c = 'Draft'`) with **`Start_Time__c`** set so `Start_Time__c - 24h` is roughly **2–3 minutes in the future** (e.g., `Start_Time__c = NOW() + 24h 03m`) to execute the **real `-24 Hours` Scheduled Path** genuinely in Salesforce Time-Based Workflow!
   - Create `Assignment__c` rows linking all 3 Crew Members (`Confirmed` for Active Approved + Inactive; **`Cancelled`** on a 4th control crew if added, verifying cancelled exclusion).
2. **Temporarily Activate Both Deliverable #4 Flows (`CineSlate_Call_Sheet_Email_Prep` + `CineSlate_Shoot_Day_Call_Sheet_Email`)** after verifying no other `Draft` or past demo Shoot Days are modified:
   - Transition `[CS-EMAIL-TMP Live Call Sheet].Status__c` from `Draft` -> `Scheduled`.
   - Verify `CineSlate_Call_Sheet_Email_Prep` sets `Call_Sheet_Email_Status__c = 'Queued (24h Before Start)'`.
   - Query **`FlowInterview`** / monitor **Setup -> Time-Based Workflow** to capture the queued `-24h` Scheduled Path interview ID & scheduled timestamp.
3. **Verify Genuine `-24h` Scheduled Path Execution & Dispatch:**
   - Wait for the queued `T-24h` fire time (plus bounded 60-second polling up to ~5 minutes for Salesforce batch dequeue).
   - Verify:
     - `Call_Sheet_Email_Sent__c = true`, `Call_Sheet_Email_Sent_At__c != null`.
     - `Call_Sheet_Email_Recipient_Count__c = 1` (proving deduplication + inactive/cancelled exclusion).
     - `Call_Sheet_Email_Status__c = 'Sent (1 crew recipients via BCC)'`.
     - `SingleEmail` org limit decrements by exactly `1` (from `15` to `14`).
   - Request **manual recipient confirmation** from the approved Gmail inbox (subject, Shoot Day details, Production, Location, Start/End window, Salesforce link, BCC privacy — recipient addresses hidden).
4. **Verify Negative Cancellation & Reschedule Requeue Paths:**
   - **Reschedule check:** Update `CS-EMAIL-TMP Live Call Sheet.Start_Time__c` forward by 1 day -> confirm `CineSlate_Call_Sheet_Email_Prep` resets `Call_Sheet_Email_Sent__c = false`, `Call_Sheet_Email_Status__c = 'Rescheduled / Details Updated - Requeued'`, and queues a new `FlowInterview`.
   - **Cancellation check:** Change `Status__c = 'Cancelled'` -> confirm Prep Flow marks `Call_Sheet_Email_Status__c = 'Cancelled / Unscheduled'` and Salesforce drops the queued `FlowInterview` (`COUNT(FlowInterview) = 0`) without dispatching a second email!
5. **Cleanup & State Decision:**
   - Delete all `[CS-EMAIL-TMP]` `Assignment__c`, `Shoot_Day__c`, `Crew_Member__c`, `Location__c`, and `Production__c` records (`0` leftover test rows).
   - Confirm whether both Deliverable #4 Flows should remain **`Active`** (recommended for production SkillWallet Deliverable #4 demonstration once validated) or revert to **`Draft`**.
   - Re-verify `22` original demo rows and `Train Booking` untouched.
