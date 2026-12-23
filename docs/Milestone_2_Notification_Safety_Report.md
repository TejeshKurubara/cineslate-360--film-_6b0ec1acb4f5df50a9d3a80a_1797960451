# CineSlate 360 – Milestone 2 Notification, Email & Schedule Safety Report (Phase M2D)

> **Target Org Alias:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Org Time Zone:** `America/Los_Angeles` (Unchanged) | **Email Deliverability State:** `All email` (Untouched Global Setting)

---

## 1. Developer Edition Limits & Email Deliverability Posture
- **Org Setting Constraint:** `CineSlateDev` has global Email Deliverability set to `All email` (`Messaging.reserveSingleEmailCapacity(1)` succeeds). Because global Salesforce settings must remain unmodified, **all Phase M2D email safeguards operate at the application metadata layer**.
- **Developer Edition Email Quotas:**
  - Salesforce Developer Edition enforces strict daily outbound limits on programmatic single/API emails (typically **15 single external emails/day** to external non-user addresses via Apex/API, while internal User email alerts and workflow limits carry lower daily developer organization caps than Enterprise production orgs).
  - Sending un-gated alerts against real or bounced `.invalid` addresses during development risks hitting org daily caps and generating bounce emails.
- **How M2D Enforces Zero Real Outbound Emails:**
  1. Defined `3` native **`WorkflowAlert`** components in `force-app/main/default/workflows/Expense__c.workflow-meta.xml` (`Expense_Submitted_Alert`, `Expense_Approved_Alert`, `Expense_Rejected_Alert`) using valid recipients (`userLookup: Assigned_Approver__c` and `creator` — respecting `Expense__c`'s Master-Detail parent model which has no `OwnerId`) and M2B Classic Text templates.
  2. Bound them inside **`3` gated `WorkflowRule` definitions set to `<active>false</active>`** (`Expense_Notify_On_Submitted`, `Expense_Notify_On_Approved`, `Expense_Notify_On_Rejected`, where `Expense_Notify_On_Rejected` also waits for `NOT(ISBLANK(Rejection_Reason__c))`), instead of placing un-gated `<type>Alert</type>` directly inside the active Approval Process.
  3. **Template Validation vs Delivery Testing:** Verified syntax, merge fields, recipient rules, and rendered text/subject via `Messaging.renderStoredEmailTemplate()` inside rolled-back `@isTest` (`Limits.getEmailInvocations() = 0`). **Actual live SMTP delivery remains safely disabled (`WorkflowRules` inactive) until explicit Phase M2E / production approval.**

---

## 2. Approval Email Template Verification Matrix

| Workflow Alert | Template Integrated | Recipient Rule | Merge Fields Verified via `renderStoredEmailTemplate` | Leakage / Hardcoding Check |
| :--- | :--- | :--- | :--- | :--- |
| `Expense_Submitted_Alert` | `CineSlate_Email_Templates/CineSlate_Expense_Submitted` | `<type>userLookup</type>` (`Assigned_Approver__c`) | `Name`, `Amount__c`, `Production__c`, `Category__c`, `Description__c`, `Expense_Date__c`, `Vendor_Name__c`, `Receipt_Attached__c`, `Submitted_Date__c`, `Link` | Zero hardcoded emails/IDs; zero Crew PII (`Email_Normalized__c` absent) |
| `Expense_Approved_Alert` | `CineSlate_Email_Templates/CineSlate_Expense_Approved` | `<type>creator</type>` | `Name`, `Amount__c`, `Production__c`, `Category__c`, `Description__c`, `Approval_Status__c`, `Approved_Date__c`, `Link` | Zero hardcoded emails/IDs; safe outcome summary only |
| `Expense_Rejected_Alert` | `CineSlate_Email_Templates/CineSlate_Expense_Rejected` | `<type>creator</type>` | `Name`, `Production__c`, `Category__c`, `Description__c`, `Amount__c`, `Approval_Status__c`, `Rejection_Reason__c`, `Link` | Zero hardcoded emails/IDs; rule waits for async `Rejection_Reason__c` sync |

---

## 3. Scheduled Flow Timezone, DST & Notification Safety (`CineSlate_Shoot_Day_Call_Sheet_Reminder`)
- **Current Activation Status:** **`Draft` (`Inactive`, v1)** — recurring scheduled execution stays disabled until explicit Phase M2E / recipient-safety approval.
- **Metadata Schedule & Timezone Semantics (`America/Los_Angeles`):**
  - `frequency = Daily`, `startDate = 2026-12-23`, `startTime = 14:00:00.000Z` (stored in UTC; `CineSlate_Shoot_Day_Call_Sheet_Reminder.flow-meta.xml`).
  - **Pacific Standard Time (PST, `UTC-8`, Nov–Mar):** `14:00:00Z` = **`06:00 AM PST`** = **`19:30 IST`** same calendar day (`+13.5h` offset from LA to India).
  - **Pacific Daylight Time (PDT, `UTC-7`, Mar–Nov):** Because India Standard Time (`UTC+5:30`) does not observe Daylight Saving Time, a fixed `14:00:00Z` UTC trigger runs at **`07:00 AM PDT`** (`19:30 IST`), whereas rescheduling to `13:00:00Z` keeps local LA execution at `06:00 AM PDT` (`18:30 IST`, `+12.5h`).
  - **Calendar Rollover Implications:** `Call_Sheet_Due_Tomorrow__c` evaluates `Shoot_Date__c = TODAY() + 1` in the running context (`America/Los_Angeles`). At `06:00 AM PST` (`19:30 IST`), US Pacific `TODAY()` matches IST's current calendar date cleanly (`06:00 AM` PST to `10:29 AM` PST spans evening IST before midnight IST), making `06:00 AM` LA ideal compared to `00:00–05:00` IST mornings.
- **Safety Controls Verified:**
  1. Entry filter (`Call_Sheet_Due_Tomorrow__c = true AND Call_Sheet_Reminder_Sent__c = false`) excludes sent/draft/cancelled/non-tomorrow rows.
  2. Queries exclude `Cancelled` / `No-Show` Assignments, inactive `Crew_Member__c` (`Active__c = true`), unlinked/inactive `User` records, and deduplicate user IDs (`RemoveAll + Add`).
  3. Uses in-app `CineSlate_Alert_Notification` (`Desktop/Mobile`) — zero outbound SMTP emails.
  4. `Mark_Reminder_Dispatched` sits exclusively on `Send_Call_Sheet_Bell`'s success connector while `Capture_Reminder_Fault` handles dispatch faults cleanly. Scheduled Flow batch runtime itself remains **Deferred (Inactive `Draft`)** pending explicit activation approval.
