# CineSlate 360 – Film Production Scheduling & Crew Command Center

**CineSlate 360** is a native Salesforce Platform capstone application built for film production scheduling, crew coordination, location booking, expense approval governance, and real-time budget control (`API 68.0`, `Developer Edition`, target org alias `CineSlateDev`).

> **Primary GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`  
> **Active Branch:** `milestone-4` (Milestones 1, 2, 3 & 4 Technical Implementation Complete & Org-Deployed on `CineSlateDev`)

---

## Implemented Architecture Summary (Milestones 1–4)

| Layer | Deployed Scope (`CineSlateDev`) | Source Location |
| :--- | :--- | :--- |
| **Data Model (`M1` + `M2B`)** | `7` Custom Objects (`Production__c`, `Location__c`, `Crew_Member__c`, `Shoot_Day__c`, `Assignment__c`, `Expense__c`, `Location_Booking__c`), **`114` Custom Fields**, `6` Master-Detail, `9` Lookups, `6` Roll-Up Summaries, `8` Formulas, `23` active Validation Rules, `7` `All` List Views | `force-app/main/default/objects/` |
| **Security & Sharing (`M1` + `M2B` + `M4`)** | `4` Persona Permission Sets (`Admin`, `Finance`, `Scheduler`, `Crew Read Only` updated with M4 Apex/Tab visibility), `3` Public Groups, `5` Sharing Criteria Rules, `1` Custom Permission (`CineSlate_Approve_Expenses`), `0` leftover `Standard Platform User` FieldPermissions | `force-app/main/default/permissionsets/`, `groups/`, `sharingRules/`, `customPermissions/` |
| **Workflow Automation (`M2C`–`M2D`)** | `7` Deployed Flows (`6 Active`: Email Normalization, Shoot Day Prep, Expense Submission Prep `v2`, Production Budget Control `v2`, Expense Approval Sync, Scheduled Call Sheet Reminder `v5` w/ active `CronTrigger`; `1 Draft`: Interim Assignment Clash Prevention), `1` Custom Notification Type (`CineSlate_Alert_Notification`) | `force-app/main/default/flows/`, `notificationtypes/` |
| **Native Approvals & Alerts (`M2D`)** | `1` Active Native Approval Process (`Expense__c.CineSlate_Expense_Approval`), `10` Workflow Field Updates, `3` Workflow Email Alerts, `3` Inactive Safely-Gated Workflow Email Rules, `1` Email Folder, `5` Classic Text Email Templates | `force-app/main/default/approvalProcesses/`, `workflows/`, `email/` |
| **Apex Triggers & Services (`M3`)** | `3` Triggers (`ProductionTrigger`, `ShootDayTrigger`, `AssignmentTrigger`), `3` Handlers, `3` Domain Services (`ProductionService`, `CallSheetService`, `AssignmentService` with permanent double-booking prevention), `CineSlateConstants`, `4` Test Classes + `CineSlateTestDataFactory` (`17/17` Passing) | `force-app/main/default/triggers/`, `classes/` |
| **LWC Calendar, Command Center & Analytics (`M4`)** | `CineSlateCalendarController` (`with sharing`, `WITH USER_MODE`, `95.26%` coverage) + `CineSlateCalendarControllerTest` (`5/5`), `2` LWC Bundles (`cineSlateShootCalendar`, `cineSlateCommandCenter`), `CineSlate_Command_Center` AppPage & Tab in `CineSlate_360` (`11` tabs), `5` Custom Report Types, `4` Shared Folders, **`11` Native Reports**, **`3` `LoggedInUser` Dynamic Dashboards** (`96%` Org-Wide Apex Coverage) | `force-app/main/default/lwc/`, `flexipages/`, `tabs/`, `applications/`, `reportTypes/`, `reports/`, `dashboards/` |
| **Preserved Verification Suites (`M2E`)** | `3` Rolled-back `@IsTest` verification classes (`10/10` Passed post-M4 via `0AfgL00000jkaY2SAI`) stored outside `force-app/` | `verification/tests/` |

> **Org Protection:** Existing Train Booking components (`Booking__c`, `Train__c`, `Passenger__c`, `Train_Booking_Management`, `Passenger_Registration_Flow`, `Fare_Editor`, `Valid_Age`, record counts `Train:2, Passenger:1, Booking:0`) remain untouched (`Location_Booking__c` resolves naming cleanly).

---

## Project Structure

```text
CineSlate360/
├── force-app/main/default/      # Deployable Salesforce DX metadata (M1 + M2)
├── verification/tests/          # Preserved non-deployable @isTest suites (M2C, M2D, E2E)
├── docs/                        # Data Dictionary, Checklists, Test/Safety/Screenshot Reports, M3 Handover
├── sfdx-project.json            # Package root ("force-app", sourceApiVersion: 68.0)
├── TEAM_HANDOVER.md             # Contributor onboarding, branch rules & safety checklist
└── README.md                    # Project overview and quick start
```

---

## Quick Verification Commands

```powershell
# 1. Authenticate (never commit tokens or .sf/.sfdx files)
sf org login web --alias CineSlateDev --set-default

# 2. Validate deployable metadata (zero org mutations)
sf project deploy start -o CineSlateDev --source-dir force-app/main/default --dry-run --wait 15

# 3. Execute preserved M2 automation, approval, security & E2E tests (zero Apex persisted)
sf project deploy start -o CineSlateDev --dry-run `
  --source-dir verification/tests/classes `
  --test-level RunSpecifiedTests `
  --tests CineSlate_M2C_FlowVerificationTest CineSlate_M2D_ApprovalVerificationTest CineSlate_M2_E2E_IntegrationTest `
  --wait 15
```

---

## Key Documentation
- **Data Dictionary (Schema + M2 Fields):** [docs/CineSlate360_Data_Dictionary.md](./docs/CineSlate360_Data_Dictionary.md)
- **Team & Contributor Guide:** [TEAM_HANDOVER.md](./TEAM_HANDOVER.md)
- **Milestone 1 Checklist:** [docs/Milestone_1_Final_Checklist.md](./docs/Milestone_1_Final_Checklist.md)
- **Milestone 2 Checklists & Reports:** [docs/Milestone_2_Final_Checklist.md](./docs/Milestone_2_Final_Checklist.md) | [docs/Milestone_2_Final_Implementation_Report.md](./docs/Milestone_2_Final_Implementation_Report.md) | [docs/Milestone_2_Final_Test_Report.md](./docs/Milestone_2_Final_Test_Report.md)
- **Milestone 3 Apex Handover (Esai Raghava):** [docs/Milestone_3_Esai_Raghava_Handover.md](./docs/Milestone_3_Esai_Raghava_Handover.md)
- **Milestone 4 Reports, Calendar & Capstone Completion:** [docs/Milestone_4_Final_Completion_Report.md](./docs/Milestone_4_Final_Completion_Report.md) | [docs/CineSlate360_Final_Capstone_Summary.md](./docs/CineSlate360_Final_Capstone_Summary.md) | [docs/Milestone_4_Screenshot_Guide.md](./docs/Milestone_4_Screenshot_Guide.md)
- **Screenshot Capture Guide:** [docs/Milestone_2_Screenshot_Guide.md](./docs/Milestone_2_Screenshot_Guide.md)
