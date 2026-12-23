# CineSlate 360 – Milestone 2 Metadata Inventory (Phases M2B, M2C & M2D)

> **Target Org Alias:** `CineSlateDev` (`API 68.0`) | **M2B:** `0AfgL00000jVVFKSA4` (`20/20`) | **M2C:** `0AfgL00000jVmsrSAC` (`7/7`), `0AfgL00000jVrEESA0` (`v2`) | **M2D:** `0AfgL00000jVrMISA0` (`20/20`), `0AfgL00000jVzjdSAC` (`Approval Active`), `0AfgL00000jW2ETSA0` (`Sync Active`) | **Branch:** `milestone-2`

---

## 1. Deployed Phase M2B Metadata Component Manifest (`20` Components / `25` Files)

| Component Type | Component Full Name | Action | Repo File Path | Key Spec / Notes |
| :--- | :--- | :---: | :--- | :--- |
| `CustomField` | `Production__c.Budget_Alert_Status__c` | Created | `force-app/main/default/objects/Production__c/fields/Budget_Alert_Status__c.field-meta.xml` | Restricted Picklist (`Normal` default, `Warning`, `Critical`), `required=false`, `trackHistory=true` |
| `CustomField` | `Production__c.Last_Budget_Alert_Date__c` | Created | `force-app/main/default/objects/Production__c/fields/Last_Budget_Alert_Date__c.field-meta.xml` | `DateTime`, `required=false` |
| `CustomField` | `Shoot_Day__c.Call_Sheet_Reminder_Sent__c` | Created | `force-app/main/default/objects/Shoot_Day__c/fields/Call_Sheet_Reminder_Sent__c.field-meta.xml` | `Checkbox`, `defaultValue=false`, `trackHistory=true` |
| `CustomField` | `Shoot_Day__c.Call_Sheet_Reminder_Sent_At__c` | Created | `force-app/main/default/objects/Shoot_Day__c/fields/Call_Sheet_Reminder_Sent_At__c.field-meta.xml` | `DateTime`, `required=false` |
| `CustomField` | `Shoot_Day__c.Call_Sheet_Due_Tomorrow__c` | Created | `force-app/main/default/objects/Shoot_Day__c/fields/Call_Sheet_Due_Tomorrow__c.field-meta.xml` | Formula (`Checkbox`): `ISPICKVAL(Status__c, "Scheduled") && NOT(Call_Sheet_Reminder_Sent__c) && Shoot_Date__c = TODAY() + 1` |
| `CustomField` | `Expense__c.Assigned_Approver__c` | Created | `force-app/main/default/objects/Expense__c/fields/Assigned_Approver__c.field-meta.xml` | `Lookup(User)` (`Assigned_Expenses`), `required=false`, `trackHistory=true` |
| `CustomNotificationType` | `CineSlate_Alert_Notification` | Created | `force-app/main/default/notificationtypes/CineSlate_Alert_Notification.notiftype-meta.xml` | `Desktop=true`, `Mobile=true` |
| `EmailFolder` | `CineSlate_Email_Templates` | Created | `force-app/main/default/email/CineSlate_Email_Templates.emailFolder-meta.xml` | `accessType=Public`, `publicFolderAccess=ReadOnly` |
| `EmailTemplate` | `CineSlate_Email_Templates/CineSlate_Expense_Submitted` | Created | `force-app/main/default/email/CineSlate_Email_Templates/CineSlate_Expense_Submitted.email` (+ `-meta.xml`) | `text`, `available=true`, `UTF-8`, merge fields only |
| `EmailTemplate` | `CineSlate_Email_Templates/CineSlate_Expense_Approved` | Created | `force-app/main/default/email/CineSlate_Email_Templates/CineSlate_Expense_Approved.email` (+ `-meta.xml`) | `text`, `available=true`, `UTF-8`, merge fields only |
| `EmailTemplate` | `CineSlate_Email_Templates/CineSlate_Expense_Rejected` | Created | `force-app/main/default/email/CineSlate_Email_Templates/CineSlate_Expense_Rejected.email` (+ `-meta.xml`) | `text`, `available=true`, `UTF-8`, merge fields only |
| `EmailTemplate` | `CineSlate_Email_Templates/CineSlate_Budget_Alert` | Created | `force-app/main/default/email/CineSlate_Email_Templates/CineSlate_Budget_Alert.email` (+ `-meta.xml`) | `text`, `available=true`, `UTF-8`, merge fields only |
| `EmailTemplate` | `CineSlate_Email_Templates/CineSlate_Call_Sheet_Reminder` | Created | `force-app/main/default/email/CineSlate_Email_Templates/CineSlate_Call_Sheet_Reminder.email` (+ `-meta.xml`) | `text`, `available=true`, `UTF-8`, merge fields only |
| `PermissionSet` | `CineSlate_Production_Admin` | Updated | `force-app/main/default/permissionsets/CineSlate_Production_Admin.permissionset-meta.xml` | Added `5` Read-Only automation fields + `R/E` on `Assigned_Approver__c` |
| `PermissionSet` | `CineSlate_Finance_Controller` | Updated | `force-app/main/default/permissionsets/CineSlate_Finance_Controller.permissionset-meta.xml` | Added `5` Read-Only fields + `R/E` on `Assigned_Approver__c` |
| `PermissionSet` | `CineSlate_Scheduler_Coordinator` | Updated | `force-app/main/default/permissionsets/CineSlate_Scheduler_Coordinator.permissionset-meta.xml` | `Call_Sheet_*` `R/RO`; `Assigned_Approver__c` `R/RO`; `Budget_Alert_*` hidden |
| `PermissionSet` | `CineSlate_Crew_Read_Only` | Updated | `force-app/main/default/permissionsets/CineSlate_Crew_Read_Only.permissionset-meta.xml` | All `5` `Production`/`Shoot_Day` M2B fields hidden; `Expense__c` no access |
| `Layout` | `Production__c-Production Layout` | Updated | `force-app/main/default/layouts/Production__c-Production Layout.layout-meta.xml` | Added `Budget_Alert_Status__c` & `Last_Budget_Alert_Date__c` (`Readonly`) |
| `Layout` | `Shoot_Day__c-Shoot Day Layout` | Updated | `force-app/main/default/layouts/Shoot_Day__c-Shoot Day Layout.layout-meta.xml` | Added `Call_Sheet_Reminder_Sent__c`, `Call_Sheet_Due_Tomorrow__c`, `Call_Sheet_Reminder_Sent_At__c` (`Readonly`) |
| `Layout` | `Expense__c-Expense Layout` | Updated | `force-app/main/default/layouts/Expense__c-Expense Layout.layout-meta.xml` | Added `Assigned_Approver__c` + `RelatedProcessHistoryList` (`Approval History`) |

---

## 2. Deployed Phase M2C & M2D Flow Components (`7` Flows)

| Component Type | API Name | Object / Trigger | Version & Status | Repo File Path |
| :--- | :--- | :--- | :---: | :--- |
| `Flow` | `CineSlate_Crew_Email_Normalization` | `Crew_Member__c` (`RecordBeforeSave`, `CreateAndUpdate`) | `v1` — **`Active`** | `force-app/main/default/flows/CineSlate_Crew_Email_Normalization.flow-meta.xml` |
| `Flow` | `CineSlate_Assignment_Clash_Prevention` | `Assignment__c` (`RecordBeforeSave`, `CreateAndUpdate`) | `v1` — **`Draft`** | `force-app/main/default/flows/CineSlate_Assignment_Clash_Prevention.flow-meta.xml` |
| `Flow` | `CineSlate_Shoot_Day_Prep` | `Shoot_Day__c` (`RecordBeforeSave`, `Update`) | `v1` — **`Active`** | `force-app/main/default/flows/CineSlate_Shoot_Day_Prep.flow-meta.xml` |
| `Flow` | `CineSlate_Expense_Submission_Prep` | `Expense__c` (`RecordBeforeSave`, `CreateAndUpdate`) | `v2` — **`Active`** | `force-app/main/default/flows/CineSlate_Expense_Submission_Prep.flow-meta.xml` |
| `Flow` | `CineSlate_Production_Budget_Control` | `Production__c` (`RecordAfterSave`, `CreateAndUpdate`) | `v2` — **`Active`** | `force-app/main/default/flows/CineSlate_Production_Budget_Control.flow-meta.xml` |
| `Flow` | `CineSlate_Expense_Approval_Sync` | `Expense__c` (`RecordAfterSave` + `0m` async path, `Update`) | `v1` — **`Active`** | `force-app/main/default/flows/CineSlate_Expense_Approval_Sync.flow-meta.xml` |
| `Flow` | `CineSlate_Shoot_Day_Call_Sheet_Reminder` | `Shoot_Day__c` (`Scheduled` Daily `14:00:00Z` / `06:00 AM` PST) | `v1` — **`Draft`** | `force-app/main/default/flows/CineSlate_Shoot_Day_Call_Sheet_Reminder.flow-meta.xml` |

---

## 3. Deployed Phase M2D Approval Process & Workflow Components

| Component Type | Component Full Name | Status / Behavior | Repo File Path |
| :--- | :--- | :---: | :--- |
| `ApprovalProcess` | `Expense__c.CineSlate_Expense_Approval` | **`Active`** (Entry Criteria, `Assigned_Approver__c` routing, `AdminOnly` lock, final unlock, Recall) | `force-app/main/default/approvalProcesses/Expense__c.CineSlate_Expense_Approval.approvalProcess-meta.xml` |
| `Workflow` | `Expense__c` | Container metadata | `force-app/main/default/workflows/Expense__c.workflow-meta.xml` |
| `WorkflowFieldUpdate` (`10`) | `Expense_Set_Status_{Submitted,Approved,Rejected,Draft_On_Recall}`, `Expense_Set_{Submitted,Approved}_Date`, `Expense_Clear_{Approved_Date_On_Submit,Approved_Date_On_Reject,Rejection_Reason_On_Submit,Submitted_Date_On_Recall}` | **Active inside Approval Process** (`Approved_By__c` lookup cleared synchronously in Flow 4 `v2`) | `force-app/main/default/workflows/Expense__c.workflow-meta.xml` |
| `WorkflowAlert` (`3`) | `Expense_Submitted_Alert`, `Expense_Approved_Alert`, `Expense_Rejected_Alert` | Configured (`Assigned_Approver__c` & `creator` recipients) | `force-app/main/default/workflows/Expense__c.workflow-meta.xml` |
| `WorkflowRule` (`3`) | `Expense_Notify_On_{Submitted,Approved,Rejected}` | **`Inactive` (Safely Gated)** (`0` outbound emails until M2E approval) | `force-app/main/default/workflows/Expense__c.workflow-meta.xml` |

---

## 4. Cumulative CineSlate Source Counts (`milestone-2` Local & `CineSlateDev` Org)
- **Custom Objects:** `7` (`114` Total Custom Fields: `Production__c` `19`, `Location__c` `17`, `Crew_Member__c` `15`, `Shoot_Day__c` `17`, `Assignment__c` `12`, `Expense__c` `19`, `Location_Booking__c` `15`).
- **Relationships, Formulas & Rules:** `6` Master-Detail, `9` Lookups, `6` Roll-Ups, `8` Formulas, `23` active Validation Rules.
- **Automation (`Phases M2C & M2D`):** `7` CineSlate Flows (`5 Active`, `2 Draft`), `1` Active Native Approval Process (`CineSlate_Expense_Approval`), `10` Workflow Field Updates, `3` Workflow Email Alerts, `3` Inactive Workflow Email Rules, `0` Apex Classes (`M3`), `0` Apex Triggers (`M3`).
- **Security & Notifications:** `4` Permission Sets, `3` Public Groups, `5` Sharing Criteria Rules (`3` XML files), `1` Custom Permission, `1` Custom Notification Type, `1` Email Folder, `5` Classic Email Templates.
- **UI:** `1` Lightning App (`CineSlate_360`), `7` Tabs, `7` Page Layouts, `7` Compact Layouts.
