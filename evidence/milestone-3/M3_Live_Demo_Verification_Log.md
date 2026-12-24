# Milestone 3 Live Functional Demonstration & Post-Cleanup Org State Log

> Executed directly against live `CineSlateDev` triggers via isolated `[M3-DEMO-TMP]` synthetic records (`delete` + `emptyRecycleBin` cleanup verified). *(Record IDs preserved only as short anonymized verification tokens or omitted where non-essential; zero real emails dispatched.)*

## 1. Live Scenarios A–E Output (`m3_live_demo.apex`)
```text
SCENARIO_A_VALID_ASSIGNMENT|Success=true
SCENARIO_B_CLASH_BLOCKED|Success=false|Err=Crew member is already scheduled on an overlapping active assignment during this time window.
SCENARIO_C_BACK_TO_BACK|Success=true
SCENARIO_D_DATE_GUARDS|BadProdBlocked=true|BadProdErr=Production End Date cannot be earlier than Start Date.|BadSdBlocked=true|BadSdErr=Shoot Date cannot be later than the parent Production End Date.|ParentNarrowBlocked=true|ParentNarrowErr=Production End Date cannot be moved earlier than an existing scheduled Shoot Day.
SCENARIO_E_LIVE_BULK|BatchSize=50|Saved=45|RejectedClashes=5|SOQLUsed=2
POST_CLEANUP_DEMO_CNT|Prod=2|ShootDay=3|Crew=3|Assignment=5|Location=2|LocBooking=2|Expense=5|Train=2|Passenger=1|Booking=0|TmpLeftover=0
```

## 2. Post-Deployment Read-Only Org State (`readonly_verify.apex`)
```text
ORG|Developer Edition|TZ=America/Los_Angeles
CNT|Production=2|Shoot_Day=3|Crew_Member=3|Assignment=5|Location=2|Location_Booking=2|Expense=5|Train=2|Passenger=1|Booking=0
FLOW|CineSlate_Assignment_Clash_Prevention|Active=false|Ver=1|Trigger=RecordBeforeSave
FLOW|CineSlate_Crew_Email_Normalization|Active=true|Ver=1|Trigger=RecordBeforeSave
FLOW|CineSlate_Expense_Approval_Sync|Active=true|Ver=1|Trigger=RecordAfterSave
FLOW|CineSlate_Expense_Submission_Prep|Active=true|Ver=2|Trigger=RecordBeforeSave
FLOW|CineSlate_Production_Budget_Control|Active=true|Ver=2|Trigger=RecordAfterSave
FLOW|CineSlate_Shoot_Day_Call_Sheet_Reminder|Active=true|Ver=5|Trigger=Scheduled
FLOW|CineSlate_Shoot_Day_Prep|Active=true|Ver=1|Trigger=RecordBeforeSave
FLOW|Passenger_Registration_Flow|Active=true|Ver=1|Trigger=null
CRON_COUNT=1
CRON|CineSlate_Shoot_Day_Call_Sheet_Reminder-5|State=WAITING|Prev=2026-12-23 14:00:33|Next=2026-12-24 14:00:00|Triggered=1|Expr=0 0 6 ? * * *
PROC|CineSlate_Expense_Approval|State=Active|Obj=Expense__c
EMAIL_TPL_COUNT=5
NOTIF_TYPE_COUNT=1
APPS|CineSlate=1|Train=1
LISTVIEWS|CineSlateAll=7|TrainAll=3
CUSTOM_PERM=1|APEX_CLASSES=12|APEX_TRIGGERS=3|PENDING_WORKITEMS=0|TEMP_ACTIVE_USERS=0|STD_PLAT_LEFTOVER_FP=0
```
