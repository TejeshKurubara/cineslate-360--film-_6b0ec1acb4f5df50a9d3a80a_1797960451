# CineSlate 360 – Milestone 3 Business Logic & Validation Design

---

## 1. Production Date Logic (`ProductionService`)
- **Date Range Invariant (`validateProductionDates` — `before insert`, `before update`):**
  - Rejects any `Production__c` where `Start_Date__c != null && End_Date__c != null && End_Date__c < Start_Date__c` with `CineSlateConstants.ERR_PROD_END_BEFORE_START` on `End_Date__c`.
  - Allows same-day productions (`Start_Date__c == End_Date__c`).
  - Leaves null date enforcement aligned with M1 validation rule `Require_Production_Core_Fields` (so FLS-restricted updates on partial contexts behave consistently).
- **Parent Date Narrowing Safeguard (`validateParentDateChangesAgainstShootDays` — `before update`):**
  - *Why Implemented:* M1's `Shoot_Day__c.Valid_Shoot_Date_Range` does not fire when a parent `Production__c` record is edited. Without this guard, shrinking `Production__c.End_Date__c` or pushing `Start_Date__c` forward orphans existing child `Shoot_Day__c` records outside the production schedule.
  - *Behavior:* Runs `1` `AggregateResult` SOQL (`MIN(Shoot_Date__c)`, `MAX(Shoot_Date__c)` grouped by `Production__c`) **only** when `Start_Date__c` or `End_Date__c` changes. Rejects `Start_Date__c > MIN(Shoot_Date__c)` and `End_Date__c < MAX(Shoot_Date__c)`, while accepting exact min/max boundaries and skipping SOQL completely for non-date edits.
  - *Boundary Scope Decisions:* Does **not** restrict `Location_Booking__c` dates (pre-shoot rigging/hold bookings outside filming dates may legitimately exist; no M1 invariant ties `Location_Booking__c` dates inside `Production__c` shooting dates) and does **not** add unrequested hard budget caps (`CineSlate_Production_Budget_Control` M2 Flow alerts remain intact).

---

## 2. Shoot Day Date & Window Logic (`CallSheetService`)
- **Parent Membership & Bounds (`validateShootDays` — `before insert`, `before update`):**
  - Ensures `Production__c` is populated and resolves cleanly.
  - Executes `1` bulk `Production__c` SOQL (`Start_Date__c`, `End_Date__c`) **only** on insert or when `Production__c` / `Shoot_Date__c` changes on update (zero SOQL on M2 `CineSlate_Shoot_Day_Call_Sheet_Reminder` flag updates or notes edits).
  - Rejects `Shoot_Date__c < Production__r.Start_Date__c` and `Shoot_Date__c > Production__r.End_Date__c`, while explicitly permitting exact boundary dates (`== Start_Date__c`, `== End_Date__c`).
- **DateTime Span & Overnight Support:**
  - Enforces `End_Time__c > Start_Time__c` using full `DateTime` values so legitimate overnight shoots crossing midnight (e.g., `Dec 20 21:00 -> Dec 21 04:30`) succeed cleanly without artificial same-day restrictions.
  - M2 Flows (`CineSlate_Shoot_Day_Prep`, `CineSlate_Shoot_Day_Call_Sheet_Reminder`) stay strictly separated in Flow without duplicating delivery logic in Apex.

---

## 3. Permanent Crew Double-Booking Prevention (`AssignmentService`)
- **Overlap Formula:** Evaluates full `DateTime` timestamps using strict open-interval inequality:
  $$\text{existingStart} < \text{proposedEnd} \quad \land \quad \text{existingEnd} > \text{proposedStart}$$
  - **Allowed:** Back-to-back shifts (`08:00–12:00` followed by `12:00–16:00`, where `12:00 < 12:00` is `false`), non-overlapping shifts on the same day or overnight, multi-crew simultaneous assignments, and any shifts marked `Cancelled` or `No-Show`.
  - **Blocked:** Identical windows, partial start/end overlaps, contained/covering windows, cross-production overlaps, cross-shoot-day overnight spillovers, same-transaction bulk duplicate assignments (`Trigger.new` vs `Trigger.new`), and reviving `Cancelled`/`No-Show` into an occupied slot.
- **Effective Multi-Record Update Handling (`before update`):**
  - Skips lock & SOQL completely when no active row changed `Crew_Member__c`, `Start_Time__c`, `End_Time__c`, or `Status__c` (e.g., `Notes__c` or rate edits).
  - Excludes **all** `Trigger.oldMap.keySet()` IDs from the persisted DB query (`Id NOT IN :triggerRecordIds`) while seeding unchanged active batch siblings first. Consequently:
    - Swapping `A1 (08:00–12:00 -> 12:00–16:00)` and `A2 (12:00–16:00 -> 08:00–12:00)` in one DML update **succeeds** (stale DB intervals do not cause false self/sibling rejections).
    - Cancelling `A1` and reassigning `A2` into `A1`'s freed window in one DML update **succeeds**.
    - Updating `A1` into `A2`'s active slot within one batch blocks `A1` cleanly.
  - Rejects `End_Time__c <= Start_Time__c` upfront so malformed records cannot pollute batch interval comparisons.
- **Concurrency & Private Sharing Guarantees (with Documented Limitations):**
  - Uses deterministic parent locking (`SELECT Id FROM Crew_Member__c WHERE Id IN :crewIdsToCheck WITH SYSTEM_MODE FOR UPDATE`) before reading overlapping rows so concurrent scheduling transactions targeting the same crew member serialize rather than reading stale empty slots simultaneously.
  - *Limitation:* Synchronous single-threaded Apex unit tests verify lock query execution (`locked=1`), while true parallel multi-user contention cannot execute concurrently inside one Apex `@IsTest` transaction (and sustained `>10s` lock contention surfaces Salesforce `UNABLE_TO_LOCK_ROW`).
  - *Cross-Production Visibility Finding:* Uses `without sharing` **AND `WITH SYSTEM_MODE`** on SOQL because live testing in API `68.0` proved `System.runAs` restricted-user contexts filtered `Assignment__c` when `WITH SYSTEM_MODE` was omitted; queries read only scheduling keys (`Id, Crew_Member__c, Start_Time__c, End_Time__c`) and emit a generic message exposing zero confidential Production details.
