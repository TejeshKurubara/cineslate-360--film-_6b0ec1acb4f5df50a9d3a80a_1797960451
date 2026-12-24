# CineSlate 360 – Milestone 3 Manual Screenshot & UI Evidence Guide

> **Org Alias:** `CineSlateDev` (`orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com`) | **Automated CLI Launch:** `sf org open -o CineSlateDev`  
> **Target Storage Folder:** [evidence/milestone-3/](../evidence/milestone-3/README.md)  
> *(Zero fabricated screenshots. Because authenticated Salesforce Setup/Lightning UI captures require interactive owner/contributor login & MFA, save real `.png` captures using the filenames and paths below.)*

---

## Consolidated Milestone 3 Screenshot Checklist (`11` Captures)

| # | Target Filename (`evidence/milestone-3/`) | Exact Salesforce Setup / Lightning UI Navigation Path | Required Visual Proof | Status |
| :-: | :--- | :--- | :--- | :---: |
| 1 | `m3-01-apex-triggers.png` | **Setup (Gear) -> Quick Find: `Apex Triggers`** | `ProductionTrigger`, `ShootDayTrigger`, `AssignmentTrigger` (`Active`, API `68.0`, zero Train Booking edits) | `[ ] Pending Manual Capture` |
| 2 | `m3-02-apex-classes.png` | **Setup -> Quick Find: `Apex Classes`** (filter/view `CineSlate` / `Service` / `Handler` / `Test`) | All `12` M3 Apex Classes (`7` production/utility + `5` `@IsTest`/factory) | `[ ] Pending Manual Capture` |
| 3 | `m3-03-trigger-skeleton.png` | **Setup -> Apex Triggers -> `AssignmentTrigger`** (and/or Developer Console `File -> Open -> Triggers -> AssignmentTrigger`) | Thin `before insert, before update` trigger delegating cleanly to `AssignmentTriggerHandler.run()` | `[ ] Pending Manual Capture` |
| 4 | `m3-04-production-service.png` | **Setup -> Apex Classes -> `ProductionService`** | `validateProductionDates()` and `validateParentDateChangesAgainstShootDays()` (`AggregateResult` guard) + `95%` coverage | `[ ] Pending Manual Capture` |
| 5 | `m3-05-callsheet-service.png` | **Setup -> Apex Classes -> `CallSheetService`** | `validateShootDays()` parent date bounds, boundary dates, overnight `DateTime` span + `100%` coverage | `[ ] Pending Manual Capture` |
| 6 | `m3-06-assignment-service-clash.png` | **Setup -> Apex Classes -> `AssignmentService`** | `without sharing` + `WITH SYSTEM_MODE`, `FOR UPDATE` Crew lock, `startTime < end && endTime > start` check + `99%` coverage | `[ ] Pending Manual Capture` |
| 7 | `m3-07-valid-assignment-save.png` | **App Launcher -> `CineSlate 360` -> `Assignments` -> `New`** *(use a temp isolated `[M3-UI-TMP]` Production/Crew/Shoot Day & delete afterward so `CS_RECS=22` stays untouched)* | Successful save toast on valid Crew Assignment (`ASN-*` created) + back-to-back non-overlapping save | `[ ] Pending Manual Capture` |
| 8 | `m3-08-rejected-overlap-assignment.png` | **Same temp Crew & Shoot Day -> click `New` Assignment** -> enter overlapping `Start Time` / `End Time` -> click **Save** | Salesforce UI error banner displaying: *"Crew member is already scheduled on an overlapping active assignment during this time window."* | `[ ] Pending Manual Capture` |
| 9 | `m3-09-apex-test-execution.png` | **Developer Console (`Gear -> Developer Console`) -> `Test -> Run All`** (or `New Run` selecting `ProductionServiceTest`, `CallSheetServiceTest`, `AssignmentServiceTest`, `CineSlate_M3_IntegrationTest`) -> **Tests** tab | `17/17` Passing (`100%` green checkmarks, `0` Failures) | `[ ] Pending Manual Capture` |
| 10 | `m3-10-code-coverage.png` | **Developer Console -> Overall Code Coverage pane** (right side of **Tests** tab) + double-click `AssignmentService` / `CallSheetService` / `ProductionService` | `98%` Overall Coverage; `100%` Triggers/Handlers/`CallSheetService`/`CineSlateConstants`; `99%` `AssignmentService`; `95%` `ProductionService` | `[ ] Pending Manual Capture` |
| 11 | `m3-11-bulk-test-results.png` | **Developer Console -> Tests tab** expanded on `AssignmentServiceTest.testBulk200AssignmentsAndMixedPartialSuccess`, `ProductionServiceTest.testBulk200ProductionsAndPartialSuccess`, `CallSheetServiceTest.testBulk200ShootDaysAndPartialSuccess` + Setup **Flows** showing `CineSlate_Assignment_Clash_Prevention` `Inactive` | `200`-row bulk unit tests passing + `CineSlate_Assignment_Clash_Prevention` confirmed Inactive/`Draft` | `[ ] Pending Manual Capture` |
