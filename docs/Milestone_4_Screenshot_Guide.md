# CineSlate 360 – Milestone 4 Manual Screenshot & Evidence Capture Guide

> **Org Alias:** `CineSlateDev` (`Standard` app: `CineSlate 360`) | **CLI Launch:** `sf org open -o CineSlateDev`  
> **Target Storage Folder:** [evidence/milestone-4/](../evidence/milestone-4/README.md)  
> *(All captures below require interactive authenticated Lightning UI login & MFA and remain `[ ] Pending Manual Capture` until saved locally. Zero screenshots have been fabricated.)*

---

## Consolidated Milestone 4 Screenshot Checklist (`14` Captures)

| # | Filename (`evidence/milestone-4/`) | Salesforce Lightning / Setup Navigation Path | Required Visual Proof | Status |
| :-: | :--- | :--- | :--- | :---: |
| 1 | `m4-01-command-center-top.png` | **App Launcher -> `CineSlate 360` -> `Command Center` tab** (top fold) | Hero banner, Quick Nav ribbon (`Productions`..`Dashboards`), 4 KPI cards (`Total: 2`, `Active: 2`, `Upcoming: 1`, `Assignments: 3`), Executive Budget Overview (`$600k`, `3.33%`) | `[ ] Pending Manual Capture` |
| 2 | `m4-02-command-center-calendar-month.png` | **`Command Center` tab** (scrolled to Calendar section, Month `December 2026`) | Interactive Shoot Calendar displaying `Dec 15` (`Wrapped`), **`Dec 20–21 Pier Overnight`**, and `Dec 28` (`Draft`) cards with status colors & crew chips | `[ ] Pending Manual Capture` |
| 3 | `m4-03-calendar-week-view.png` | **Calendar -> click `Week` button -> navigate to week of `Dec 20–26, 2026`** | 7-day Weekly view showing `Dec 20–21` overnight shoot spanning Sunday into Monday | `[ ] Pending Manual Capture` |
| 4 | `m4-04-calendar-filters-search.png` | **Calendar Filter Bar -> select Production `Midnight Horizon` + Search `"Pier"` or `"Elena"`** | Live filtered event count (`1 Shoot Day`, `1 Overnight`), working Reset link | `[ ] Pending Manual Capture` |
| 5 | `m4-05-calendar-crew-detail-modal.png` | **Click `CS360-TEST Day 02 - Pier Overnight` card** | Detail Modal showing call window, location, active crew count, Crew Roster (`Elena Voss Confirmed`, `Priya Nair Cancelled` dimmed), & record navigation buttons | `[ ] Pending Manual Capture` |
| 6 | `m4-06-executive-dashboard.png` | **`Dashboards` tab -> `All Folders` -> `CineSlate Executive & Finance Dashboards` -> `CineSlate Executive Dashboard`** | `4` KPIs + Utilization Gauge + Budget vs Actual + Production Status + Approval Pipeline + Shoot Days (logged-in viewer badge) | `[ ] Pending Manual Capture` |
| 7 | `m4-07-budget-monitoring-dashboard.png` | **`CineSlate Executive & Finance Dashboards` -> `CineSlate Budget Monitoring Dashboard`** | **SkillWallet Deliverable #5 proof**: Alert Gauge (`80%`/`100%`), Total & Pending Metrics, Budget vs Actual, Variance, Category Donut, Approval Pipeline | `[ ] Pending Manual Capture` |
| 8 | `m4-08-crew-scheduling-dashboard.png` | **`CineSlate Crew & Scheduling Dashboards` -> `CineSlate Crew Scheduling Dashboard`** | `4` Scheduling Metrics + Shoot Status Donut + Assignments by Production/Status + Crew Workload (zero budget/rate exposure) | `[ ] Pending Manual Capture` |
| 9 | `m4-09-finance-reports-folder.png` | **`Reports` tab -> `All Folders` -> `CineSlate Finance & Executive Reports`** + run `Production Budget vs Actual` | All `6` Finance reports visible, live report chart + summary table (`$600k` vs `$20k`) | `[ ] Pending Manual Capture` |
| 10 | `m4-10-scheduling-reports-folder.png` | **`Reports` tab -> `All Folders` -> `CineSlate Scheduling & Crew Reports`** + run `Shoot Day Status Breakdown` | All `5` Scheduling reports visible, zero financial fields | `[ ] Pending Manual Capture` |
| 11 | `m4-11-report-types-and-lwc-setup.png` | **Setup -> `Report Types`** & **Setup -> `Lightning Components`** | `5` deployed `CineSlate_*` Custom Report Types and `cineSlateShootCalendar` + `cineSlateCommandCenter` bundles | `[ ] Pending Manual Capture` |
| 12 | `m4-12-apex-test-coverage.png` | **Developer Console -> Tests tab -> `Test -> RunLocalTests`** (showing run `707gL00001oO6dv` or fresh local run) | `22/22` tests green (`0` failures), **`96%` Overall Coverage**, `CineSlateCalendarController` **`95%+`** | `[ ] Pending Manual Capture` |
| 13 | `m4-13-m2-call-sheet-and-workflow-audit.png` | **Setup -> `Flows` (`CineSlate_Shoot_Day_Call_Sheet_Reminder` `Active`, `CineSlate_Assignment_Clash_Prevention` `Inactive`)** + **`Workflow Rules` (`Expense_Notify_On_*` `Inactive`)** | Confirms Call Sheet Reminder schedule safety (`14:00 UTC` PST / `19:30 IST`) and inactive outbound expense email gates | `[ ] Pending Manual Capture` |
| 14 | `m4-14-train-booking-untouched.png` | **App Launcher -> `Train Booking Management`** + **Setup -> `Object Manager` (`Booking__c`)** | Confirms existing Train Booking app, objects, and flows remain 100% intact | `[ ] Pending Manual Capture` |
