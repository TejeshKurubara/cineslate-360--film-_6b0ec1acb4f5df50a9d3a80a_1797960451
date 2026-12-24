# CineSlate 360 – Milestone 3 Bulkification & Governor Limit Report

> **Target Org:** `CineSlateDev` (`API 68.0`) | **Verified Across:** `200`-row `@IsTest` Bulk Batches (`707gL00001oCP4M`) & `50`-row Live Bulk Demo (`m3_live_demo`)

---

## 1. Bulk Design Principles Applied Across M3 Services
1. **Zero SOQL / Zero DML Inside Loops:** Every trigger/handler executes flat map/set collection before at most `1`–`2` batch queries per DML invocation, and attaches validation errors via `SObject.addError(...)` with `0` extra DML inside triggers.
2. **Early-Exit Dirty-Field Gating:**
   - `ProductionService.validateParentDateChangesAgainstShootDays` runs `0` SOQL on insert and `0` SOQL on non-date updates.
   - `CallSheetService.validateShootDays` skips `Production__c` SOQL whenever neither `Production__c` nor `Shoot_Date__c` changed (keeping scheduled M2 Flow `Call_Sheet_Reminder_Sent__c` updates free of Apex SOQL).
   - `AssignmentService.validateAssignments` skips both `FOR UPDATE` locking and overlap SOQL when no record changed `Crew_Member__c`, `Start_Time__c`, `End_Time__c`, or `Status__c` (rate/note edits cost `0` trigger SOQL).
3. **Constant Bounded Queries:**
   - `ProductionService` uses `GROUP BY Production__c` `AggregateResult` (`<= 200` summary rows regardless of child Shoot Day count).
   - `AssignmentService` bounds historical assignment lookup with **`Start_Time__c < :maxEnd AND End_Time__c > :minStart ORDER BY Start_Time__c ASC`** across `Crew_Member__c IN :crewIds` only, with sorted early-break termination (`w.startTime >= endDt -> break`).
4. **Partial-Success Preservation:** Row-level `addError()` permits `Database.insert(..., false)` / `Database.update(..., false)` callers to persist all valid records while failing only conflicting/invalid rows.

---

## 2. Measured Governor-Limit & Bulk Execution Telemetry

| Bulk Test / Live Scenario | Batch Composition | Outcome | Measured SOQL / Runtime |
| :--- | :--- | :--- | :--- |
| **`ProductionServiceTest.testBulk200ProductionsAndPartialSuccess`** (`707gL00001oCP4M`) | `200` Production insert (`190` valid + `10` inverted dates) followed by `190` date-extension updates | **`190` Saved, `10` Rejected / `190` Updated** | **`0` SOQL** on `200`-row insert; **`1` Aggregate SOQL** on `190`-row update (`4,858 ms` total method) |
| **`CallSheetServiceTest.testBulk200ShootDaysAndPartialSuccess`** (`707gL00001oCP4M`) | `200` Shoot Days (`190` valid within bounds + `10` past `End_Date__c`) | **`190` Saved, `10` Rejected** | **`1`–`2` total SOQL** across `200` rows (`2,533 ms` method) |
| **`AssignmentServiceTest.testBulk200AssignmentsAndMixedPartialSuccess`** (`707gL00001oCP4M`) | `200` Assignments (`185` valid back-to-back across multi-crew + `15` intentional clashes) followed by `185`-row non-overlapping time shift update | **`185` Saved, `15` Rejected / `185` Updated** | **`<= 4` SOQL** (`2` trigger SOQL + M2 roll-ups) across `200`-row insert and `185`-row update (`6,411 ms` total method) |
| **Live Scenario E (`m3_live_demo.apex`, non-test transaction)** | `50` live Assignments (`45` valid sequential 2h shifts + `5` intra-batch clashes) | **`45` Saved, `5` Rejected** | **`2` SOQL** (`Limits.getQueries()` delta across entire `50`-row DML batch) |
| **No-Op Scheduling Field Updates** (`ProductionService`, `CallSheetService`, `AssignmentService`) | Notes/Role edits without schedule field changes | **`100%` Passed, `0` self-clashes** | **`0` SOQL** (`Limits.getQueries()` delta = `0`) |
