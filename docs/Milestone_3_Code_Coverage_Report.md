# CineSlate 360 – Milestone 3 Code Coverage Report

> **Target Org:** `CineSlateDev` (`API 68.0`) | **Test Run ID:** `707gL00001oCP4M` | **Official Minimum Required:** `75%` | **Engineering Target:** `>= 90%`

---

## 1. Overall Org vs. CineSlate-Specific Coverage Summary

| Scope | Coverage Percentage | Details |
| :--- | :---: | :--- |
| **Overall Org-Wide Coverage (`ApexOrgWideCoverage`)** | **`98%`** | Live Tooling API result (`SELECT PercentCovered FROM ApexOrgWideCoverage`) across all non-test executable Apex lines in `CineSlateDev` |
| **Combined CineSlate M3 Production Apex** | **`98.62%` (`215 / 218` lines)** | `215` covered lines and `3` uncovered defensive lines across `7` Classes + `3` Triggers (excludes `@IsTest` helper `CineSlateTestDataFactory` & test suites per Salesforce rules) |

---

## 2. Per-Class & Per-Trigger Coverage (`ApexCodeCoverageAggregate`)

| Component API Name | Type | Covered Lines | Uncovered Lines | Coverage % | Uncovered Line Rationale |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **`AssignmentTrigger`** | Trigger | `1` | `0` | **`100%`** | Fully covered across insert & update |
| **`ProductionTrigger`** | Trigger | `1` | `0` | **`100%`** | Fully covered across insert & update |
| **`ShootDayTrigger`** | Trigger | `1` | `0` | **`100%`** | Fully covered across insert & update |
| **`AssignmentTriggerHandler`** | Class | `11` | `0` | **`100%`** | All trigger branches + non-before guard covered |
| **`ProductionTriggerHandler`** | Class | `12` | `0` | **`100%`** | All trigger branches + non-before guard covered |
| **`ShootDayTriggerHandler`** | Class | `11` | `0` | **`100%`** | All trigger branches + non-before guard covered |
| **`CallSheetService`** | Class | `33` | `0` | **`100%`** | All parent bounds, overnight & error branches covered |
| **`CineSlateConstants`** | Class | `5` | `0` | **`100%`** | Constants & blocking-status predicate covered |
| **`AssignmentService`** | Class | `105` | `1` | **`99%`** | Line `197` (`break;` early loop exit when sorted DB window starts at/after `candidate.End_Time__c` during multi-crew mixed queries) |
| **`ProductionService`** | Class | `35` | `2` | **`95%`** | Lines `52` & `72` (defensive unreachable `oldProd == null` when iterating `Trigger.oldMap` and `targetProd == null` after matching `AggregateResult` group key) |
| **Total Production Apex** | **10 Components** | **`215`** | **`3`** | **`98.62%`** | **Exceeds `75%` minimum & `90%` engineering target on every single class and trigger** |
