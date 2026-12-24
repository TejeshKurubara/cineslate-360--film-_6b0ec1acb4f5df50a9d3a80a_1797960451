# CineSlate 360 – Preserved Milestone 2 Verification Test Suites

This directory stores Tejesh Kurubara's automated Apex verification test suites **outside** `force-app/` (per [sfdx-project.json](../../sfdx-project.json)) so `CineSlateDev` maintains `0` deployed custom Apex classes prior to Esai Raghava's **Milestone 3** Apex trigger/service class development.

## Preserved Test Suites

| Class Name | Scope Verified | Last Dry-Run Deploy ID & Result |
| :--- | :--- | :--- |
| [CineSlate_M2C_FlowVerificationTest.cls](./classes/CineSlate_M2C_FlowVerificationTest.cls) | All 4 active M2C Flows (`Email Normalization`, `Production Budget Control`, `Shoot Day Prep`, `Expense Submission Prep`), `100`-row Crew bulk, `30`-Expense roll-up bulk, `25`-Expense submission bulk, M1 VRs, 4-Persona `USER_MODE` FLS, Reminder `Active` / Clash Prevention `Draft`, Train Booking check | `0AfgL00000jbQZYSA2` (`5/5 Passed`, post-activation) |
| [CineSlate_M2D_ApprovalVerificationTest.cls](./classes/CineSlate_M2D_ApprovalVerificationTest.cls) | `CineSlate_Expense_Approval` Submit, Missing Receipt, Deactivated Approver, Recall, Locking (`ENTITY_IS_LOCKED`), Unlocking, Rejection/Resubmit stale data clearing, Approval History (`ActorId`), Missing History safety, `renderStoredEmailTemplate`, Call Sheet filtering/missing-recipient guard | `0AfgL00000jbQZYSA2` (`4/4 Passed`, post-activation) |
| [CineSlate_M2_E2E_IntegrationTest.cls](./classes/CineSlate_M2_E2E_IntegrationTest.cls) | Complete 7-Scenario M1 + M2 E2E integration (Production Planning, Crew Mgmt, Expense Approval, Budget Control thresholds/reset, Shoot Day Reminder + all `5` Email Templates, 4-Persona Security, Regression) | `0AfgL00000jbQZYSA2` (**All 3 suites combined: `10/10 Passed`, `0` Failed**) |
| [CineSlate_CallSheetEmail_VerifyTest.cls](./classes/CineSlate_CallSheetEmail_VerifyTest.cls) | Deliverable #4 Phase B verification: 4 `Shoot_Day__c.Call_Sheet_Email_*` fields, 4-persona `WITH USER_MODE` / `AccessLevel.USER_MODE` FLS, `Draft` Flow definitions, Bell `v5` & Crew Normalization coexistence, `150+` `Task` ledger capacity, zero outbound emails | `0AfgL00000jlzxNSAQ` (**All 4 suites combined: `13/13 Passed`, `0` Failed**) |

## Repeatable Execution Instructions (Zero Org Pollution)

Run any suite using Salesforce CLI **`--dry-run --test-level RunSpecifiedTests`** so Apex classes and synthetic `.invalid` test records roll back automatically without leaving code or records in `CineSlateDev`:

```powershell
# Optional Windows Node DNS safety for sf CLI
$env:NODE_OPTIONS='--dns-result-order=ipv4first'

# Run all 4 Milestone 2 & Deliverable #4 verification classes together (zero Apex persisted, zero outbound emails)
sf project deploy start -o CineSlateDev --dry-run `
  --source-dir verification/tests/classes `
  --test-level RunSpecifiedTests `
  --tests CineSlate_CallSheetEmail_VerifyTest CineSlate_M2C_FlowVerificationTest CineSlate_M2D_ApprovalVerificationTest CineSlate_M2_E2E_IntegrationTest `
  --wait 15
```

> **Note on Asynchronous Flow Testing:** Record-Triggered Flow `scheduledPaths` (`CineSlate_Expense_Approval_Sync`) do not execute inside Apex `Test.stopTest()` rollback tests. Post-commit `ProcessInstanceStep.ActorId` and `Rejection_Reason__c` sync was separately verified end-to-end on isolated synthetic records (`M2D-ASYNC-TMP` and `EMAIL-TMP`) that were deleted and purged (`REMAINING_* = 0`).
