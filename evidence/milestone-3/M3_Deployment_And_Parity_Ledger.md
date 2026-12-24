# Milestone 3 Sanitized Deployment, Test, Coverage & Parity Evidence

> **Target Org Alias:** `CineSlateDev` (`Developer Edition`, `API 68.0`, `America/Los_Angeles`)  
> *(Sensitive Org IDs, usernames, and session URLs redacted.)*

## 1. Pre-Deploy Dry-Run (`0AfgL00000jeLDXSA2`) & Live Deployment (`0AfgL00000je6T1SAI`)
```text
Status: Succeeded
Deploy ID: 0AfgL00000je6T1SAI (Validated prior via 0AfgL00000jeLDXSA2)
Deploying Metadata: 15/15 Components Created (3 ApexTrigger, 12 ApexClass / 30 source files)
Running Tests: 17/17 Passing (100%), 0 Failed (Execution Time: 32076 ms, Total Elapsed: 36.19s)
```

## 2. Live Apex Test Execution & Coverage (`707gL00001oCP4M`)
```text
Test Run Id: 707gL00001oCP4M
Outcome: Passed | Tests Ran: 19 (17 test methods + 2 @TestSetup) | Pass Rate: 100% | Fail Rate: 0%
Test Execution Time: 25617 ms | Test Total Time: 28973 ms
Org Wide Coverage (ApexOrgWideCoverage): 98%

ApexCodeCoverageAggregate (215 Covered / 3 Uncovered = 98.62% M3 Production Apex):
- AssignmentTrigger          : 100% (  1 /  1)
- AssignmentTriggerHandler   : 100% ( 11 / 11)
- AssignmentService          :  99% (105 /106) [uncovered: line 197]
- CallSheetService           : 100% ( 33 / 33)
- CineSlateConstants         : 100% (  5 /  5)
- ProductionTrigger          : 100% (  1 /  1)
- ProductionTriggerHandler   : 100% ( 12 / 12)
- ProductionService          :  95% ( 35 / 37) [uncovered: lines 52, 72]
- ShootDayTrigger            : 100% (  1 /  1)
- ShootDayTriggerHandler     : 100% ( 11 / 11)
```

## 3. Post-Deploy M1/M2 Regression (`0AfgL00000jf20jSAA`) & Full Parity (`0AfgL00000jecKpSAI`)
```text
1) Preserved M1/M2 Regression (--dry-run --source-dir verification/tests/classes):
   Deploy ID: 0AfgL00000jf20jSAA | Status: Succeeded | Elapsed: 49.60s
   Test Results Summary: Passing: 10 | Failing: 0 | Total: 10 | Time: 46339 ms

2) Full Local-vs-Org Parity (--dry-run --source-dir force-app/main/default):
   Deploy ID: 0AfgL00000jecKpSAI | Status: Succeeded | Elapsed: 1m 46.96s
   Components: 236/236 (100%) Unchanged
```
