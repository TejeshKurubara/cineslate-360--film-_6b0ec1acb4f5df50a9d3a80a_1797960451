# CineSlate 360 – Interactive Shoot Calendar Technical Specification

> **Deliverable Mapping:** SkillWallet Deliverable #3 — *Shoot Calendar Interface*  
> **UI Bundle:** `c:cineSlateShootCalendar` | **Apex Controller:** `CineSlateCalendarController` (`with sharing`, `WITH USER_MODE`)

---

## 1. Functional Feature Matrix

| Capability | Implementation Detail | Verification Status |
| :--- | :--- | :--- |
| **Monthly & Weekly Views** | Header button-group toggles `viewMode` (`month` 6-week padded grid vs `week` 7-day Sunday–Saturday strip) | Verified in LWC & Apex `getCalendarData` (`0AfgL00000jkKLCSA2`) |
| **Date Navigation** | `Previous`, `Today` (snaps to server `todayIso`), `Next`, and `<lightning-input type="date">` Jump-to-Date selector | Verified |
| **Production Filter** | Populated dynamically from user-accessible `Production__c` rows (`WITH USER_MODE`) | Verified (`All Productions` + accessible records) |
| **Crew Member Filter** | Active `Crew_Member__c` options; excludes `Cancelled` and `No-Show` assignments when matching shoot days | Verified in `testWeeklyProductionCrewStatusAndSearchFilters` |
| **Shoot Status Filter** | Derived from `Shoot_Day__c.Status__c` Describe metadata (`Draft`, `Scheduled`, `In Progress`, `Wrapped`, `Postponed`, `Cancelled`) | Verified |
| **Search Filtering** | 300ms debounced search (`MAX_SEARCH_LENGTH = 100`) matching Shoot Name, Production, Location, Scenes, Unit Type, Status, Notes, Crew Name, Role, Department | Verified (`rain towers`, `'Photography'`, 115-char truncation, miss case) |
| **Overnight Shoot Handling** | Bounded query `(Start_Time__c < rangeEndDt AND End_Time__c > rangeStartDt)` catches cross-midnight shoots spilling into/out of visible range; `endDateKey = End_Time__c.addSeconds(-1).date()`; renders `"Overnight"` tag and continuation card on subsequent day | Verified against both synthetic `Jan 31 -> Feb 1` test and live `Dec 20` demo `Pier Overnight` (`CAL_DEC26: overnight=1`) |
| **Crew Details & Counts** | Card displays `activeCrewCount` badge (`Excludes Cancelled/No-Show`); clicking card/pressing `Enter` opens accessible SLDS modal showing full roster (including `Cancelled`/`No-Show` rows dimmed cleanly for audit context) | Verified (`ASN-00003 Confirmed` vs `ASN-00004 Cancelled`) |
| **Record Navigation** | SLDS `<button>` controls + `NavigationMixin.Navigate` (`standard__recordPage`) for Crew Members, Shoot Day, Production, Location | Verified (`0` `javascript:void(0)` links) |
| **Loading, Empty & Error States** | `<lightning-spinner>` overlay during wire updates, empty-filter slate banner with `Clear All Filters`, `AuraHandledException` message extraction alert | Verified |
| **Refresh Functionality** | Header `Refresh` calls `refreshApex` concurrently on context and event wire results | Verified |
| **Responsive Layout** | `7`-col desktop (`>=1024px`), compact tablet (`768px-1023px`), and stacked mobile agenda view (`<=767px`) hiding weekday grid strip & outside-month padding cells | Verified in CSS breakpoints |

---

## 2. Timezone & Scale Semantics

- **Server Timezone Synchronization:** `CineSlateCalendarController` computes `startDateKey`, `endDateKey`, `startTimeLabel`, and `endTimeLabel` in the running Salesforce user's timezone (`UserInfo.getTimeZone()`), eliminating browser-to-Salesforce DST drift.
- **Query Bounds & Limits:** Enforces `endDate >= startDate` and `daysBetween <= 95`; bounds SOQL results (`LIMIT 1000` Shoot Days, `LIMIT 2000` Assignments) and rejects invalid windows cleanly via `AuraHandledException`.
- **Percent Scale Alignment:** Command Center / Budget widgets respect Salesforce Formula(Percent) return scale (`4.00` = `4.00%`, `3.33` = `3.33%` observed live on `CineSlateDev`), rendering directly with `%` formatting rather than multiplying or feeding `0.033` ratios into `format-style="percent"`.
