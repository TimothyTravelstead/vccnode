# VCC Node Database Schema

## Schema Files

| File | Purpose |
|------|---------|
| `001_initial_schema.sql` | Creates new normalized schema (run first) |
| `002_migrate_from_volunteers.sql` | Migrates data from legacy volunteers table |
| `003_verify_migration.sql` | Verifies migration was successful |

## New Schema Overview

### Core Tables

```
users                    - User identity (username, password, name)
roles                    - Role definitions (volunteer, trainer, admin, etc.)
user_permissions         - Which roles each user can log in as
hotlines                 - Available hotlines (Youth, Senior, National)
```

### Session/State Tables (Audit Only)

```
sessions                 - Login/logout audit trail
training_assignments     - Trainer-trainee relationships
training_session_control - Who has call control in training
```

### Historical/Logging Tables

```
call_log                 - Call history
chat_log                 - Chat history
chat_messages            - Chat message archive
schedule_templates       - Recurring shift schedules
schedule_overrides       - Schedule exceptions
blocked_callers          - Blocked phone numbers
caller_history           - Repeat caller tracking
instant_messages         - Volunteer-to-volunteer messages
```

## Migration Process

### Prerequisites

1. New Node.js system fully tested with new schema
2. Access to both old database (hrbnxbfdau) and new database (vccnode)
3. Maintenance window scheduled (no users logged in)

### Steps

```bash
# 1. Create new schema (if not already done)
mysql -u root -p vccnode < 001_initial_schema.sql

# 2. Edit migration script to set correct source database name
#    Default is 'hrbnxbfdau' - change if different

# 3. Run migration
mysql -u root -p vccnode < 002_migrate_from_volunteers.sql

# 4. Verify migration
mysql -u root -p vccnode < 003_verify_migration.sql

# 5. Test login with migrated user
curl -X POST http://localhost:3000/api/identity/login \
  -H "Content-Type: application/json" \
  -d '{"username":"ExistingUser","password":"theirpassword","role":"volunteer"}'
```

### What Gets Migrated

| Old Field | New Location | Notes |
|-----------|--------------|-------|
| `UserId` | `users.id` | Preserved for foreign key consistency |
| `UserName` | `users.username` | |
| `Password` | `users.password_hash` | Supports both SHA1 and bcrypt |
| `FirstName` | `users.first_name` | |
| `LastName` | `users.last_name` | |
| `Office` | `users.office_code` | |
| `Desk` | `users.desk_code` | |
| `skypeID` | `users.skype_id` | |
| `PreferredHotline` | `users.preferred_hotline_id` | Mapped to hotlines table |
| `Trainer=1` | `user_permissions` row with role='trainer' | |
| `Trainee=1` | `user_permissions` row with role='trainee' | |
| `AdminUser=1` | `user_permissions` row with role='admin' | |
| `groupChatMonitor=1` | `user_permissions` row with role='gc_monitor' | |
| `resourceAdmin=1` | `user_permissions` row with role='resource_admin' | |
| `ResourceOnly=1` | `user_permissions` row with role='resource_only' | |

### What Does NOT Get Migrated

These fields were session state in the old system and are now handled in-memory:

- `LoggedOn` - Now tracked by WebSocket connection
- `OnCall` - Now tracked by callManager
- `ChatOnly` - Now tracked by connectionManager
- `Active1`, `Active2` - Now tracked by chatManager
- `Ringing`, `IncomingCallSid` - Now tracked by callManager
- `CallCity`, `CallState`, `CallZip` - Now tracked per-call in callManager
- `TraineeID` - Now in `training_assignments` table
- `Muted` - Now tracked per-call in callManager

## Rollback

If migration fails, the new schema can be dropped without affecting the old system:

```sql
-- DANGER: This deletes all data in new schema
DROP DATABASE vccnode;
CREATE DATABASE vccnode;
-- Then re-run 001_initial_schema.sql
```

The old volunteers table is never modified by the migration.

## Schema Comparison

### Old: Single Table (volunteers)

```
┌─────────────────────────────────────┐
│            volunteers               │
├─────────────────────────────────────┤
│ UserId (PK)                         │
│ UserName                            │
│ Password                            │
│ FirstName, LastName                 │
│ LoggedOn (session state)            │
│ OnCall, Muted (call state)          │
│ Active1, Active2 (chat state)       │
│ Trainer, Trainee, Admin... (perms)  │
│ TraineeID (comma-separated!)        │
│ CallCity, CallState, CallZip        │
│ ... 40+ columns mixed together      │
└─────────────────────────────────────┘
```

### New: Normalized Tables

```
┌──────────────┐     ┌──────────────┐
│    users     │     │    roles     │
├──────────────┤     ├──────────────┤
│ id (PK)      │     │ id (PK)      │
│ username     │     │ code         │
│ password_hash│     │ name         │
│ first_name   │     │ capabilities │
│ last_name    │     └──────────────┘
└──────┬───────┘            │
       │                    │
       │    ┌───────────────┘
       │    │
       ▼    ▼
┌──────────────────┐
│ user_permissions │
├──────────────────┤
│ user_id (FK)     │
│ role_id (FK)     │
│ granted_at       │
└──────────────────┘

Session state: In-memory (connectionManager)
Call state: In-memory (callManager)
Chat state: In-memory (chatManager)
```
