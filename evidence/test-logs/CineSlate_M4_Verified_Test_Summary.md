# CineSlate 360 – Milestone 4 Verified Test Summary

> **Org:** `CineSlateDev` (`Developer Edition`, `API 68.0`) | **Verification Run Date:** `2026-12-24`

## 1. Test Suites Executed After Final M4 Deployment (`0AfgL00000jkKLCSA2`)

| Suite / Check | Job / Deploy ID | Result | Coverage / Key Observation |
| :--- | :---: | :---: | :--- |
| Pre-Deploy Full Dry-Run (`force-app/main/default` + 5 Apex Test Classes) | `0AfgL00000jk9pbSAA` | **Succeeded (`265/265`, `22/22`)** | `0` Component errors, `0` Test failures, `0` Coverage warnings |
| Scoped M4 Live Deployment (`34` Components + 5 Test Classes) | `0AfgL00000jkKLCSA2` | **Succeeded (`34/34`, `22/22`)** | All M4 Apex, LWCs, AppPage, Tab, App, PermSets, Report Types, Reports, Folders, Dashboards created/updated |
| Live `RunLocalTests` (`ProductionServiceTest`, `CallSheetServiceTest`, `AssignmentServiceTest`, `CineSlate_M3_IntegrationTest`, `CineSlateCalendarControllerTest`) | `707gL00001oO6dv` | **Passed (`22/22` test methods / `testsRan=25`, `0` Failures, `0` Skipped)** | **`96%` Org-Wide & Test Run Coverage (`577 / 598` lines)**; `CineSlateCalendarController` = **`362 / 380` (`95.26%`)** |
| Preserved M1/M2 Regression Suite (`verification/tests/classes` dry-run) | `0AfgL00000jkaY2SAI` | **Passed (`10/10`, `69,068 ms`)** | Zero regressions across M2 Flows, Expense Approval Process, Security, Roll-Ups & Train Booking |
| Non-Admin Report & Dashboard Folder Isolation Probe (`CineSlateM4SecRuntimeProbeTest` rolled-back) | `0AfgL00000jkQ5fSAE` | **Passed (`1/1`, `3,625 ms`)** | Verified `Finance` runs Finance+Sched reports & sees `3` Dashboards; `Scheduler` & `Crew Read Only` see `0` Finance reports/dashboards and throw exception on `runReport` of `Production_Budget_vs_Actual` |
| Live Anonymous Report, Calendar, Demo & Protection Audit (`m4_live_check.apex`) | Execute Anonymous (`22` SOQL) | **Success (`0` errors)** | `11/11` reports `allData=true`; `CC_LIVE` (`2` prods, `3.33%` util); `CAL_DEC26` (`3` shoots, `1` overnight); `22` demo rows & `Train Booking` intact; `TEMP_USERS=0` |
