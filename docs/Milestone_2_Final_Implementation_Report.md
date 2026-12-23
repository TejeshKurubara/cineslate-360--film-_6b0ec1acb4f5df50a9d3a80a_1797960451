# CineSlate 360 – Milestone 2 Final Implementation Report (`Phases M2A–M2E`)

> **Owner:** Tejesh Kurubara | **Target Org:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Branch:** `milestone-2`  
> **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`

---

## 1. End-to-End Implementation & Deployment Summary
Milestone 2 extended the verified Milestone 1 schema with supporting automation fields, in-app and email notification assets, `7` native Salesforce Flows, `1` active native Expense Approval Process, `10` Workflow Field Updates, `3` Workflow Email Alerts (with `3` safely gated inactive Workflow Rules), preserved rolled-back Apex verification suites outside `force-app/`, and full team/Milestone 3 handover documentation.

| Phase | Core Deliverables | Verified Deployment IDs | State |
| :--- | :--- | :--- | :---: |
| **M2A** | Requirements audit, automation architecture, Flow-vs-Apex ownership matrix, 23-case Test Plan | — *(Read-only audit)* | **Done** |
| **M2B** | `6` Supporting Fields (`114` cumulative fields), FLS across `4` Permission Sets, `3` Layouts (`RelatedProcessHistoryList`), `CineSlate_Alert_Notification`, `5` Email Templates | `0AfgL00000jUyRSSA0` (Dry-Run `20/20`), `0AfgL00000jVVFKSA4` (Deploy `20/20`) | **Done** |
| **M2C** | `7` Salesforce Flows (`4` initially active; fixed Flow 5 `$Record` snapshot timing -> promoted **`v2`**) | `0AfgL00000jVUxaSAG` (`7/7` Dry-Run), `0AfgL00000jVmsrSAC` (`7/7` Deploy), `0AfgL00000jVKtPSAW` / `0AfgL00000jVrEESA0` (`Budget Control v2`) | **Done** |
| **M2D** | `Expense__c.workflow-meta.xml` (`10` FieldUpdates, `3` Alerts, `3` Inactive Rules), `Expense__c.CineSlate_Expense_Approval` (`Active`), `CineSlate_Expense_Submission_Prep` (`v2`), `CineSlate_Expense_Approval_Sync` (`v1`, `Active`) | `0AfgL00000jVyvdSAC` (`20/20` Dry-Run), `0AfgL00000jVrMISA0` (`20/20` Deploy), `0AfgL00000jVzjdSAC` (`Approval Active`), `0AfgL00000jW1tVSAS` / `0AfgL00000jW2ETSA0` (`Sync Active`) | **Done** |
| **M2E + M2F** | `CineSlate_M2_E2E_IntegrationTest`, preserved `verification/tests/` suite, IST/DST schedule recommendation, email activation guide, M1/M2 checklists, `README.md`, `TEAM_HANDOVER.md`, M3 Esai Raghava Handover | `0AfgL00000jVcK2SAK` (`10/10` Combined Verification Passed, `54.72s`) | **Done (Awaiting Commit Approval)** |

---

## 2. Deployed Active & Inactive Automation Inventory

| Component Type | API Name | Version / Status | Scope & Gate |
| :--- | :--- | :---: | :--- |
| `Flow` (`RecordBeforeSave`) | `CineSlate_Crew_Email_Normalization` | `v1` — **`Active`** | Normalizes `Email__c` -> `Email_Normalized__c` (`LOWER(TRIM)`) before save |
| `Flow` (`RecordBeforeSave`) | `CineSlate_Shoot_Day_Prep` | `v1` — **`Active`** | Resets `Call_Sheet_Reminder_Sent__c` only on forward schedule/time/reopen updates |
| `Flow` (`RecordBeforeSave`) | `CineSlate_Expense_Submission_Prep` | `v2` — **`Active`** | Resolves active authorized `Assigned_Approver__c`, blocks unauthorized targets, clears lookup `Approved_By__c` & stale dates/reasons |
| `Flow` (`RecordAfterSave`) | `CineSlate_Production_Budget_Control` | `v2` — **`Active`** | Evaluates `Normal`/`Warning`/`Critical`, stamps timestamp & sends bell alert strictly on upward escalation (`0` hard budget cap) |
| `Flow` (`RecordAfterSave` + `0m` Async) | `CineSlate_Expense_Approval_Sync` | `v1` — **`Active`** | Reads committed `ProcessInstanceStep.ActorId` into `Approved_By__c` and `Comments` into `Rejection_Reason__c` |
| `Flow` (`RecordBeforeSave`) | `CineSlate_Assignment_Clash_Prevention` | `v1` — **`Draft` (Inactive)** | Preserved inactive; permanent double-booking trigger & same-transaction bulk checks belong to **Esai Raghava (M3)** |
| `Flow` (`Scheduled`) | `CineSlate_Shoot_Day_Call_Sheet_Reminder` | `v1` — **`Draft` (Inactive)** | Daily `14:00:00Z` (`06:00 AM` PST / `19:30` IST); awaits explicit owner schedule & recipient approval |
| `ApprovalProcess` | `Expense__c.CineSlate_Expense_Approval` | **`Active`** | Draft/Rejected + receipt `>= $100` + active `Assigned_Approver__c` entry; `AdminOnly` lock; Recall + Final Approval/Rejection unlock |
| `WorkflowRule` (`3`) | `Expense_Notify_On_{Submitted,Approved,Rejected}` | **`Inactive` (Gated)** | Safely prevents outbound SMTP dispatch while `CineSlateDev` global Deliverability remains `All email` |

---

## 3. Activation Instructions (For Explicit Owner Sign-Off Only)

### A. Enabling Outbound Expense Email Alerts (`Section C`)
1. Confirm Developer Edition daily email volume fits team testing (or configure Org-Wide Email Address / Sandbox).
2. In **Setup -> Quick Find -> `Workflow Rules`** (or Metadata XML `force-app/main/default/workflows/Expense__c.workflow-meta.xml`), activate only the approved rules (`Expense_Notify_On_Submitted`, `Expense_Notify_On_Approved`, `Expense_Notify_On_Rejected`) — or migrate their already-configured `WorkflowAlert`s (`Expense_Submitted_Alert`, `Expense_Approved_Alert`, `Expense_Rejected_Alert`) into Flow `emailAlert` actions once SMTP delivery is approved.
3. Verify test users hold valid intended recipients before triggering live Expense submissions.

### B. Enabling & Safely Testing Scheduled Call Sheet Reminders (`Section B`)
**Org Timezone (`America/Los_Angeles`) & IST Schedule Recommendation:**
- Keeping `CineSlateDev` in `America/Los_Angeles` (`UTC-8` PST / `UTC-7` PDT):
  - **Current `14:00:00.000Z` (`06:00 AM PST`):** Fires at **`19:30 IST`** (`7:30 PM` India time, same calendar day) in winter (`Nov–Mar`), and **`07:00 AM PDT` (`19:30 IST`)** in summer (`Mar–Nov`).
  - **Recommendation for Indian Users / Coordinators:** Keep **`14:00:00Z` (`19:30 IST`)** (or `14:30:00Z` / `20:00 IST`). At `19:30–20:00 IST`, US Pacific `TODAY()` has already rolled forward for the entire production workday (`06:00 AM PST`), so next-day calls (`Shoot_Date__c = TODAY() + 1` in LA TZ) accurately remind crew during India evening prep before tomorrow's shoot—whereas an IST morning schedule (`09:00 AM IST` = `19:30 PST` *previous calendar day*) would point `TODAY()` one day behind in LA!
- **Safe Isolated Activation Plan (Before Full Org Enablement):**
  1. Ensure no unnotified non-test `Scheduled` tomorrow `Shoot_Day__c` rows point to real users unless intended.
  2. Create a temporary synthetic `Production__c`, `Shoot_Day__c` (`Shoot_Date__c = TODAY()+1` LA TZ, `Status__c = Scheduled`, `Call_Sheet_Reminder_Sent__c = false`), active `Crew_Member__c` linked only to an isolated `.invalid` test user, and `Confirmed` `Assignment__c`.
  3. Temporarily set `CineSlate_Shoot_Day_Call_Sheet_Reminder` to `Active` with `<startTime>` `5` minutes ahead, inspect in-app bell receipt & `Call_Sheet_Reminder_Sent__c = true` / `Call_Sheet_Reminder_Sent_At__c != null`, then return Flow to `Draft` (or approve ongoing daily schedule) and purge temporary synthetic test records.

---

## 4. Known Limitations & Outstanding Owner Decisions
1. **Uncommitted Local Repository (`milestone-2`):** Git commit/push awaiting final owner review before merge to `main`.
2. **Manual UI Screenshots (`[ ] Pending`):** Follow [Milestone_2_Screenshot_Guide.md](./Milestone_2_Screenshot_Guide.md) and [Milestone_1_Screenshot_Guide.md](./Milestone_1_Screenshot_Guide.md).
3. **Owner Decisions Pending:** Approve whether to keep outbound Workflow Email Rules `Inactive` during Milestone 3 development (recommended) and when to promote `CineSlate_Shoot_Day_Call_Sheet_Reminder`.
