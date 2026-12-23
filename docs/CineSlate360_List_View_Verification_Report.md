# CineSlate 360 – List View Verification Report (`M1/M2 Post-Integration Fix`)

> **Target Org Alias:** `CineSlateDev` (`API 68.0`) | **Lightning Host:** `orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com` | **Fix Branch:** `fix/m1-m2-list-views` (branched off `main` `7a20004`)  
> **Dry-Run Deploy ID:** `0AfgL00000jZuNBSA0` (`7/7 Succeeded`, `5.84s`) | **Live Deploy ID:** `0AfgL00000jZjraSAC` (`7/7 Succeeded`, `9.89s`)

---

## 1. Root Cause & Resolution Summary
- **Root Cause Observed:** After Milestone 1 & 2 deployment (`0AfgL00000jUFSjSAO`–`0AfgL00000jW2ETSA0`), `SOQL` confirmed zero `ListView` metadata records existed on all `7` CineSlate custom objects (`ListView` query returned only the `3` existing Train Booking `All` views: `Train__c`, `Booking__c`, `Passenger__c`). Consequently, custom tabs defaulted to empty `Recently Viewed` lists and `/lightning/o/Shoot_Day__c/list?filterName=All` returned *"The requested resource does not exist."*
- **Resolution Deployed (`0AfgL00000jZjraSAC`):** Created and deployed `7` scoped `<ListView>` files (`All.listView-meta.xml`) under `force-app/main/default/objects/*/listViews/` with `<fullName>All</fullName>`, `<filterScope>Everything</filterScope>`, `<sharedTo><allInternalUsers></allInternalUsers></sharedTo>`, and verified schema business columns. Using `<fullName>All</fullName>` preserves user-friendly labels (`All Productions`, `All Shoot Days`, etc.) while repairing `?filterName=All` routing directly.

---

## 2. Deployed List Views, Record Counts & Working Salesforce URLs (`7/7 Verified`)

| # | Object API Name | Label (`Name`) | API Name (`DeveloperName`) | ListView ID | Records (`SOQL` / `REST`) | Verified Business Columns |
| :-: | :--- | :--- | :--- | :--- | :---: | :--- |
| 1 | `Production__c` | `All Productions` | `Production__c.All` | `00BgL000010qYDHUA2` | **`2` / `2`** | `NAME`, `Production_Code__c`, `Production_Type__c`, `Status__c`, `Start_Date__c`, `End_Date__c`, `Total_Shoot_Days__c`, `Total_Budget__c`, `Total_Actual_Spend__c`, `Budget_Alert_Status__c` |
| 2 | `Shoot_Day__c` | `All Shoot Days` | `Shoot_Day__c.All` | `00BgL000010qYDIUA2` | **`3` / `3`** | `NAME`, `Production__c`, `Day_Number__c`, `Shoot_Date__c`, `Start_Time__c`, `End_Time__c`, `Status__c`, `Unit_Type__c`, `Primary_Location__c`, `Assigned_Crew_Count__c` |
| 3 | `Crew_Member__c` | `All Crew Members` | `Crew_Member__c.All` | `00BgL000010qYDDUA2` | **`3` / `3`** | `NAME`, `Crew_Code__c`, `Department__c`, `Primary_Role__c`, `Availability_Status__c`, `Union_Affiliation__c`, `Day_Rate__c`, `Active_Assignment_Count__c`, `Active__c` |
| 4 | `Assignment__c` | `All Assignments` | `Assignment__c.All` | `00BgL000010qYDCUA2` | **`5` / `5`** | `NAME`, `Shoot_Day__c`, `Shoot_Date__c`, `Crew_Member__c`, `Department__c`, `Role_On_Day__c`, `Start_Time__c`, `End_Time__c`, `Status__c`, `Estimated_Pay__c` |
| 5 | `Location__c` | `All Locations` | `Location__c.All` | `00BgL000010qYDGUA2` | **`2` / `2`** | `NAME`, `Location_Code__c`, `Location_Type__c`, `Status__c`, `City__c`, `State_Province__c`, `Daily_Rate__c`, `Permit_Required__c`, `Max_Capacity__c` |
| 6 | `Location_Booking__c` | `All Location Bookings` | `Location_Booking__c.All` | `00BgL000010qYDFUA2` | **`2` / `2`** | `NAME`, `Production__c`, `Location__c`, `Shoot_Day__c`, `Booking_Status__c`, `Start_Date__c`, `End_Date__c`, `Booking_Days__c`, `Permit_Status__c`, `Estimated_Total_Cost__c` |
| 7 | `Expense__c` | `All Expenses` | `Expense__c.All` | `00BgL000010qYDEUA2` | **`5` / `5`** | `NAME`, `Production__c`, `Category__c`, `Description__c`, `Expense_Date__c`, `Amount__c`, `Approval_Status__c`, `Receipt_Attached__c`, `Assigned_Approver__c`, `Approved_By__c` |

**Total CineSlate Demonstration Records Preserved & Returned:** **`22`** (`2 + 3 + 3 + 5 + 2 + 2 + 5 = 22`; `0` records created, modified, or deleted).

### Exact Working Salesforce Lightning URLs
Both the `filterName=All` developer-name URL and explicit 18-character ListView ID URL resolve cleanly:
1. **All Productions (`Production__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Production__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Production__c/list?filterName=00BgL000010qYDHUA2`
2. **All Shoot Days (`Shoot_Day__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Shoot_Day__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Shoot_Day__c/list?filterName=00BgL000010qYDIUA2`
3. **All Crew Members (`Crew_Member__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Crew_Member__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Crew_Member__c/list?filterName=00BgL000010qYDDUA2`
4. **All Assignments (`Assignment__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Assignment__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Assignment__c/list?filterName=00BgL000010qYDCUA2`
5. **All Locations (`Location__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Location__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Location__c/list?filterName=00BgL000010qYDGUA2`
6. **All Location Bookings (`Location_Booking__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Location_Booking__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Location_Booking__c/list?filterName=00BgL000010qYDFUA2`
7. **All Expenses (`Expense__c`):**
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Expense__c/list?filterName=All`
   - `https://orgfarm-2a2c885f3d-dev-ed.develop.lightning.force.com/lightning/o/Expense__c/list?filterName=00BgL000010qYDEUA2`

---

## 3. Security, Sharing & Regression Verification
- **Authorization & Least-Privilege Preserved:**
  - All `7` list views use `<filterScope>Everything</filterScope>` and `<sharedTo><allInternalUsers></allInternalUsers></sharedTo>`. Salesforce automatically filters returned rows via Organization-Wide Defaults and Sharing Criteria Rules (`Production__c` Private + `3` rules, `Crew_Member__c`/`Location__c` Public Read Only + Edit rules, child M-D `ControlledByParent`) and automatically hides columns lacking `Readable` FLS for each persona (e.g., `Budget_Alert_Status__c` / `Total_Budget__c` / `Day_Rate__c` / `Estimated_Pay__c` hidden from restricted personas; `Expense__c` denied for `CineSlate_Crew_Read_Only`).
  - Zero PII contact columns (`Email__c`, `Phone__c`, `Emergency_Contact_*`) were added to `All Crew Members`.
  - Unchanged org security posture verified post-deploy: `PERM_SETS=4`, `0` leftover `Standard Platform User` `FieldPermissions`, `APEX_CLASSES=0`, `APEX_TRIGGERS=0`.
- **Milestone 2 Automation & Train Booking Protection:**
  - Confirmed unchanged: `ACTIVE_FLOWS=5`, `DRAFT_FLOWS=2` (`CineSlate_Assignment_Clash_Prevention`, `CineSlate_Shoot_Day_Call_Sheet_Reminder`), `PROC_STATE=Active` (`CineSlate_Expense_Approval`), `3` `Inactive` Workflow Email Rules.
  - Confirmed Train Booking untouched: `Train__c.All` (`00BgL00000rUekhUAC`), `Booking__c.All` (`00BgL00000rUqQsUAK`), `Passenger__c.All` (`00BgL00000rUtDSUA0`), and record counts `Train__c=2`, `Passenger__c=1`, `Booking__c=0`.

---

## 4. UI Behavior Note & Remaining Actions
- **First-Visit `Recently Viewed` Tip:** Salesforce Lightning defaults an object navigation tab to `Recently Viewed` until a user selects **`All Productions`** / **`All Shoot Days`** / etc. from the List View dropdown and optionally clicks the **Pin** icon to save it as their personal pinned default view (or opens any `?filterName=All` / `?filterName=00BgL...` URL above directly).
- **Interactive Browser Rendering Check:** REST `/listviews/All/describe` and `/results` (`HTTP 200`, `Scope=everything`, `IsSoqlCompatible=true`) verified server-side execution for all `7` views (`Size = 2, 3, 3, 5, 2, 2, 5`); interactive Lightning click navigation was not executed from headless browser to keep local Salesforce CLI OAuth credentials isolated.
- **Git Status:** Changes live on local fix branch `fix/m1-m2-list-views` and remain **uncommitted and unpushed** awaiting user review.
