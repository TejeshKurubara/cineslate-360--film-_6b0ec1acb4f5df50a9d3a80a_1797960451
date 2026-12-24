# CineSlate 360 – Milestone 3 Unit & Integration Test Report

> **Live M3 Test Run ID:** **`707gL00001oCP4M`** (`CineSlateDev`, `100% Pass Rate`, `0 Failures`, Execution `25,617 ms` / Total `28,973 ms`)  
> **Post-Deploy M1/M2 Regression Run ID:** **`0AfgL00000jf20jSAA`** (`10/10 Passed`, `0 Failures`, `46,339 ms`)  
> **Isolation Guarantee:** `@IsTest(SeeAllData=false)` using synthetic `.invalid` users and fixtures (`0` dependencies on `22` demo rows; `0` emails dispatched).

---

## 1. Milestone 3 Automated Test Results (`17/17` Passed — Run `707gL00001oCP4M`)

| Test Class | Method | Outcome | Runtime (ms) | Scenarios Verified |
| :--- | :--- | :---: | :---: | :--- |
| `ProductionServiceTest` | `testValidSameDayAndInvalidProductionDates` | **Pass** | `126` | Valid range, same-day `Start == End`, `End < Start` rejection (`ERR_PROD_END_BEFORE_START`) |
| `ProductionServiceTest` | `testParentDateUpdateSafeguardAndBoundaryReschedule` | **Pass** | `287` | Parent `Start_Date__c` pushed past Shoot Day, `End_Date__c` pulled before Shoot Day, inverted update, exact boundary dates, `0` SOQL non-date update |
| `ProductionServiceTest` | `testBulk200ProductionsAndPartialSuccess` | **Pass** | `4858` | `200`-row mixed insert (`190/10`) in `0` SOQL + `190`-row extension update in `1` aggregate SOQL |
| `ProductionServiceTest` | `testDefensiveNullAndHandlerCoverage` | **Pass** | `56` | Null/empty lists, handler context guards |
| `CallSheetServiceTest` | `testBoundaryOvernightAndInvalidShootDays` | **Pass** | `427` | Exact `Start_Date__c` & `End_Date__c` boundaries, overnight `21:00–04:30 (+1d)`, before-start/after-end/`End <= Start` errors |
| `CallSheetServiceTest` | `testReschedulingNonDateUpdateAndPrepFlowCoexistence` | **Pass** | `351` | Notes-only update (`0` SOQL, flag preserved), valid future reschedule (`CineSlate_Shoot_Day_Prep` flag reset), out-of-range block |
| `CallSheetServiceTest` | `testBulk200ShootDaysAndPartialSuccess` | **Pass** | `2533` | `200`-row mixed batch (`190` saved, `10` rejected, `<= 2` SOQL) |
| `CallSheetServiceTest` | `testDefensiveNullAndHandlerCoverage` | **Pass** | `1483` | Null/missing `Production__c`, deleted non-existent `Production__c`, handler context guards |
| `AssignmentServiceTest` | `testValidMultiCrewBackToBackAndNonOverlapping` | **Pass** | `283` | Valid shift, multi-crew simultaneous, exact back-to-back before/after, non-overlapping shifts |
| `AssignmentServiceTest` | `testExistingConflictsPartialIdenticalContainmentAndOvernight` | **Pass** | `657` | Identical, head partial, tail partial, inner containment, outer covering, overnight clash, `End <= Start` error, overnight back-to-back valid |
| `AssignmentServiceTest` | `testSameTransactionCrossProductionAndCrossShootDayConflicts` | **Pass** | `589` | Intra-batch sibling clash (`Trigger.new` vs `Trigger.new`), cross-production clash, cross-shoot-day overnight spillover clash, partial success |
| `AssignmentServiceTest` | `testUpdatesResolutionSwapCrewChangeAndSelfExclusion` | **Pass** | `877` | Non-scheduling edit (`0` SOQL, no self-conflict), conflict move, back-to-back resolution, **multi-record batch time swap**, mixed unchanged/changed sibling batch, non-reparentable M-D guard + in-memory crew reassignment clash |
| `AssignmentServiceTest` | `testStatusesCancelledNoShowRevivalAndBatchReclaim` | **Pass** | `631` | `Cancelled` & `No-Show` overlap tolerance, reviving `No-Show -> Confirmed` rejection, **batch cancel + reclaim slot in one update** |
| `AssignmentServiceTest` | `testBulk200AssignmentsAndMixedPartialSuccess` | **Pass** | `6411` | `200`-row insert (`185` saved, `15` clashes blocked, `<= 4` SOQL) + `185`-row bulk update |
| `AssignmentServiceTest` | `testRestrictedSchedulerCrossProductionConflictGenericMessage` | **Pass** | `605` | `Scheduler` sees `0` assignments on unshared Private `ProdA`, blocked from double-booking via `ProdB` with generic message leaking zero confidential names/IDs |
| `AssignmentServiceTest` | `testDefensiveGuardsAndMissingCrewLock` | **Pass** | `784` | Null lists, incomplete fields, deleted `Crew_Member__c` lock empty branch |
| `CineSlate_M3_IntegrationTest` | `testM1M2M3CoexistenceAndTrainBookingPreservation` | **Pass** | `4659` | Verifies `CineSlate_Assignment_Clash_Prevention` remains `Draft`, `6` Active Flows, M2 Email Normalization + Shoot Day Prep + Budget Control (`Warning`), M3 date/clash triggers, roll-ups, and `Passenger_Registration_Flow` Active |

---

## 2. Preserved M1/M2 Regression Results (`10/10` Passed — `0AfgL00000jf20jSAA`)
Executed via non-persisted `--dry-run --test-level RunSpecifiedTests` **after** M3 Triggers were live in `CineSlateDev`:
- `CineSlate_M2C_FlowVerificationTest`, `CineSlate_M2D_ApprovalVerificationTest`, `CineSlate_M2_E2E_IntegrationTest`: **`10/10` Passing, `0` Failed (`46,339 ms`)**. Zero M1/M2 regression broken by M3 triggers.
