# CineSlate 360 — Deliverable #4 Screenshot Guide (Call-Sheet Email Automation)

Use this checklist in **Setup** and **CineSlate 360** Lightning Experience to capture submission evidence for **SkillWallet Deliverable #4 — Call-Sheet Automation**:

1. **Flow Builder — Scheduled Path (`CineSlate_Shoot_Day_Call_Sheet_Email`):**
   - Navigate to **Setup -> Process Automation -> Flows -> CineSlate Shoot Day Call Sheet Email**.
   - Switch to **Auto-Layout** and fit canvas to screen, clearly showing the **Start** element (`Shoot_Day__c`, `Status__c = Scheduled`, `Call_Sheet_Email_Sent__c = false`, `Start_Time__c != null`) and the **`Send Call Sheet Email 24 Hours Before` (`-24 Hours` before `Start_Time__c`)** Scheduled Path branch + `Send_Call_Sheet_Batch_Final` / `Mark_Email_Dispatched_Success`.
2. **Flow Builder — Before-Save Companion (`CineSlate_Call_Sheet_Email_Prep`):**
   - Navigate to **Setup -> Process Automation -> Flows -> CineSlate Call Sheet Email Prep**.
   - Capture canvas showing the three lifecycle paths (`Rescheduled or Updated Future Shoot`, `Moved Away From Scheduled`, `Entered Scheduled Queue`).
3. **Flow Builder — Late Crew Assignment Flow (`CineSlate_Assignment_Late_Call_Sheet_Email`):**
   - Navigate to **Setup -> Process Automation -> Flows -> CineSlate Assignment Late Call Sheet Email**.
   - Capture the After-Save `Assignment__c` trigger canvas calling **`CallSheetEmailDispatcher`** (with status `Inactive`/`Draft` until permanent activation).
4. **Flows List View (Active + Preserved + Draft Flows):**
   - In **Setup -> Process Automation -> Flows**, filter/search `CineSlate`.
   - Capture the list proving `CineSlate_Shoot_Day_Call_Sheet_Reminder` (Scheduled Bell v5, Active), `CineSlate_Shoot_Day_Prep` (Active), and all `3` Call-Sheet Email Flows (**Active**) alongside `CineSlate_Assignment_Clash_Prevention` (Inactive/Draft).
5. **Object Manager — `Shoot_Day__c` Fields & Permission Sets:**
   - **Setup -> Object Manager -> Shoot Day -> Fields & Relationships**: capture `Call_Sheet_Email_Sent__c`, `Call_Sheet_Email_Sent_At__c`, `Call_Sheet_Email_Recipient_Count__c`, `Call_Sheet_Email_Status__c` alongside preserved `Call_Sheet_Reminder_Sent__c`.
   - Capture **Shoot Day Layout** section (`Calculations & Summaries`) and Field-Level Security / Permission Set table (`CineSlate_Production_Admin` vs `CineSlate_Crew_Read_Only`).
6. **Phase C Live Dispatch Evidence *(Confirmed in Gmail; CS-EMAIL-TMP purged after verification)*:**
   - Redacted screenshot of the received **Gmail** call-sheet email (`[CONTROLLED TEST] CineSlate 360 Call Sheet: CS-EMAIL-TMP Controlled Shoot Day on 2026-12-25`) confirming Production, Shoot Day, Date, Call/End times, Location, Instructions, Salesforce link, and BCC privacy.
   - Reference [Deliverable_4_Phase_C_Live_Test_Report.md](./Deliverable_4_Phase_C_Live_Test_Report.md) for `Shoot_Day__History` (`2026-12-24T09:34:50Z`), Ledger `Task` (`00TgL00000HQkevUAD`), and `RunLocalTests` (`707gL00001oUPnY`, `29/29` passed, `95%` coverage).
