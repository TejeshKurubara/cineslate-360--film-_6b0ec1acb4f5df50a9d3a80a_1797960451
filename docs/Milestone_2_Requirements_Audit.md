# CineSlate 360 – Milestone 2 Requirements & Baseline Audit

> [!NOTE]
> **Final M2E/M2F Reconciliation:** This M2A planning baseline is superseded for implementation status by the final Phase M2D–M2E deliverables: see [Milestone_2_Final_Implementation_Report.md](./Milestone_2_Final_Implementation_Report.md), [Milestone_2_Final_Test_Report.md](./Milestone_2_Final_Test_Report.md), and [Milestone_2_Final_Checklist.md](./Milestone_2_Final_Checklist.md). Live `CineSlateDev` state: 7 objects, 114 custom fields, 5 active Flows + 2 intentionally `Draft` Flows (`CineSlate_Assignment_Clash_Prevention` for M3 Apex; `CineSlate_Shoot_Day_Call_Sheet_Reminder` awaiting owner schedule approval), 1 active Approval Process (`CineSlate_Expense_Approval`), 5 Email Templates, and 3 `Inactive` Workflow outbound alerts.

> **Phase:** `M2A` *(Corrected for M2B)* | **Target Org Alias:** `CineSlateDev` (`API 68.0`, `Developer Edition`) | **Branch:** `milestone-2` | **Baseline Commit:** `2cb63c7` | **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git` | **Date:** `2026-12-22`

---

## 1. Git & Environment Audit
- **Local Workspace & Git State:** Clean working tree on branch `milestone-2` tracking `origin/milestone-2` at Milestone 1 baseline `2cb63c7`. Both `origin` and `skillwallet-final` remotes point to `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git` (synchronized via SkillWallet; `backup` preserved untouched).
- **Remote Branches Verified (`2cb63c7`):** `main`, `milestone-1`, `milestone-2`, `milestone-3`, `milestone-4`.
- **Salesforce Org Verification:** `CineSlateDev` is `Connected` at `API 68.0` (`Winter '27`), `Developer Edition`, `IsSandbox = false`.
- **Timezone Baseline (No Global Org Change):** Salesforce org timezone is **`America/Los_Angeles`** (`DefaultLocaleSidKey = en_US`). Scheduled automation executes against this existing org timezone (`06:00 AM America/Los_Angeles`), and the global organization timezone must remain unchanged.

---

## 2. Official Requirements Availability Audit
- **Workspace Check (`requirements/`):** Direct inspection confirmed **`0` local files** exist in `requirements/`. Official Milestone 2 PDF files remain **unavailable locally**.
- **Provisional Scope & Explicit Deliverable Clarifications:** Exact verbatim Milestone 2 PDF text cannot be verified locally. Planning proceeds provisionally from the supplied Official Milestone 2 deliverables (`2.1 Design Workflow Automation`, `2.2 Implement Approval Process`, and reference examples: *Shoot Day Call Sheet Reminder*, *Production Budget Control*, *Assignment Crew Clash Prevention*, *CineSlate Expense Approval Process*), the Phase 1A reconciled specification, and the explicit architectural clarifications confirmed for Phase M2B (including permanent Apex crew double-booking ownership in Milestone 3 and no unrequested hard budget cap).

---

## 3. Existing Org Automation & Email Infrastructure Audit (`CineSlateDev`)

| Org Component Audited | Observed Count | Details & Impact on Milestone 2 |
| :--- | :---: | :--- |
| **Custom / CineSlate Flows** | `0` | Out of `118` org `FlowDefinitionView` entries, all others are standard Salesforce flows plus Train Booking's active `Passenger_Registration_Flow`. Zero flows touch CineSlate objects. |
| **Approval Processes (`ProcessDefinition`)** | `0` | No active or inactive Approval Processes exist on `Expense__c` or any other object. |
| **Apex Triggers (`ApexTrigger`)** | `0` | No Apex triggers exist in `CineSlateDev` (`0` CineSlate Apex classes; only `4` managed `devedapp__*` classes exist). |
| **Custom Email Templates** | `0` | All existing active templates sit in `Unfiled Public Classic Email Templates` (standard Support/Scheduler templates). Milestone 2 adds `CineSlate_Email_Templates` folder + `5` Classic templates. |
| **Org-Wide Email Addresses (`OrgWideEmailAddress`)** | `0` | None configured. Notification architecture must respect Developer Edition limits (`DAILY_EMAIL_LIMIT=10` email invocations per transaction; zero external email delivery during testing). |
| **Custom Notification Types (`CustomNotificationType`)** | `1` | Only standard `enablement_coaching_feedback_ready` exists. Milestone 2 adds `CineSlate_Alert_Notification`. |

---

## 4. Milestone 1 Metadata Baseline Audit (Preserved Intact)

### Component Inventory (`171` Source Files in `force-app/main/default/`)
- **`7` Custom Objects (`enableActivities=true`, `enableHistory=true`, `enableReports=true`, `enableSearch=true`):** `Production__c`, `Location__c`, `Crew_Member__c`, `Shoot_Day__c`, `Assignment__c`, `Expense__c`, `Location_Booking__c`.
- **`108` Custom Fields, `6` Master-Detail (`writeRequiresMasterRead=true`), `8` Lookups, `6` Roll-Up Summaries, `7` Formulas, `23` Active Validation Rules.**
- **`7` Page Layouts, `7` Compact Layouts, `7` Custom Tabs, `1` Lightning Application (`CineSlate_360`).**
- **`4` Permission Sets, `3` Public Groups, `5` Sharing Criteria Rules (`3` XML files), `1` Custom Permission (`CineSlate_Approve_Expenses`).**

### Exact API Names & Constraints Required for Milestone 2 Automation

| Object | Verified Fields / Mechanics Needed by Milestone 2 | Verified Constraints & M2B Foundation Solutions |
| :--- | :--- | :--- |
| **`Production__c`** | `Total_Budget__c`, `Contingency_Reserve__c`, `Total_Actual_Spend__c` (`Approved, Paid` SUM), `Pending_Expense_Amount__c` (`Submitted` SUM), `Remaining_Budget__c`, `Budget_Utilization_Pct__c`, `Producer__c` (`Lookup(User)`), `OwnerId` | **`Budget_Utilization_Pct__c` scale verified live:** `20,000 / 500,000` returned `4.00` (`4.00%`), NOT `0.04` (`80%` Warning = `>= 80`; `100%` Critical = `>= 100`). **M2B Additions:** `Budget_Alert_Status__c` & `Last_Budget_Alert_Date__c` (Read-Only FLS to prevent tampering & stop duplicate alerts). |
| **`Assignment__c`** | `Shoot_Day__c` (M-D), `Crew_Member__c` (M-D), `Start_Time__c` (`DateTime`), `End_Time__c` (`DateTime`), `Status__c` (`Proposed`, `Confirmed`, `Checked In`, `Completed`, `No-Show`, `Cancelled`) | Official SkillWallet deliverable explicitly requires an **Apex trigger** preventing crew double-booking (**Esai Raghava, M3**). Any interim M2 clash prevention Flow (`CineSlate_Assignment_Clash_Prevention`) must remain **inactive or strictly isolated for testing** with explicit M3 handover. |
| **`Crew_Member__c`** | `Email__c` (`Email`, required via `Require_Crew_Email`), `Email_Normalized__c` (`Text(255)`, `unique=true`, `caseSensitive=false`), `User__c` (`Lookup(User)`), `Active__c` (`Checkbox`, default `true`) | `Email_Normalized__c` is hidden from Finance, Scheduler, and Crew Read-Only FLS; Before-Save Flow runs in System Context (`LOWER(TRIM(Email__c))`) preserving PII controls. |
| **`Shoot_Day__c`** | `Name` (Text), `Production__c` (M-D), `Primary_Location__c`, `Shoot_Date__c` (`Date`), `Start_Time__c` (`DateTime`), `End_Time__c` (`DateTime`), `Status__c`, `Assigned_Crew_Count__c`, `Scene_Numbers__c`, `Weather_Backup_Plan__c`, `Shoot_Notes__c` | **M2B Additions:** `Call_Sheet_Due_Tomorrow__c` (`Checkbox` formula: `ISPICKVAL(Status__c,"Scheduled") && NOT(Call_Sheet_Reminder_Sent__c) && Shoot_Date__c = TODAY() + 1`), `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Reminder_Sent_At__c` (Read-Only FLS to prevent manual tampering). |
| **`Expense__c`** | `Production__c` (M-D), `Amount__c`, `Receipt_Attached__c`, `Approval_Status__c` (`Draft`, `Submitted`, `Approved`, `Paid`, `Rejected`), `Submitted_Date__c`, `Approved_By__c` (`Lookup(User)`), `Approved_Date__c`, `Rejection_Reason__c` | `ControlledByParent` prevents Queues/OwnerId on `Expense__c`. **M2B Addition:** `Assigned_Approver__c` (`Lookup(User)`): Read-Only (`editable=false`) on `Scheduler` and validated against authorized Finance/Admin holders — **no `<type>adhoc</type>` arbitrary approver selection**. Actual `Approved_By__c` must be extracted from native **`ProcessInstanceStep.ActorId`** rather than assuming `$User.Id`. |

---

## 5. Compliance Summary
- Milestone 1 metadata, relationships, validation rules, and Train Booking (`Passenger_Registration_Flow`, `Booking__c`, `Train__c`, `Passenger__c`) remain completely untouched.
