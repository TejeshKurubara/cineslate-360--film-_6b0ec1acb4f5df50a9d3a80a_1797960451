# CineSlate 360 – Milestone 3 Apex Architecture

> **Target Org:** `CineSlateDev` (`API 68.0`) | **Deployment ID:** `0AfgL00000je6T1SAI` | **Org Apex Inventory:** `3` Triggers, `12` Classes (`7` Production/Utility + `5` Test/Factory)

---

## 1. Architectural Pattern (`Trigger -> Handler -> Service -> Constants`)
Each scheduled object uses a thin trigger restricted strictly to synchronous `before insert` and `before update` contexts, delegating to a stateless handler and bulkified service layer:

```text
Production__c  ──▶ ProductionTrigger (before insert/update)  ──▶ ProductionTriggerHandler  ──▶ ProductionService (with sharing)
Shoot_Day__c   ──▶ ShootDayTrigger   (before insert/update)  ──▶ ShootDayTriggerHandler    ──▶ CallSheetService  (with sharing)
Assignment__c  ──▶ AssignmentTrigger (before insert/update)  ──▶ AssignmentTriggerHandler  ──▶ AssignmentService (without sharing + WITH SYSTEM_MODE)
                                                                                                └─▶ CineSlateConstants (inherited sharing)
```

---

## 2. Deployed Metadata Inventory (`15` Components / `30` Source Files)

| Component Name | Type | Sharing Mode | Primary Responsibility |
| :--- | :---: | :---: | :--- |
| `ProductionTrigger` | Trigger | Default | Delegates `Production__c` `before insert` & `before update` events |
| `ShootDayTrigger` | Trigger | Default | Delegates `Shoot_Day__c` `before insert` & `before update` events |
| `AssignmentTrigger` | Trigger | Default | Delegates `Assignment__c` `before insert` & `before update` events |
| `ProductionTriggerHandler` | Class | `with sharing` | Routes `Trigger.isBefore` insert/update contexts for `Production__c` |
| `ShootDayTriggerHandler` | Class | `with sharing` | Routes `Trigger.isBefore` insert/update contexts for `Shoot_Day__c` |
| `AssignmentTriggerHandler` | Class | `with sharing` | Routes `Trigger.isBefore` insert/update contexts for `Assignment__c` |
| `ProductionService` | Class | `with sharing` | `Start_Date__c <= End_Date__c` validation & aggregate child `Shoot_Day__c` parent-narrowing guard |
| `CallSheetService` | Class | `with sharing` | Parent `Production__c` range validation, boundary handling, DateTime span & overnight safety |
| `AssignmentService` | Class | `without sharing` + `WITH SYSTEM_MODE` | Permanent crew double-booking prevention (DB + intra-batch + cross-production + `FOR UPDATE` Crew lock) |
| `CineSlateConstants` | Class | `inherited sharing` | Assignment non-blocking statuses (`Cancelled`, `No-Show`) and sanitized validation error messages |
| `CineSlateTestDataFactory` | `@IsTest` | Test Helper | Reusable synthetic user, sharing, Production, Crew, Shoot Day, Assignment, Location builders |
| `ProductionServiceTest` | `@IsTest` | Test (`SeeAllData=false`) | Production unit & 200-row bulk tests (`4` methods) |
| `CallSheetServiceTest` | `@IsTest` | Test (`SeeAllData=false`) | Shoot Day unit & 200-row bulk tests (`4` methods) |
| `AssignmentServiceTest` | `@IsTest` | Test (`SeeAllData=false`) | Assignment overlap, swap, privacy & 200-row bulk tests (`8` methods) |
| `CineSlate_M3_IntegrationTest` | `@IsTest` | Test (`SeeAllData=false`) | M1/M2/M3 coexistence & Train Booking preservation (`1` method) |

---

## 3. Milestone 2 Flow Coexistence Boundary
- **`CineSlate_Assignment_Clash_Prevention` remains `Draft` (`Active = false`):** Permanent synchronous crew double-booking prevention lives exclusively in `AssignmentTrigger` / `AssignmentService` so users never encounter duplicate errors, wasted Flow SOQL, or intra-batch gaps.
- **No Unrequested M4 Controllers/Endpoints:** Zero `@AuraEnabled` methods were introduced; Milestone 4 LWC command center controllers belong to Nitin Singh.
