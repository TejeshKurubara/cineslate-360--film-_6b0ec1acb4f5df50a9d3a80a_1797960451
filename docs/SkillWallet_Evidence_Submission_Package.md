# CineSlate 360 – SkillWallet Evidence Submission Package (`Milestones 1 & 2`)

> **Participant:** Tejesh Kurubara | **Milestones:** Milestone 1 & Milestone 2 | **Target Org:** `CineSlateDev` (`API 68.0`)  
> **Official SkillWallet-Connected Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451.git`  
> **Official Merged Baseline (`main` & `milestone-3`):** `601621f5637c90c0572fe8acffb517a1cbab43ba` *(plus closure documentation, verification, and permanent Scheduled Reminder activation on `chore/m1-m2-final-closure`)*

---

## 1. Repository & Branch Submission Links
- **GitHub Repository:** `https://github.com/TejeshKurubara/cineslate-360--film-_6b0ec1acb4f5df50a9d3a80a_1797960451`
- **Active Reference Branches:**
  - `main` — Verified Milestone 1 + Milestone 2 + `7` List Views (`601621f`, pending PR merge from `chore/m1-m2-final-closure`)
  - `milestone-1` — Frozen Milestone 1 reference (`2cb63c7`)
  - `milestone-2` — Milestone 2 feature baseline (`b204b6b`)
  - `milestone-3` — Synced baseline (`601621f`, fast-forward to `main` after closure PR merge for Esai Raghava's Milestone 3 Apex implementation)

---

## 2. Deliverable Mapping (`Code, Configuration, Verification & Docs`)

### Milestone 1 – Data Model, Security, Lightning UI & List Views
- **Objects & Fields (`force-app/main/default/objects/`):** `7` Custom Objects (`Production__c`, `Location__c`, `Crew_Member__c`, `Shoot_Day__c`, `Assignment__c`, `Expense__c`, `Location_Booking__c`), `108` M1 Custom Fields (`114` total post-M2B), `6` Master-Detail, `9` Lookups, `6` Roll-Up Summaries, `8` Formulas, `23` active Validation Rules, `7` `All` List Views.
- **Security & App:** `CineSlate_360` App (`10` tabs), `4` Permission Sets, `3` Public Groups (`0` temporary test members), `5` Sharing Criteria Rules, `1` Custom Permission (`CineSlate_Approve_Expenses`), `0` leftover `Standard Platform User` `FieldPermissions`.
- **Key Reports:** [CineSlate360_Data_Dictionary.md](./CineSlate360_Data_Dictionary.md), [Milestone_1_Functional_Test_Report.md](./Milestone_1_Functional_Test_Report.md), [Milestone_1_Security_Test_Report.md](./Milestone_1_Security_Test_Report.md), [CineSlate360_List_View_Verification_Report.md](./CineSlate360_List_View_Verification_Report.md), [Milestone_1_Final_Checklist.md](./Milestone_1_Final_Checklist.md).

### Milestone 2 – Workflow Automation & Expense Approval Process
- **Flows (`force-app/main/default/flows/` — `6 Active` / `1 Draft`):**
  - `6 Active`: `CineSlate_Crew_Email_Normalization` (`v1`), `CineSlate_Shoot_Day_Prep` (`v1`), `CineSlate_Expense_Submission_Prep` (`v2`), `CineSlate_Production_Budget_Control` (`v2`), `CineSlate_Expense_Approval_Sync` (`v1`), **`CineSlate_Shoot_Day_Call_Sheet_Reminder` (`v5`, `06:00 AM` LA Org TZ = `14:00 UTC` / `19:30 IST` PST; `NextFireTime = 2026-12-24T14:00:00.000+0000`, `0` duplicates, 2-pass idempotency verified)**
  - `1 Draft (Intentionally Gated)`: `CineSlate_Assignment_Clash_Prevention` (`v1`, permanently handed off to M3 Apex)
- **Native Expense Approval & Email Alerts:** `Expense__c.CineSlate_Expense_Approval` (`Active`), `Expense__c.workflow-meta.xml` (`10` Field Updates, `3` Workflow Alerts evaluated in isolated owner-authorized `[REDACTED-OWNER-INBOX]` Submit/Approve/Reject test and restored to `3` `Inactive` Workflow Rules via `0AfgL00000jbDKZSA2`), `CineSlate_Alert_Notification`, `5` Classic Text Email Templates (`CineSlate_Email_Templates`).
- **Preserved Tests & Ledger:** [verification/tests/README.md](../verification/tests/README.md) (`10/10` Passed via `0AfgL00000jbQZYSA2`, post-activation `221/221` dry-run via `0AfgL00000jboAQSAY`), [CineSlate_M1_M2_Verified_Test_Summary.md](../evidence/test-logs/CineSlate_M1_M2_Verified_Test_Summary.md), [CineSlate360_M1_M2_Final_Completion_Report.md](./CineSlate360_M1_M2_Final_Completion_Report.md), [Milestone_2_Final_Checklist.md](./Milestone_2_Final_Checklist.md).

---

## 3. Pre-Submission Portal Checklist for Tejesh
- [ ] Push (if authentication prompts manually), merge PR from `chore/m1-m2-final-closure` -> `main`, and fast-forward `milestone-3`.
- [ ] Confirm receipt of the `3` isolated Expense test emails (`EXP-00010` Submitted/Approved & `EXP-00011` Rejected) in `[REDACTED-OWNER-INBOX]` *(optional permanent Workflow Rule activation separately if desired)*.
- [ ] Capture and save UI `.png` screenshots into [evidence/milestone-1/](../evidence/milestone-1/README.md) and [evidence/milestone-2/](../evidence/milestone-2/README.md) per [CineSlate360_Consolidated_Screenshot_Checklist.md](./CineSlate360_Consolidated_Screenshot_Checklist.md).
- [ ] Submit SkillWallet portal links and screenshots; notify Esai Raghava to pull synchronized `milestone-3`.
