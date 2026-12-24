# CineSlate 360 — Deliverable #4: Phase C Controlled Live Test Report

**Feature Branch:** `feat/call-sheet-email-automation` (based on `origin/main` commit `6dbd571`)  
**Target Org:** `CineSlateDev` (API `68.0` / Winter '27, Org Timezone `America/Los_Angeles`)  
**Authorized Recipient:** `[REDACTED-OWNER-INBOX]` *(Project Owner inbox; redacted for public repository hygiene)*  
**Emails Authorized / Dispatched:** **1 / 1** *(no additional outbound emails authorized or sent)*  
**Inbox Receipt Confirmation:** **CONFIRMED** — Project Owner explicitly confirmed arrival of the controlled call-sheet email in Gmail.

---

## 1. Phase B Baseline Verification (Pre-Activation)
Before any Phase C modification or activation:
- Full metadata validation (`0AfgL00000jlnmXSAQ`): `271/271` Succeeded, `0` errors.
- Scoped additive deploy (`0AfgL00000jlonRSAQ`): `11/11` Succeeded, `0` errors (`4` `Shoot_Day__c` fields, `4` Permission Sets, `Shoot Day Layout`, `2` `Draft` Flows).
- Phase B + M2 dry-run suite (`0AfgL00000jlzxNSAQ`): `13/13` Passed.
- Local Apex regression (`707gL00001oPH6F`): `25/25` Passed, `96%` org-wide coverage.
- Preserved: `CineSlate_Shoot_Day_Call_Sheet_Reminder` v5 (`Active`, `CronTrigger` waiting), all `22` original demo rows, and `Train Booking` (`Train__c=2`, `Passenger__c=1`, `Booking__c=0`).

---

## 2. Technical Corrections Applied Prior to Live Dispatch

| Correction | Reason | Metadata / Deployment ID |
| :--- | :--- | :--- |
| **Unique Email Deduplication Design** | `Crew_Member__c.Email_Normalized__c` enforces `unique=true` (`caseSensitive=false`). Duplicate-recipient testing used **one** active `Crew_Member__c` assigned to **two valid back-to-back shifts** (`ASN-00104` AM, `ASN-00105` PM) rather than violating uniqueness or M3 clash rules. | Verified against live schema & `AssignmentTrigger` |
| **BCC-Only Sender (`CallSheetBccSender`)** | Standard Flow `emailSimple` throws *"Zero Recipients For Email Action"* if `emailAddresses`/`recipientId` are omitted and only BCC is populated. Implemented `CallSheetBccSender.cls` using `Messaging.SingleEmailMessage.setBccAddresses(...)` chunked at `25` BCC per message (zero exposed `To`/`CC` addresses). | `0AfgL00000jmN6rSAE` (`CallSheetBccSender`: `98%` coverage) |
| **Late Crew Assignment Mechanism** | Implemented bulk-safe invocable `CallSheetEmailDispatcher.cls` + After-Save `Assignment__c` Flow `CineSlate_Assignment_Late_Call_Sheet_Email` (**`Draft`**). Targets only upcoming `Scheduled` Shoot Days with `Call_Sheet_Email_Sent__c = true`, skips ledger-covered crew, excludes `Cancelled`/`No-Show`/inactive/`.invalid`/`.example`. | `0AfgL00000jmN6rSAE` (`CallSheetEmailDispatcher`: `92.73%` coverage) |
| **Flow Formula & Ledger Hardening** | First `-24h` dry run (`09:25:13Z`) skipped cleanly due to nested Flow formula evaluation over empty ledger variables. Refactored `CineSlate_Shoot_Day_Call_Sheet_Email` (`v2`) to assign loop values to Flow variables, evaluate eligibility with explicit Decision checks, persist `CineSlate Call Sheet Email Ledger` `Task` on full success, and enforce a temporary single-address allowlist during the controlled test. | `0AfgL00000jmPv4SAE` |

---

## 3. Genuine `-24 Hours` Scheduled-Path Dispatch Evidence

- **Temporary Test Records (`CS-EMAIL-TMP` Prefix — subsequently purged):**
  - `Production__c`: `CS-EMAIL-TMP Controlled Verification Production` (`a08gL00001IHMZ7QAP`)
  - `Location__c`: `CS-EMAIL-TMP Soundstage One` (`a07gL00001oRJo5QAG`)
  - `Shoot_Day__c`: `CS-EMAIL-TMP Controlled Shoot Day` (`a09gL00000qkmenQAA`), `Start_Time__c = 2026-12-25T09:33:47Z` (`-24h` trigger window: `2026-12-24T09:33:47Z`)
  - `Crew_Member__c`: 1 active authorized (`[REDACTED-OWNER-INBOX]`, padded/mixed case normalized to lowercase), 1 inactive `.invalid` control, 1 active `.invalid` control on a `Cancelled` assignment
  - `Assignment__c`: `ASN-00104` (AM `Confirmed`), `ASN-00105` (PM `Confirmed`), `ASN-00106` (inactive control `Confirmed`), `ASN-00107` (`Cancelled` control)
- **Timeline of Live Execution (`Shoot_Day__History`):**
  1. `2026-12-24T09:28:47Z`: `Status__c` updated `Draft -> Scheduled`; `CineSlate_Call_Sheet_Email_Prep` stamped `Call_Sheet_Email_Status__c = 'Queued (24h Before Start)'`.
  2. `2026-12-24T09:34:50Z` *(~63s after `-24h` target)*: Genuine Salesforce Scheduled Path fired and recorded:
     - `Call_Sheet_Email_Sent__c`: **`true`**
     - `Call_Sheet_Email_Sent_At__c`: **`2026-12-24T09:34:50.000+0000`**
     - `Call_Sheet_Email_Recipient_Count__c`: **`1`** *(deduplicated across 2 valid shifts; excluded inactive + cancelled)*
     - `Call_Sheet_Email_Status__c`: **`Sent (1 crew recipients via BCC)`**
     - Dispatch Ledger `Task`: **`00TgL00000HQkevUAD`** (`Subject = 'CineSlate Call Sheet Email Ledger'`, `Status = 'Completed'`, `Description = ';[REDACTED-OWNER-INBOX];'`)
  3. **`FlowInterview` Queue After Execution:** `0` pending interviews.
  4. **Org Quota Nuance:** `OrgLimits.SingleEmail` reported `used=0, limit=15` (`15/15` remaining) both before and after dispatch, and `EmailMessage` logged `0` rows (`setSaveAsActivity(false)`). **External arrival was confirmed manually by the Project Owner in Gmail** (not inferred solely from quota or `SendEmailResult`).

### Project Owner Gmail Confirmation
- **Status:** **Confirmed Received** (2026-12-24).
- **Verified Subject (during controlled test):** `[CONTROLLED TEST] CineSlate 360 Call Sheet: CS-EMAIL-TMP Controlled Shoot Day on 2026-12-25`.
- **Content Included:** CineSlate 360 call-sheet heading, Production name, Shoot Day/Day #, Shoot Date, Call Time & Expected End Time (`America/Los_Angeles`), Shoot Location, Unit Type, Scenes, Weather Backup Plan, Shoot Instructions, controlled-test notice, and Salesforce record link.
- **Privacy:** BCC-only (`0` exposed `To`/`CC` recipients).

---

## 4. Non-Dispatch Section 2 Verification (Zero Extra Emails)
Before touching test records, the authorized `Crew_Member__c` email was overwritten with `cs-email-tmp.nondispatch@cineslate-test.invalid`:
- **Reschedule Reset & Requeue:** Forwarded `CS-EMAIL-TMP Controlled Shoot Day` by `+72h` -> verified `Call_Sheet_Email_Sent__c = false`, `Call_Sheet_Email_Sent_At__c = null`, `Call_Sheet_Email_Recipient_Count__c = 0`, `Call_Sheet_Email_Status__c = 'Rescheduled / Details Updated - Requeued'` (`RESCHEDULE_CHECK_OK`).
- **Cancellation Invalidation:** Transitioned `Status__c = 'Cancelled'` -> verified `Call_Sheet_Email_Status__c = 'Cancelled / Unscheduled'` (`CANCEL_CHECK_OK`).
- **Bell Reminder Coexistence (Savepoint Rollback):** Verified active `Shoot_Day_Prep` reset `Call_Sheet_Reminder_Sent__c = false` / `Call_Sheet_Reminder_Sent_At__c = null` while `CineSlate_Call_Sheet_Email_Prep` set `Queued (24h Before Start)` (`BELL_COEXIST_OK`).
- **Late Assignment + Exclusions Dry-Run (Savepoint Rollback, `emailInvocations=0`):** Verified `CallSheetEmailDispatcher.dispatchLateCallSheets` with `dryRunOnly = true` skipped prior ledger recipient, identified only `late.addition@testfilm.org` across 2 split shifts, and excluded inactive, `No-Show`, `Cancelled`, and `.invalid` records (`LATE_DRYRUN_OK`).

---

## 5. Deactivation, Sanitization & Cleanup Evidence
1. **Deactivated Temporary Flows First:** Tooling API `FlowDefinition` deactivated both `CineSlate_Call_Sheet_Email_Prep` and `CineSlate_Shoot_Day_Call_Sheet_Email` (`IsActive = false`, `ActiveVersionId = null`). `CineSlate_Assignment_Late_Call_Sheet_Email` remained `IsActive = false`.
2. **Sanitized Metadata (`0AfgL00000jnEPiSAM`):** Removed the hardcoded test allowlist condition and `[CONTROLLED TEST]` subject/body notices from `CineSlate_Shoot_Day_Call_Sheet_Email.flow-meta.xml` and deployed as **`Draft`** (`301gL00002PiAAtQAN`).
3. **Purged Temporary Records:** Deleted and emptied from recycle bin (`PURGE_COUNTS prods=0 locs=0 crew=0 sds=0 asns=0 tasks=0`).
4. **Pending Interviews:** `FlowInterview = 0`.
5. **Preserved Org Data:** All `22` original CineSlate demo rows (`Production__c=2`, `Location__c=2`, `Crew_Member__c=3`, `Shoot_Day__c=3`, `Assignment__c=5`, `Expense__c=5`, `Location_Booking__c=2`) and `Train Booking` (`Train__c=2`, `Passenger__c=1`, `Booking__c=0`, `Passenger_Registration_Flow Active=true`) untouched.
