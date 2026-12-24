# CineSlate 360 – Data Dictionary (`Milestones 1 & 2`)

> **Deployment Status:** `Succeeded` (M1: `0AfgL00000jUFSjSAO`, `0AfgL00000jUM9GSAW`, `0AfgL00000jUV1HSAW`, `0AfgL00000jUqDlSAK`, `0AfgL00000jUvq9SAC`; M2B: `0AfgL00000jVVFKSA4`; M2C: `0AfgL00000jVmsrSAC`, `0AfgL00000jVrEESA0`; M2D: `0AfgL00000jVrMISA0`, `0AfgL00000jVzjdSAC`, `0AfgL00000jW2ETSA0`; Deliverable #4 Phase B Draft: `0AfgL00000jlonRSAQ`) | **API Version:** `68.0` (`Winter '27`) | **Target Org Alias:** `CineSlateDev` | **Booking Object API Name:** `Location_Booking__c` (non-conflicting; preserves existing Train Booking `Booking__c`).

## Verified Deployed Component Summary
- **Lightning Application (`1`):** `CineSlate_360` (`CineSlate 360`, Standard Navigation, `#1B2234` header branding, 10 tabs: `Home`, `Production__c`, `Shoot_Day__c`, `Crew_Member__c`, `Assignment__c`, `Location__c`, `Location_Booking__c`, `Expense__c`, `Reports`, `Dashboards`; visible in all 4 `CineSlate_*` Permission Sets)
- **Custom Objects (`7`):** `Production__c`, `Location__c`, `Crew_Member__c`, `Shoot_Day__c`, `Assignment__c`, `Expense__c`, `Location_Booking__c` (`enableReports=true`, `enableSearch=true`, `enableActivities=true`, `enableHistory=true` verified on all 7)
- **Custom Fields (`118` Total = `108` M1 + `6` M2B + `4` Deliverable #4 Phase B):** `Production__c` (`19`), `Location__c` (`17`), `Crew_Member__c` (`15`), `Shoot_Day__c` (`21`), `Assignment__c` (`12`), `Expense__c` (`19`), `Location_Booking__c` (`15`)
- **Relationships & Calculations:** `6` Master-Detail (`writeRequiresMasterRead=true`), `9` Lookup (`+1`: `Expense__c.Assigned_Approver__c`), `6` Roll-Up Summaries, `8` Formulas (`+1`: `Shoot_Day__c.Call_Sheet_Due_Tomorrow__c`; `Estimated_Pay__c` and `Estimated_Total_Cost__c` configured with `BlankAsBlank`), `17` Picklists (`+1`: `Production__c.Budget_Alert_Status__c`)
- **UI & Validation:** `23` active Validation Rules, `7` Page Layouts (`Expense Layout` includes `RelatedProcessHistoryList`; `Shoot Day Layout` exposes `Call_Sheet_Email_*` tracking read-only), `7` Compact Layouts, `7` Custom Tabs
- **Workflow Automation & Native Approvals (`M2` + Deliverable #4 Phase B):** `9` Deployed Flows (`5 Active`: `Crew_Email_Normalization`, `Shoot_Day_Prep`, `Expense_Submission_Prep` v2, `Production_Budget_Control` v2, `Expense_Approval_Sync`; `1 Active Scheduled Bell`: `Shoot_Day_Call_Sheet_Reminder` v5; `3 Draft`: `Assignment_Clash_Prevention`, `CineSlate_Call_Sheet_Email_Prep`, `CineSlate_Shoot_Day_Call_Sheet_Email`), `1` Active Approval Process (`Expense__c.CineSlate_Expense_Approval`), `10` Workflow Field Updates, `3` Workflow Email Alerts (`3` Inactive gated Workflow Email Rules), `1` Custom Notification Type (`CineSlate_Alert_Notification`), `1` Email Folder + `5` Classic Text Email Templates
- **Security & Sharing:** `4` Permission Sets (`CineSlate_Production_Admin` assigned solely to the authenticated Project Owner), `3` Public Groups, `5` Sharing Criteria Rules (`3` on `Production__c`, `1` on `Crew_Member__c`, `1` on `Location__c`), `1` Custom Permission (`CineSlate_Approve_Expenses`). Runtime user-mode security verification is documented in [Milestone_1_Security_Test_Report.md](./Milestone_1_Security_Test_Report.md) and [Milestone_2_Final_Test_Report.md](./Milestone_2_Final_Test_Report.md).

## 1. Custom Objects Overview

| Object API Name | Label | Name Field | Sharing Model (Internal / External) | Description |
| :--- | :--- | :--- | :--- | :--- |
| `Production__c` | Production | Text (`Production Name`) | `Private` / `Private` | Master film or media production project record managing schedule window, budget, and actual spend. |
| `Location__c` | Location | Text (`Location Name`) | `Read` / `Private` | Filming venue, soundstage, backlot, or practical location catalog record. |
| `Crew_Member__c` | Crew Member | Text (`Full Name`) | `Read` / `Private` | Production crew and key personnel directory with union, rate, and availability details. |
| `Shoot_Day__c` | Shoot Day | Text (`Shoot Day Title`) | `ControlledByParent` / `ControlledByParent` | Scheduled filming day for a production supporting overnight DateTime windows and crew assignments. |
| `Assignment__c` | Assignment | AutoNumber (`ASN-{00000}`) | `ControlledByParent` / `ControlledByParent` | Junction object linking a Shoot Day and Crew Member with DateTime shift windows for clash detection. |
| `Expense__c` | Expense | AutoNumber (`EXP-{00000}`) | `ControlledByParent` / `ControlledByParent` | Production expense record compatible with Salesforce approval processes, email alerts, and budget roll-ups. |
| `Location_Booking__c` | Location Booking | AutoNumber (`BKG-{00000}`) | `ControlledByParent` / `ControlledByParent` | Non-conflicting junction object reserving a Location for a Production with date range, permits, and cost calculation. |

## 2. Detailed Field & Relationship Reference

### `Production__c` (Production)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Production Name | Text(80) | Standard Name (`Required`) | Ref | Standard Salesforce Name field |
| `Production_Code__c` | Production Code | Text(20) | Unique (CI); External ID | Proposed | Unique case-insensitive external identifier for the production. |
| `Production_Type__c` | Production Type | Picklist | Default: `Feature Film`; Values: Feature Film, Short Film, Documentary, Commercial, Series Episode, Music Video | Proposed | Categorizes the production format. |
| `Genre__c` | Genre | Picklist | Values: Action, Comedy, Drama, Sci-Fi, Thriller, Documentary, Horror, Animation, Other | Proposed | Primary genre classification. |
| `Status__c` | Status | Picklist | Required via VR (`metadata required=false`); Default: `Development`; Values: Development, Pre-Production, Principal Photography, Post-Production, Wrapped, On Hold, Cancelled | Ref | Production lifecycle status; `required=false` preserves Finance Read-Only FLS. |
| `Producer__c` | Producer | Lookup(`User`) | Optional | Proposed | User lookup identifying the primary producer/approver. |
| `Start_Date__c` | Start Date | Date | Required via VR (`metadata required=false`) | Ref | Production start date used for shoot-day date validation; `required=false` preserves Finance Read-Only FLS. |
| `End_Date__c` | End Date | Date | Required via VR (`metadata required=false`) | Reconciled | Reconciled target wrap/end date for M3 Apex date range validation; `required=false` preserves Finance Read-Only FLS. |
| `Actual_Wrap_Date__c` | Actual Wrap Date | Date | Optional | Proposed | Actual completion date. |
| `Total_Budget__c` | Total Budget | Currency(16, 2) | Optional | Ref | Master approved budget cap; metadata required=false enables FLS restriction on Coordinators and Crew Read-Only. |
| `Contingency_Reserve__c` | Contingency Reserve | Currency(16, 2) | Optional | Proposed | Optional contingency reserve funds. |
| `Total_Actual_Spend__c` | Total Actual Spend | Roll-Up Summary (`SUM`) | Optional | Proposed | Roll-up summary of approved/paid expenses. — Target: `Expense__c.Amount__c` (Expense__c.Approval_Status__c equals `Approved, Paid`) |
| `Pending_Expense_Amount__c` | Pending Expense Amount | Roll-Up Summary (`SUM`) | Optional | Proposed | Roll-up summary of submitted pending expenses. — Target: `Expense__c.Amount__c` (Expense__c.Approval_Status__c equals `Submitted`) |
| `Total_Shoot_Days__c` | Total Shoot Days | Roll-Up Summary (`COUNT`) | Optional | Proposed | Roll-up count of all shoot days. — Target: `Shoot_Day__c.Production__c` |
| `Completed_Shoot_Days__c` | Completed Shoot Days | Roll-Up Summary (`COUNT`) | Optional | Proposed | Roll-up count of wrapped shoot days. — Target: `Shoot_Day__c.Production__c` (Shoot_Day__c.Status__c equals `Wrapped`) |
| `Remaining_Budget__c` | Remaining Budget | Formula (Currency) | Optional | Proposed | Calculated remaining production budget. — Formula: `Total_Budget__c - Total_Actual_Spend__c` |
| `Budget_Utilization_Pct__c` | Budget Utilization (%) | Formula (Percent) | Optional | Proposed | Budget utilization percentage. — Formula: `IF(Total_Budget__c > 0, Total_Actual_Spend__c / Total_Budget__c, 0)` |
| `Budget_Alert_Status__c` | Budget Alert Status | Restricted Picklist | Default: `Normal`; Values: Normal, Warning, Critical (`trackHistory=true`) | M2B | Flow-managed budget tier (`<80%` Normal, `80%–<100%` Warning, `>=100%` Critical); Admin/Finance Read-Only, Scheduler/Crew Hidden. |
| `Last_Budget_Alert_Date__c` | Last Budget Alert Date | DateTime | Optional | M2B | Timestamp of latest upward budget threshold escalation notification; Admin/Finance Read-Only, Scheduler/Crew Hidden. |
| `Logline__c` | Logline | LongTextArea(1000) | Optional | Proposed | Short narrative description. |

**Validation Rules on `Production__c`:**
- `Valid_End_Date` (Display: `End_Date__c`): `End_Date__c < Start_Date__c` → *"End Date cannot be earlier than Start Date."*
- `Valid_Actual_Wrap_Date` (Display: `Actual_Wrap_Date__c`): `NOT(ISBLANK(Actual_Wrap_Date__c)) && Actual_Wrap_Date__c < Start_Date__c` → *"Actual Wrap Date cannot be earlier than Start Date."*
- `Positive_Budget` (Display: `Total_Budget__c`): `ISBLANK(Total_Budget__c) || Total_Budget__c <= 0 || (NOT(ISBLANK(Contingency_Reserve__c)) && Contingency_Reserve__c < 0)` → *"Total Budget is required and must be greater than zero, and Contingency Reserve cannot be negative."*
- `Require_Production_Core_Fields` (Display: `Status__c`): `ISBLANK(TEXT(Status__c)) || ISBLANK(Start_Date__c) || ISBLANK(End_Date__c)` → *"Status, Start Date, and End Date are required for every Production."*

### `Location__c` (Location)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Location Name | Text(80) | Standard Name (`Required`) | Proposed | Standard Salesforce Name field |
| `Location_Code__c` | Location Code | Text(20) | Unique (CI); External ID | Proposed | Unique case-insensitive identifier for the location. |
| `Location_Type__c` | Location Type | Picklist | Required; Default: `Soundstage`; Values: Soundstage, Interior Practical, Exterior Practical, Backlot, Studio Facility, Virtual Stage | Proposed | Type of filming location. |
| `Status__c` | Status | Picklist | Required; Default: `Available`; Values: Available, Under Maintenance, Permit Pending, Unavailable | Proposed | Location availability state. |
| `Address_Street__c` | Street Address | Text(255) | Optional | Proposed | Street line. |
| `City__c` | City | Text(80) | Optional | Proposed | City. |
| `State_Province__c` | State / Province | Text(80) | Optional | Proposed | State or province. |
| `Postal_Code__c` | Postal Code | Text(20) | Optional | Proposed | Postal code. |
| `Country__c` | Country | Text(80) | Optional | Proposed | Country. |
| `Daily_Rate__c` | Daily Rate | Currency(12, 2) | Optional | Proposed | Standard day rate referenced by Location Booking cost formula; metadata required=false enables FLS restriction on Crew Read-Only. |
| `Max_Capacity__c` | Max Capacity | Number(5, 0) | Optional | Proposed | Max headcount capacity. |
| `Parking_Capacity__c` | Parking Capacity | Number(4, 0) | Optional | Proposed | Vehicle capacity. |
| `Permit_Required__c` | Permit Required | Checkbox | Default: `false` | Proposed | Controls booking confirmation validation rule. |
| `Power_Available__c` | Power Available | Checkbox | Default: `true` | Proposed | Indicates electrical tie-in availability. |
| `Site_Contact_Name__c` | Site Contact Name | Text(100) | Optional | Proposed | Primary venue contact. |
| `Site_Contact_Phone__c` | Site Contact Phone | Phone | Optional | Proposed | Venue contact phone. |
| `Site_Contact_Email__c` | Site Contact Email | Email | Optional | Proposed | Venue contact email. |
| `Notes__c` | Notes | LongTextArea(2000) | Optional | Proposed | Operational notes for the venue. |

**Validation Rules on `Location__c`:**
- `Valid_Location_Rates_And_Cap` (Display: `Daily_Rate__c`): `(NOT(ISBLANK(Daily_Rate__c)) && Daily_Rate__c < 0) || (NOT(ISBLANK(Max_Capacity__c)) && Max_Capacity__c <= 0) || (NOT(ISBLANK(Parking_Capacity__c)) && Parking_Capacity__c < 0)` → *"Daily Rate and Parking Capacity cannot be negative, and Max Capacity must be greater than zero when entered."*

### `Crew_Member__c` (Crew Member)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Full Name | Text(80) | Standard Name (`Required`) | Ref | Standard Salesforce Name field |
| `Crew_Code__c` | Crew Code | Text(20) | Unique (CI); External ID | Proposed | Unique case-insensitive identifier for the crew member. |
| `User__c` | Salesforce User | Lookup(`User`) | Optional | Proposed | Optional User link for personalized crew scheduling views. |
| `Email__c` | Email | Email | Optional | Reconciled | Crew email; metadata required=false enables FLS restriction for general crew read-only viewers while Require_Crew_Email validation enforces population. |
| `Email_Normalized__c` | Email Normalized | Text(255) | Unique (CI) | Reconciled | Unique text field populated by M2/M3 Before-Save automation from LOWER(TRIM(Email__c)). |
| `Phone__c` | Phone | Phone | Optional | Proposed | Crew contact phone number (restricted via FLS). |
| `Department__c` | Department | Picklist | Required via VR (`metadata required=false`); Default: `Production`; Values: Direction, Production, Camera, Lighting & Grip, Sound, Art & Set Design, Wardrobe & Makeup, VFX & Post, Stunts, Transportation, Catering | Proposed | Department classification; `required=false` preserves Finance Read-Only FLS. |
| `Primary_Role__c` | Primary Role | Text(80) | Required via VR (`metadata required=false`) | Proposed | Crew primary job role; `required=false` preserves Finance Read-Only FLS. |
| `Union_Affiliation__c` | Union Affiliation | Picklist | Default: `Non-Union`; Values: Non-Union, IATSE, DGA, SAG-AFTRA, ASC, Other | Proposed | Union classification. |
| `Day_Rate__c` | Day Rate | Currency(12, 2) | Optional | Reconciled | Standard day rate; metadata required=false enables hiding rate FLS from Coordinators and Crew Read-Only. |
| `Overtime_Hourly_Rate__c` | Overtime Hourly Rate | Currency(12, 2) | Optional | Proposed | Overtime hourly rate (restricted via FLS). |
| `Availability_Status__c` | Availability Status | Picklist | Required via VR (`metadata required=false`); Default: `Available`; Values: Available, On Hold, Booked, Unavailable | Proposed | Availability status; `required=false` preserves Finance Read-Only FLS. |
| `Emergency_Contact_Name__c` | Emergency Contact Name | Text(100) | Optional | Proposed | Sensitive emergency contact name. |
| `Emergency_Contact_Phone__c` | Emergency Contact Phone | Phone | Optional | Proposed | Sensitive emergency contact phone. |
| `Active__c` | Active | Checkbox | Default: `true` | Proposed | Active status flag. |
| `Active_Assignment_Count__c` | Active Assignment Count | Roll-Up Summary (`COUNT`) | Optional | Proposed | Roll-up summary of non-cancelled assignments. — Target: `Assignment__c.Crew_Member__c` (Assignment__c.Status__c notEqual `Cancelled, No-Show`) |

**Validation Rules on `Crew_Member__c`:**
- `Require_Crew_Email` (Display: `Email__c`): `ISBLANK(Email__c)` → *"Email is required for every Crew Member."*
- `Valid_Crew_Rates` (Display: `Day_Rate__c`): `ISBLANK(Day_Rate__c) || Day_Rate__c <= 0 || (NOT(ISBLANK(Overtime_Hourly_Rate__c)) && Overtime_Hourly_Rate__c < 0)` → *"Day Rate must be greater than zero and Overtime Hourly Rate cannot be negative."*
- `Require_Crew_Core_Fields` (Display: `Department__c`): `ISBLANK(TEXT(Department__c)) || ISBLANK(Primary_Role__c) || ISBLANK(TEXT(Availability_Status__c))` → *"Department, Primary Role, and Availability Status are required for every Crew Member."*

### `Shoot_Day__c` (Shoot Day)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Shoot Day Title | Text(80) | Standard Name (`Required`) | Ref | Standard Salesforce Name field |
| `Production__c` | Production | Master-Detail(`Production__c`) | Order 0; writeRequiresMasterRead=true | Ref | Master-Detail relationship to Production__c. |
| `Primary_Location__c` | Primary Location | Lookup(`Location__c`) | Optional | Proposed | Lookup to Location__c. |
| `Day_Number__c` | Day Number | Number(4, 0) | Required | Proposed | Production shoot day sequence number. |
| `Shoot_Date__c` | Shoot Date | Date | Required | Ref | Primary calendar date of the shoot day. |
| `Start_Time__c` | Start Time | DateTime | Required | Ref | DateTime start supporting overnight shoots and M4 calendar. |
| `End_Time__c` | End Time | DateTime | Required | Ref | DateTime end supporting overnight shoots and M4 calendar. |
| `Actual_End_Time__c` | Actual End Time | DateTime | Optional | Reconciled | Actual wrap DateTime. |
| `Status__c` | Status | Picklist | Required; Default: `Draft`; Values: Draft, Scheduled, In Progress, Wrapped, Postponed, Cancelled | Proposed | Shoot day status. |
| `Unit_Type__c` | Unit Type | Picklist | Default: `Main Unit`; Values: Main Unit, Second Unit, Splinter Unit, Reshoot | Proposed | Unit classification. |
| `Scene_Numbers__c` | Scene Numbers | Text(255) | Optional | Proposed | Scheduled scene list. |
| `Daily_Budget_Cap__c` | Daily Budget Cap | Currency(14, 2) | Optional | Proposed | Optional daily cost cap (hidden from restricted users). |
| `Assigned_Crew_Count__c` | Assigned Crew Count | Roll-Up Summary (`COUNT`) | Optional | Proposed | Roll-up summary of assigned active crew. — Target: `Assignment__c.Shoot_Day__c` (Assignment__c.Status__c notEqual `Cancelled, No-Show`) |
| `Weather_Backup_Plan__c` | Weather Backup Plan | TextArea | Optional | Proposed | Weather contingency summary. |
| `Shoot_Notes__c` | Shoot Notes | LongTextArea(2000) | Optional | Reconciled | Reconciled unified shoot and call sheet notes. |
| `Call_Sheet_Reminder_Sent__c` | Call Sheet Reminder Sent | Checkbox | Default: `false` (`trackHistory=true`) | M2B | Automation state flag preventing duplicate call sheet reminders; Admin/Finance/Scheduler Read-Only, Crew Hidden. |
| `Call_Sheet_Reminder_Sent_At__c` | Call Sheet Reminder Sent At | DateTime | Optional | M2B | Timestamp when reminder notifications dispatched successfully; Admin/Finance/Scheduler Read-Only, Crew Hidden. |
| `Call_Sheet_Due_Tomorrow__c` | Call Sheet Due Tomorrow | Formula (Checkbox) | Optional | M2B | Formula identifying tomorrow unsent `Scheduled` shoots: `ISPICKVAL(Status__c, "Scheduled") && NOT(Call_Sheet_Reminder_Sent__c) && Shoot_Date__c = TODAY() + 1`. |
| `Call_Sheet_Email_Sent__c` | Call Sheet Email Sent | Checkbox | Default: `false` (`trackHistory=true`) | Deliv #4 | Automation state flag confirming pre-shoot call-sheet email BCC dispatch succeeded (`false` resets automatically on forward reschedule); Admin/Finance/Scheduler Read-Only, Crew Hidden. |
| `Call_Sheet_Email_Sent_At__c` | Call Sheet Email Sent At | DateTime | Optional (`trackHistory=true`) | Deliv #4 | UTC timestamp recorded when `CineSlate_Shoot_Day_Call_Sheet_Email` completes BCC dispatch; Admin/Finance/Scheduler Read-Only, Crew Hidden. |
| `Call_Sheet_Email_Recipient_Count__c` | Call Sheet Email Recipient Count | Number(4, 0) | Default: `0` | Deliv #4 | Count of distinct verified crew email recipients included in BCC dispatch; Admin/Finance/Scheduler Read-Only, Crew Hidden. |
| `Call_Sheet_Email_Status__c` | Call Sheet Email Status | Text(255) | Optional (`trackHistory=true`) | Deliv #4 | Audit summary (`Queued (24h Before Start)`, `Sent (...)`, `Partial Dispatch (...)`, `Skipped ...`, `Cancelled / Unscheduled`, `Rescheduled / Details Updated - Requeued`, or `Failed: ...`); Admin/Finance/Scheduler Read-Only, Crew Hidden. |

**Validation Rules on `Shoot_Day__c`:**
- `Valid_Day_Number` (Display: `Day_Number__c`): `Day_Number__c <= 0` → *"Day Number must be at least 1."*
- `Valid_Shoot_Date_Range` (Display: `Shoot_Date__c`): `Shoot_Date__c < Production__r.Start_Date__c || Shoot_Date__c > Production__r.End_Date__c` → *"Shoot Date must fall within the parent Production Start Date and End Date."*
- `Valid_Shoot_DateTime_Window` (Display: `End_Time__c`): `End_Time__c <= Start_Time__c` → *"End Time must be later than Start Time (for overnight shoots, set End Time on the next calendar date)."*
- `Valid_Actual_End_Time` (Display: `Actual_End_Time__c`): `NOT(ISBLANK(Actual_End_Time__c)) && Actual_End_Time__c <= Start_Time__c` → *"Actual End Time must be later than Start Time."*
- `Non_Negative_Daily_Budget_Cap` (Display: `Daily_Budget_Cap__c`): `NOT(ISBLANK(Daily_Budget_Cap__c)) && Daily_Budget_Cap__c < 0` → *"Daily Budget Cap cannot be negative."*

### `Assignment__c` (Assignment)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Assignment Number | AutoNumber (`ASN-{00000}`) | Standard Name (`Auto-Generated`) | Proposed | Standard Salesforce Name field |
| `Shoot_Day__c` | Shoot Day | Master-Detail(`Shoot_Day__c`) | Order 0; writeRequiresMasterRead=true | Ref | Primary Master-Detail to Shoot_Day__c. |
| `Crew_Member__c` | Crew Member | Master-Detail(`Crew_Member__c`) | Order 1; writeRequiresMasterRead=true | Ref | Secondary Master-Detail to Crew_Member__c. |
| `Role_On_Day__c` | Role On Day | Text(80) | Required | Proposed | Assigned role title on shoot day. |
| `Start_Time__c` | Start Time | DateTime | Required | Reconciled | Shift start DateTime supporting overnight shoots and overlap queries. |
| `End_Time__c` | End Time | DateTime | Required | Reconciled | Shift end DateTime supporting overnight shoots and overlap queries. |
| `Status__c` | Status | Picklist | Required; Default: `Proposed`; Values: Proposed, Confirmed, Checked In, Completed, No-Show, Cancelled | Reconciled | Assignment lifecycle status. |
| `Agreed_Day_Rate__c` | Agreed Day Rate | Currency(12, 2) | Optional | Proposed | Negotiated day rate override. |
| `Overtime_Hours__c` | Overtime Hours | Number(4, 2) | Optional | Proposed | Overtime hours worked. |
| `Department__c` | Department | Formula (Text) | Optional | Proposed | Cross-object text formula displaying crew department. — Formula: `TEXT(Crew_Member__r.Department__c)` |
| `Shoot_Date__c` | Shoot Date | Formula (Date) | Optional | Proposed | Cross-object date formula for schedule list views. — Formula: `Shoot_Day__r.Shoot_Date__c` |
| `Estimated_Pay__c` | Estimated Pay | Formula (Currency) | Optional | Proposed | Cross-object financial formula; hidden from Coordinators and Crew Read-Only. — Formula: `BLANKVALUE(Agreed_Day_Rate__c, Crew_Member__r.Day_Rate__c) + (BLANKVALUE(Overtime_Hours__c, 0) * BLANKVALUE(Crew_Member__r.Overtime_Hourly_Rate__c, 0))` |
| `Notes__c` | Notes | TextArea | Optional | Proposed | Assignment notes. |

**Validation Rules on `Assignment__c`:**
- `Valid_Assignment_Time_Window` (Display: `End_Time__c`): `End_Time__c <= Start_Time__c` → *"Assignment End Time must be later than Start Time (use next calendar day for overnight shoots)."*
- `Non_Negative_Pay_And_Hours` (Display: `Agreed_Day_Rate__c`): `(NOT(ISBLANK(Agreed_Day_Rate__c)) && Agreed_Day_Rate__c < 0) || (NOT(ISBLANK(Overtime_Hours__c)) && Overtime_Hours__c < 0)` → *"Agreed Day Rate and Overtime Hours cannot be negative."*

### `Expense__c` (Expense)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Expense Number | AutoNumber (`EXP-{00000}`) | Standard Name (`Auto-Generated`) | Proposed | Standard Salesforce Name field |
| `Production__c` | Production | Master-Detail(`Production__c`) | Order 0; writeRequiresMasterRead=true | Ref | Master-Detail relationship enabling Production spend roll-ups. |
| `Shoot_Day__c` | Shoot Day | Lookup(`Shoot_Day__c`) | Optional | Proposed | Optional Lookup to Shoot_Day__c. |
| `Crew_Member__c` | Crew Member | Lookup(`Crew_Member__c`) | Optional | Proposed | Optional Lookup to Crew_Member__c. |
| `Location__c` | Location | Lookup(`Location__c`) | Optional | Proposed | Optional Lookup to Location__c. |
| `Category__c` | Category | Picklist | Required; Default: `Miscellaneous`; Values: Cast & Crew, Location & Permits, Camera & Grip Equipment, Art & Set Dressing, Wardrobe & Makeup, Catering & Craft Services, Travel & Lodging, Post-Production & VFX, Insurance & Legal, Miscellaneous | Proposed | Expense category. |
| `Description__c` | Description | Text(255) | Required | Proposed | Expense line description. |
| `Expense_Date__c` | Expense Date | Date | Required | Proposed | Transaction date. |
| `Amount__c` | Amount | Currency(14, 2) | Required | Ref | Currency amount rolled up to Production__c. |
| `Vendor_Name__c` | Vendor Name | Text(120) | Optional | Proposed | Vendor name. |
| `Invoice_Number__c` | Invoice Number | Text(60) | Optional | Proposed | Invoice reference. |
| `Payment_Method__c` | Payment Method | Picklist | Default: `Production Card`; Values: Production Card, Purchase Order, Petty Cash, Wire / ACH, Crew Reimbursement | Proposed | Payment channel. |
| `Approval_Status__c` | Approval Status | Picklist | Default: `Draft`; Values: Draft, Submitted, Approved, Paid, Rejected | Reconciled | Metadata required=false with default Draft enables Read-Only FLS on Coordinators while Require_Approval_Status validation prevents blank values. |
| `Receipt_Attached__c` | Receipt Attached | Checkbox | Default: `false` | Proposed | Receipt attestation flag. |
| `Submitted_Date__c` | Submitted Date | DateTime | Optional | Reconciled | Approval submission audit timestamp. |
| `Assigned_Approver__c` | Assigned Approver | Lookup(`User`) | Optional (`trackHistory=true`) | M2B | Validated active Finance Controller / Production Admin target for `CineSlate_Expense_Approval`; Admin/Finance R/E, Scheduler Read-Only, Crew No Access. |
| `Approved_By__c` | Approved By | Lookup(`User`) | Optional | Reconciled | Actual acting approver synced asynchronously by `CineSlate_Expense_Approval_Sync` from `ProcessInstanceStep.ActorId`. |
| `Approved_Date__c` | Approved Date | DateTime | Optional | Reconciled | Approval audit timestamp. |
| `Rejection_Reason__c` | Rejection Reason | TextArea | Optional | Reconciled | Rejection feedback field for M2 notifications. |
| `Notes__c` | Notes | LongTextArea(1000) | Optional | Proposed | Accounting notes. |

**Validation Rules on `Expense__c`:**
- `Require_Approval_Status` (Display: `Approval_Status__c`): `ISBLANK(TEXT(Approval_Status__c))` → *"Approval Status cannot be blank."*
- `Positive_Expense_Amount` (Display: `Amount__c`): `Amount__c <= 0` → *"Expense Amount must be greater than zero."*
- `Receipt_Required_On_Submit` (Display: `Receipt_Attached__c`): `ISPICKVAL(Approval_Status__c, "Submitted") && Amount__c >= 100 && NOT(Receipt_Attached__c)` → *"Expenses of $100 or more require Receipt Attached before submission."*
- `Prevent_Unauthorized_Approval_Change` (Display: `Approval_Status__c`): `(ISNEW() || ISCHANGED(Approval_Status__c)) && (ISPICKVAL(Approval_Status__c, "Approved") || ISPICKVAL(Approval_Status__c, "Paid") || ISPICKVAL(Approval_Status__c, "Rejected")) && NOT($Permission.CineSlate_Approve_Expenses) && $Profile.Name != "System Administrator"` → *"Only authorized Finance Controllers or Production Admins can approve, pay, or reject expenses."*

### `Location_Booking__c` (Location Booking)

| Field API Name | Label | Type / Length | Required / Attributes | Source | Description / Formula |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Name` | Booking Number | AutoNumber (`BKG-{00000}`) | Standard Name (`Auto-Generated`) | Proposed | Standard Salesforce Name field |
| `Production__c` | Production | Master-Detail(`Production__c`) | Order 0; writeRequiresMasterRead=true | Reconciled | Primary Master-Detail to Production__c. |
| `Location__c` | Location | Master-Detail(`Location__c`) | Order 1; writeRequiresMasterRead=true | Reconciled | Secondary Master-Detail to Location__c. |
| `Shoot_Day__c` | Shoot Day | Lookup(`Shoot_Day__c`) | Optional | Proposed | Optional Lookup to Shoot_Day__c. |
| `Booking_Status__c` | Booking Status | Picklist | Required via VR (`metadata required=false`); Default: `Requested`; Values: Requested, Hold, Confirmed, Completed, Cancelled | Proposed | Booking status; `required=false` preserves Finance Read-Only FLS. |
| `Start_Date__c` | Start Date | Date | Required via VR (`metadata required=false`) | Proposed | Booking start date; `required=false` preserves Finance Read-Only FLS. |
| `End_Date__c` | End Date | Date | Required via VR (`metadata required=false`) | Proposed | Booking end date; `required=false` preserves Finance Read-Only FLS. |
| `Daily_Call_Time__c` | Daily Call Time | Time | Optional | Proposed | Venue load-in time. |
| `Daily_Vacate_Time__c` | Daily Vacate Time | Time | Optional | Proposed | Venue load-out time. |
| `Negotiated_Daily_Rate__c` | Negotiated Daily Rate | Currency(12, 2) | Optional | Proposed | Negotiated venue rate. |
| `Security_Deposit__c` | Security Deposit | Currency(12, 2) | Optional | Proposed | Venue security deposit. |
| `Permit_Status__c` | Permit Status | Picklist | Default: `Not Required`; Values: Not Required, Application Pending, Approved, Denied | Proposed | Filming permit status. |
| `Permit_Reference__c` | Permit Reference | Text(60) | Optional | Proposed | Permit ID reference. |
| `Booking_Days__c` | Booking Days | Formula (Number) | Optional | Proposed | Calculated booking duration in days. — Formula: `(End_Date__c - Start_Date__c) + 1` |
| `Estimated_Total_Cost__c` | Estimated Total Cost | Formula (Currency) | Optional | Proposed | Cross-object financial formula; restricted consistently with Negotiated_Daily_Rate__c and Location__c.Daily_Rate__c. — Formula: `((End_Date__c - Start_Date__c) + 1) * BLANKVALUE(Negotiated_Daily_Rate__c, Location__r.Daily_Rate__c)` |
| `Special_Requirements__c` | Special Requirements | LongTextArea(1500) | Optional | Proposed | Booking logistics notes. |

**Validation Rules on `Location_Booking__c`:**
- `Valid_Booking_Dates` (Display: `End_Date__c`): `End_Date__c < Start_Date__c` → *"End Date cannot be earlier than Start Date."*
- `Permit_Required_Before_Confirm` (Display: `Permit_Status__c`): `ISPICKVAL(Booking_Status__c, "Confirmed") && Location__r.Permit_Required__c && NOT(ISPICKVAL(Permit_Status__c, "Approved"))` → *"This Location requires a filming permit; Permit Status must be Approved before confirming the booking."*
- `Non_Negative_Booking_Pricing` (Display: `Negotiated_Daily_Rate__c`): `(NOT(ISBLANK(Negotiated_Daily_Rate__c)) && Negotiated_Daily_Rate__c < 0) || (NOT(ISBLANK(Security_Deposit__c)) && Security_Deposit__c < 0)` → *"Negotiated Daily Rate and Security Deposit cannot be negative."*
- `Require_Booking_Core_Fields` (Display: `Booking_Status__c`): `ISBLANK(TEXT(Booking_Status__c)) || ISBLANK(Start_Date__c) || ISBLANK(End_Date__c)` → *"Booking Status, Start Date, and End Date are required for every Location Booking."*

## 3. Security & Sharing Summary

### Custom Permission, Public Groups & Sharing Rules (`5` Active Rules)
- **Custom Permission:** `CineSlate_Approve_Expenses` — required (unless `System Administrator`) to set `Expense__c.Approval_Status__c` to `Approved`, `Paid`, or `Rejected`.
- **Public Groups:** `CineSlate_Finance_Team`, `CineSlate_Scheduler_Team`, `CineSlate_Crew_Viewers`.
- **`Production__c` Sharing Criteria Rules (`3`):** `Share_Productions_With_Finance` (`Edit`), `Share_Productions_With_Schedulers` (`Edit`), and `Share_Productions_With_Crew` (`Read`).
- **`Crew_Member__c` Sharing Criteria Rules (`1`):** `Share_Crew_With_Finance` (`Edit`, enabling cross-owner `Day_Rate__c` edits under `Read` OWD).
- **`Location__c` Sharing Criteria Rules (`1`):** `Share_Locations_With_Schedulers` (`Edit`, enabling cross-owner venue edits under `Read` OWD).

### Effective Permission Sets Matrix

| Permission Set | `CineSlate_Approve_Expenses` | `Production__c` | `Location__c` | `Crew_Member__c` | `Shoot_Day__c` | `Assignment__c` | `Expense__c` | `Location_Booking__c` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `CineSlate_Production_Admin` | Yes | CRUD + View/Modify All | CRUD + View/Modify All | CRUD + View/Modify All | CRUD | CRUD | CRUD | CRUD |
| `CineSlate_Finance_Controller` | Yes | Read, Edit | Read | Read, Edit | Read | Read | Create, Read, Edit | Read, Edit |
| `CineSlate_Scheduler_Coordinator` | No | Read | Create, Read, Edit | Read | Create, Read, Edit | Create, Read, Edit | Create, Read, Edit | Create, Read, Edit |
| `CineSlate_Crew_Read_Only` | No | Read | Read | Read | Read | Read | No Access | Read |

### Restricted FLS & Cross-Object Formula Protection Notes
- `CineSlate_Crew_Read_Only`: `Expense__c` has zero access; all financial/budget/rate/pay/deposit fields (including cross-object formulas `Assignment__c.Estimated_Pay__c`, `Location_Booking__c.Estimated_Total_Cost__c`, `Production__c.Remaining_Budget__c`, `Production__c.Budget_Utilization_Pct__c`) and crew PII (`Email__c`, `Email_Normalized__c`, `Phone__c`, `Union_Affiliation__c`, `Emergency_Contact_*`) are hidden (`readable=false`).
- `CineSlate_Scheduler_Coordinator`: All `Production__c` budget/spend/utilization fields, `Shoot_Day__c.Daily_Budget_Cap__c`, `Crew_Member__c` pay rates & `Emergency_Contact_*`, and `Assignment__c` pay/rate/overtime/`Estimated_Pay__c` fields are hidden (`readable=false`). `Expense__c` approval fields (`Approval_Status__c`, `Submitted_Date__c`, `Approved_By__c`, `Approved_Date__c`, `Rejection_Reason__c`) are Read-Only (`editable=false`).
- `CineSlate_Finance_Controller`: Crew personal contact/PII (`Phone__c`, `Email__c`, `Email_Normalized__c`, `Union_Affiliation__c`, `Emergency_Contact_*`) are hidden (`readable=false`). Operational status and date fields (`Production__c.Status__c`/`Start_Date__c`/`End_Date__c`, `Crew_Member__c.Department__c`/`Primary_Role__c`/`Availability_Status__c`, `Location_Booking__c.Booking_Status__c`/`Start_Date__c`/`End_Date__c`) are Read-Only (`editable=false`).

## 4. Related Milestone 1 & Milestone 2 Documents & Milestone 3–4 Boundaries
- **Team Handover Guide:** [TEAM_HANDOVER.md](../TEAM_HANDOVER.md)
- **Milestone 1 Reports:** [Milestone_1_Functional_Test_Report.md](./Milestone_1_Functional_Test_Report.md) | [Milestone_1_Security_Test_Report.md](./Milestone_1_Security_Test_Report.md) | [Milestone_1_Final_Checklist.md](./Milestone_1_Final_Checklist.md)
- **Milestone 2 Reports:** [Milestone_2_Final_Implementation_Report.md](./Milestone_2_Final_Implementation_Report.md) | [Milestone_2_Final_Test_Report.md](./Milestone_2_Final_Test_Report.md) | [Milestone_2_Notification_Safety_Report.md](./Milestone_2_Notification_Safety_Report.md) | [Milestone_2_Final_Checklist.md](./Milestone_2_Final_Checklist.md)
- **Screenshot Guides:** [Milestone_1_Screenshot_Guide.md](./Milestone_1_Screenshot_Guide.md) | [Milestone_2_Screenshot_Guide.md](./Milestone_2_Screenshot_Guide.md)
- **Milestone 3 Apex Handover (Esai Raghava):** [Milestone_3_Esai_Raghava_Handover.md](./Milestone_3_Esai_Raghava_Handover.md)
- **Remaining Milestones 3–4 Boundaries:** Permanent bulk Apex double-booking trigger (`AssignmentTrigger`), Apex service layer & `>= 75%` unit tests (`M3`), interactive LWC calendar & dashboards (`M4`); org currently maintains `0` deployed Apex classes and `0` Apex triggers.

## 5. Object Manager & Schema Builder Screenshot Guide

### A. Object Manager Screenshots (Per Object)
1. Open **Setup** (`gear icon` -> **Setup**) in `CineSlateDev`.
2. Click the **Object Manager** tab.
3. In Quick Find, locate each of the 7 CineSlate objects (`Production`, `Location`, `Crew Member`, `Shoot Day`, `Assignment`, `Expense`, `Location Booking`) and open each one to capture:
   - **Details tab:** Capture Object Name, API Name (`__c`), Sharing / Deployment Status, and Track Activities / Allow Reports / Allow Search flags.
   - **Fields & Relationships tab:** Sort or scroll to capture all custom fields, Master-Detail / Lookup targets, Roll-Up Summaries, and Formula fields (verify live M1+M2 field counts: `19`, `17`, `15`, `17`, `12`, `19`, `15` = `114` total custom fields).
   - **Validation Rules tab:** Capture all `23` active rules across the 7 objects (`Production`: `4`, `Location`: `1`, `Crew Member`: `3`, `Shoot Day`: `5`, `Assignment`: `2`, `Expense`: `4`, `Location Booking`: `4`).
   - **Page Layouts / Compact Layouts tabs:** Confirm the custom layout and compact layout assignment are listed.
4. *(Protection Proof)* Also search `Booking` in Object Manager and capture `Booking__c` showing its `PNR` Name field and `Train__c` / `Passenger__c` Master-Detail fields remain completely intact alongside `Location_Booking__c`.

### B. Schema Builder Screenshot
1. From **Setup**, enter `Schema Builder` in **Quick Find** and open **Schema Builder**.
2. Click **Clear All** on the **Objects** left-sidebar tab so unrelated standard/Train objects do not clutter the canvas.
3. In **Elements / Objects**, select **Custom Objects** (or search individually) and check **only** these 7 objects:
   - `Production` (`Production__c`)
   - `Location` (`Location__c`)
   - `Crew Member` (`Crew_Member__c`)
   - `Shoot Day` (`Shoot_Day__c`)
   - `Assignment` (`Assignment__c`)
   - `Expense` (`Expense__c`)
   - `Location Booking` (`Location_Booking__c`)
4. Click **Auto-Layout**, then adjust cards cleanly (recommended layout: `Production` top-center, `Shoot Day`, `Expense`, and `Location Booking` underneath, `Location` and `Crew Member` on the flanks, and `Assignment` bridging `Shoot Day` and `Crew Member`).
5. Verify in **View Options** that **Display Element Names** (API names) and **Relationships** are enabled, confirm **6 red Master-Detail** connectors and **Lookup** connectors (`User` lookup optional), and capture a full-canvas screenshot.

### C. Sharing Settings & Security Verification Screenshots
1. **Setup -> Sharing Settings:** Capture the Organization-Wide Defaults table showing `Production` (`Private`), `Location` (`Public Read Only`), `Crew Member` (`Public Read Only`), and `Controlled by Parent` on `Shoot Day`, `Assignment`, `Expense`, and `Location Booking` — alongside unchanged `Booking`, `Passenger`, and `Train`. Scroll down to capture all `5` criteria rules: `Production` (`Share_Productions_With_Finance`, `Share_Productions_With_Schedulers`, `Share_Productions_With_Crew`), `Crew Member` (`Share_Crew_With_Finance`), and `Location` (`Share_Locations_With_Schedulers`).
2. **Setup -> Permission Sets / Public Groups / Custom Permissions:** Capture the 4 `CineSlate_*` Permission Sets, `CineSlate_Production_Admin` assigned solely to the authenticated Project Owner, the 3 `CineSlate_*` Public Groups, and `CineSlate_Approve_Expenses`.

---

## 6. Milestone 4 Layer Additions (Interactive Calendar, Command Center & Analytics)

### A. Apex Classes (`CineSlateCalendarController` + Test)
| Class | Sharing & Execution Mode | Primary Responsibility |
| :--- | :--- | :--- |
| `CineSlateCalendarController` | `public with sharing` + `WITH USER_MODE` / `AccessLevel.USER_MODE` | Cacheable (`@AuraEnabled(cacheable=true)`) `getCalendarContext`, bounded `getCalendarData` (max `95` days, overnight overlap, crew exclusion of `Cancelled`/`No-Show`), and FLS-gated `getCommandCenterSummary` |
| `CineSlateCalendarControllerTest` | `@IsTest(SeeAllData=false)` | `5/5` methods covering Monthly/Weekly/Overnight, multi-filters/search, FLS & Private sharing isolation (`Finance`, `Scheduler`, `Crew Read Only`), negative access/range checks, `205`-row bulk (`95.26%` controller coverage) |

### B. Lightning Web Components, AppPage, Tab & App Navigation
| Component / Asset | API Name | Placement & Security Notes |
| :--- | :--- | :--- |
| Interactive Shoot Calendar LWC | `c:cineSlateShootCalendar` | Hosted inside `c:cineSlateCommandCenter`; Monthly/Weekly calendar grids, Jump-to-Date, Production/Crew/Status/Search filters, Overnight spill cards, Roster Detail modal |
| Command Center LWC | `c:cineSlateCommandCenter` | KPI ribbon, FLS-protected Budget Overview (`canViewBudget`), Quick Nav (`Expenses` hidden when `!canViewExpenses`), Production/Upcoming tables, Refresh All |
| Lightning App Page | `CineSlate_Command_Center` | `AppPage` (`flexipage:defaultAppHomeTemplate`) |
| Custom Tab | `CineSlate_Command_Center` | Exposed in `CineSlate_360.app-meta.xml` right after `standard-home` (`11` tabs total); visible on all `4` CineSlate Permission Sets |

### C. Custom Report Types, Native Reports & Dynamic Dashboards
- **Custom Report Types (`5`):** `CineSlate_Productions_Summary`, `CineSlate_Productions_With_Expenses`, `CineSlate_Productions_With_Shoot_Days`, `CineSlate_Productions_With_Assignments`, `CineSlate_Crew_With_Assignments` (Scheduling/Crew report types exclude budget caps, pay rates, and Crew PII).
- **Finance & Executive Folder (`CineSlate_Finance_Executive_Reports` — shared to `CineSlate_Finance_Team` View):** `Production_Budget_vs_Actual`, `Budget_Utilization_Overview`, `Budget_Variance_Analysis`, `Expenses_by_Category`, `Expenses_by_Approval_Status`, `Production_Status_Summary`.
- **Scheduling & Crew Folder (`CineSlate_Scheduling_Crew_Reports` — shared to Finance, Scheduler & Crew View):** `Upcoming_Shoot_Days`, `Shoot_Day_Status_Breakdown`, `Crew_Assignments_by_Production`, `Crew_Assignments_by_Status`, `Crew_Utilization_and_Scheduling`.
- **Dynamic Dashboards (`<dashboardType>LoggedInUser</dashboardType>`):**
  - `CineSlate_Executive_Dashboard` & `CineSlate_Budget_Monitoring_Dashboard` (Folder: `CineSlate_Executive_Finance_Dashboards` -> `CineSlate_Finance_Team` View)
  - `CineSlate_Crew_Scheduling_Dashboard` (Folder: `CineSlate_Crew_Scheduling_Dashboards` -> `CineSlate_Finance_Team`, `CineSlate_Scheduler_Team`, `CineSlate_Crew_Viewers` View)

---

## 7. Deliverable #4 Layer Additions (Call-Sheet Email Automation — Phase D Permanently `Active`)

| Component / Asset | API Name | Status (Post-Phase D) | Primary Responsibility |
| :--- | :--- | :--- | :--- |
| Call-Sheet Email Prep Flow | `CineSlate_Call_Sheet_Email_Prep` | **`Active`** (`301gL00002PijWfQAJ`) | Sets `Queued (24h Before Start)` / `Cancelled / Unscheduled` and resets `Call_Sheet_Email_*` audit fields on forward reschedule or reopen (`Shoot_Date__c`, `Start_Time__c`, `End_Time__c`, `Primary_Location__c`, `Status__c`). |
| Call-Sheet 24h Email Dispatch Flow | `CineSlate_Shoot_Day_Call_Sheet_Email` | **`Active`** (`301gL00002PijoPQAR`) | Re-queries live `Shoot_Day__c`/`Production__c`/`Location__c`/`Assignment__c`/`Crew_Member__c`, excludes `Cancelled`/`No-Show`/inactive/`.invalid`/`.example`, deduplicates normalized addresses, dispatches via `CallSheetBccSender` (`25`-BCC chunked `SingleEmailMessage`), and persists `CineSlate Call Sheet Email Ledger` `Task`. |
| Late Assignment Email Flow | `CineSlate_Assignment_Late_Call_Sheet_Email` | **`Active`** (`301gL00002Pik1JQAR`) | Delegates newly eligible late crew assignments on upcoming already-emailed `Scheduled` Shoot Days to `CallSheetEmailDispatcher` without resending to previously notified crew. |
| BCC-Only Email Helper | `CallSheetBccSender` (+ `Test`) | Deployed (`Active`, `98%` cov.) | Invocable helper calling `Messaging.SingleEmailMessage.setBccAddresses(...)` (`25` BCC max/message, zero exposed `To`/`CC`). |
| Late Assignment Dispatcher | `CallSheetEmailDispatcher` (+ `Test`) | Deployed (`Active`, `92.73%` cov.) | Bulk-safe invocable delta dispatcher reading/updating the Shoot Day ledger `Task`, enforcing exclusions, dedupe, and `dryRunOnly` support. |
| Supporting Email Audit Fields | `Shoot_Day__c.Call_Sheet_Email_*` (`4` fields) | Deployed (`Active`) | Separate tracking state preserving `Call_Sheet_Reminder_Sent__c` and `CineSlate_Shoot_Day_Call_Sheet_Reminder` v5 (`Active`). Read-only for `Admin`/`Finance`/`Scheduler`; hidden from `Crew Read Only`. |
