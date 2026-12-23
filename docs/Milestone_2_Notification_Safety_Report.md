# CineSlate 360 – Milestone 2 Notification, Email & Schedule Safety Report

> **Target Org Alias:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Org Time Zone:** `America/Los_Angeles` (Unchanged) | **Email Deliverability State:** `All email` (Untouched Global Setting)

---

## 1. Developer Edition Limits & Email Deliverability Posture
- **Org Setting Constraint:** `CineSlateDev` keeps global Email Deliverability at `All email` (`Messaging.reserveSingleEmailCapacity(1)` succeeds). All safeguards operate at the CineSlate metadata and rule-scoping layer without altering global Salesforce settings.
- **Developer Edition Email Quotas:** Developer Edition enforces daily outbound single/API and workflow email caps. Unscoped rules risk contacting demo record creators or bouncing `.invalid` addresses.
- **Isolated Authorized Live Email Test & Safe Restoration (`0AfgL00000jboYbSAI` -> `0AfgL00000jbDKZSA2`):**
  1. **Pre-Flight Check (`email_preflight_check.apex`):** Verified `AUTH_USER_EMAIL_MATCH = true` (Project Owner address equals authorized test inbox `[REDACTED-OWNER-INBOX]`), `DUE_TOMORROW_EXISTING = 0`, `EXP_PENDING_WORKITEMS = 0`.
  2. **Scoped Rule Isolation (`0AfgL00000jboYbSAI`):** Temporarily deployed `Expense__c.workflow-meta.xml` with all `3` Workflow Rules gated additionally by `CONTAINS(Description__c, "[EMAIL-TMP-AUTH]")` alongside an isolated Finance Approver (`Email = [REDACTED-OWNER-INBOX]`, `triggerUserEmail = false`, `UserPreferencesReceiveNoNotificationsAsApprover = true`). Zero unrelated users, demo record creators, teammates, third parties, or `.invalid` addresses could receive mail.
  3. **Verified Execution & Limitations:**
     - `EXP-00010` (`$250`): Submitted and Approved (`HasApprovedBy = true`, `AssignedEqualsApprovedBy = false`, `ApprovedDate = 2026-12-23 13:26:11`).
     - `EXP-00011` (`$300`): Submitted and Rejected; async `CineSlate_Expense_Approval_Sync` populated `Rejection_Reason__c = "EMAIL-TMP Missing vendor GST receipt detail"`, satisfying `Expense_Notify_On_Rejected`.
     - Salesforce Workflow Email Alerts dispatch directly through Salesforce MTA without writing `EmailMessage` objects (`TODAY_EMAIL_MESSAGE_COUNT = 0`). **Therefore, while Salesforce rule criteria (`Active=True`), templates, recipients, and approval state transitions were verified live, external arrival in `[REDACTED-OWNER-INBOX]` requires manual Gmail confirmation.**
  4. **Restore & Purge (`0AfgL00000jbDKZSA2`):** Restored `force-app/main/default/workflows/Expense__c.workflow-meta.xml` to `<active>false</active>` (verified `Active=False` across all `3` rules via Tooling check), deleted/purged all `EMAIL-TMP` records (`REMAINING_EMAIL_* = 0`), and deactivated temporary test users (`REMAINING_TMP_* = 0`, `STD_PLATFORM_USED = 0`).

---

## 2. Approval Email Template Verification Matrix

| Workflow Alert | Template Integrated | Recipient Rule | Merge Fields Verified via `renderStoredEmailTemplate` | Leakage / Hardcoding Check |
| :--- | :--- | :--- | :--- | :--- |
| `Expense_Submitted_Alert` | `CineSlate_Email_Templates/CineSlate_Expense_Submitted` | `<type>userLookup</type>` (`Assigned_Approver__c`) | `Name`, `Amount__c`, `Production__c`, `Category__c`, `Description__c`, `Expense_Date__c`, `Vendor_Name__c`, `Receipt_Attached__c`, `Submitted_Date__c`, `Link` | Zero hardcoded emails/IDs; zero Crew PII (`Email_Normalized__c` absent) |
| `Expense_Approved_Alert` | `CineSlate_Email_Templates/CineSlate_Expense_Approved` | `<type>creator</type>` | `Name`, `Amount__c`, `Production__c`, `Category__c`, `Description__c`, `Approval_Status__c`, `Approved_Date__c`, `Link` | Zero hardcoded emails/IDs; safe outcome summary only |
| `Expense_Rejected_Alert` | `CineSlate_Email_Templates/CineSlate_Expense_Rejected` | `<type>creator</type>` | `Name`, `Production__c`, `Category__c`, `Description__c`, `Amount__c`, `Approval_Status__c`, `Rejection_Reason__c`, `Link` | Zero hardcoded emails/IDs; rule waits for async `Rejection_Reason__c` sync |

---

## 3. Scheduled Flow Timezone, DST, Idempotency & Permanent Activation (`CineSlate_Shoot_Day_Call_Sheet_Reminder`)
- **Current Live Org Status (`0AfgL00000jc8DxSAI`):** **`Active` (`VersionNumber = 5`, `IsActive = true`)** with a single `CronTrigger` (`CineSlate_Shoot_Day_Call_Sheet_Reminder-5`, `totalSize = 1`):
  - `PreviousFireTime`: `2026-12-23T14:00:33.653+0000` (`TimesTriggered = 1`, `0` demo Shoot Days matched/updated)
  - **`NextFireTime`:** **`2026-12-24T14:00:00.000+0000`** (`State = WAITING`)
- **Metadata Schedule & Org-TZ Semantics (`America/Los_Angeles`):**
  - `frequency = Daily`, `startDate = 2026-12-23`, **`startTime = 06:00:00.000Z`** (`06:00 AM` LA Org TZ).
  - **Pacific Standard Time (PST, `UTC-8`, Nov–Mar):** **`06:00 AM PST`** = **`14:00:00 UTC`** = **`19:30 IST`** same calendar day.
  - **Pacific Daylight Time (PDT, `UTC-7`, Mar–Nov):** **`06:00 AM PDT`** = **`13:00:00 UTC`** = **`18:30 IST`**.
- **2-Pass Idempotency Runtime Proof (`0AfgL00000jc3RBSAY` & `0AfgL00000jc5CrSAI`):**
  - **Pass 1 (`2026-12-23T13:51:10.471+0000`):** Dispatched bell alert only to isolated synthetic user; stamped `SCHED-TMP Tomorrow Unsent` (`Call_Sheet_Reminder_Sent__c = true`, `Call_Sheet_Reminder_Sent_At__c = 2026-12-23T13:51:12.000+0000`, `Call_Sheet_Due_Tomorrow__c -> false`); skipped `SCHED-TMP Tomorrow Already Sent` (`Sent_At = null`) and all `3` real demo Shoot Days.
  - **Pass 2 (`2026-12-23T13:54:13.671+0000`):** Confirmed `SCHED-TMP Tomorrow Unsent` kept exact `2026-12-23T13:51:12.000+0000` timestamp (`0` duplicate fires or updates).
  - Purged all `SCHED-TMP` records and temporary user cleanly (`REMAINING_SCHED_* = 0`, `TEMP_ACTIVE_USERS = 0`).
- **Safety Controls Verified:**
  1. Entry filter (`Call_Sheet_Due_Tomorrow__c = true AND Call_Sheet_Reminder_Sent__c = false`) excludes already-sent/non-tomorrow rows.
  2. Queries exclude `Cancelled` / `No-Show` Assignments, inactive `Crew_Member__c` (`Active__c = true`), inactive/unlinked Users, and deduplicate user IDs (`RemoveAll + Add`).
  3. Sends in-app `CineSlate_Alert_Notification` (`Desktop/Mobile`) only — zero outbound SMTP emails.
  4. `Mark_Reminder_Dispatched` executes exclusively on `Send_Call_Sheet_Bell`'s success path while `Capture_Reminder_Fault` isolates notification faults.
