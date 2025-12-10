# VCC Database Schema Improvement Plan

## Migration Strategy

**Approach**: Clean cutover - develop new system in test environment, migrate data once during cutover when testing is complete. No parallel operations or backward compatibility layers needed.

---

## Current Schema Analysis

### volunteers Table - Current Structure

```sql
CREATE TABLE `volunteers` (
  -- IDENTITY
  `UserId` int(11) NOT NULL AUTO_INCREMENT,        -- PK (numeric)
  `UserName` varchar(45) NOT NULL,                 -- Login username (string) - UNIQUE
  `Password` varchar(50) NOT NULL,                 -- Hashed password
  `FirstName` varchar(100) NOT NULL,
  `LastName` varchar(100) NOT NULL,
  `Type` int(11) NOT NULL,                         -- Legacy type classification

  -- SESSION STATE (changes on login/logout)
  `LoggedOn` int(11) NOT NULL,                     -- Current session status (0-9)
  `OnCall` int(11) NOT NULL,                       -- Currently on phone call
  `ChatOnly` int(11) NOT NULL,                     -- Chat-only mode
  `oneChatOnly` int(11) DEFAULT NULL,              -- Single chat limit
  `Muted` tinyint(1) DEFAULT NULL,                 -- Mute status
  `TraineeID` varchar(45) DEFAULT NULL,            -- Comma-separated trainee list

  -- CALL STATE (changes during calls)
  `Ringing` char(30) DEFAULT NULL,                 -- Current ringing status
  `IncomingCallSid` char(40) DEFAULT NULL,         -- Twilio call SID
  `CallCity` char(40) DEFAULT NULL,                -- Current caller city
  `CallState` varchar(20) DEFAULT NULL,            -- Current caller state
  `CallZip` char(7) DEFAULT NULL,                  -- Current caller ZIP

  -- CHAT STATE (changes during chats)
  `Active1` char(20) DEFAULT NULL,                 -- Active chat 1 ID
  `Active2` char(20) DEFAULT NULL,                 -- Active chat 2 ID
  `ChatInvite` char(20) DEFAULT NULL,              -- Pending chat invitation
  `IMSender` varchar(45) NOT NULL,                 -- IM sender flag
  `InstantMessage` text DEFAULT NULL,              -- GroupChat transfer message

  -- CONFIGURATION (rarely changes)
  `Office` char(2) NOT NULL,                       -- Office location
  `Desk` char(6) DEFAULT NULL,                     -- Desk/CallerType
  `Shift` int(11) DEFAULT NULL,                    -- Shift assignment
  `Hotline` int(11) NOT NULL,                      -- Assigned hotline
  `HotlineName` char(8) DEFAULT NULL,              -- Hotline display name
  `PreferredHotline` varchar(5) DEFAULT NULL,      -- Volunteer preference
  `skypeID` varchar(40) DEFAULT NULL,              -- Skype contact

  -- PERMISSION FLAGS (admin-set, persistent)
  `Trainer` tinyint(1) DEFAULT NULL,               -- Can login as trainer
  `Trainee` tinyint(1) DEFAULT NULL,               -- Can login as trainee
  `Monitor` tinyint(1) DEFAULT NULL,               -- Can monitor sessions
  `ResourceOnly` tinyint(1) DEFAULT NULL,          -- Resource-only access
  `AdminUser` tinyint(1) DEFAULT NULL,             -- Full admin permissions
  `Volunteer` tinyint(1) DEFAULT NULL,             -- Regular volunteer
  `AdminResources` tinyint(1) DEFAULT NULL,        -- Can admin resources
  `groupChatMonitor` tinyint(1) DEFAULT NULL,      -- Can monitor GroupChat
  `resourceAdmin` tinyint(1) DEFAULT NULL,         -- Resource admin

  PRIMARY KEY (`UserId`),
  UNIQUE KEY `UserID` (`UserName`),
  KEY `UserName` (`UserName`)
);
```

### Key Issues Identified

#### 1. Identity Confusion: UserId vs UserName
- `UserId` (INT) is the primary key
- `UserName` (VARCHAR) is what all other tables reference
- External tables use `userID` field name but store `UserName` value
- **Problem**: Constant confusion about which field to query

#### 2. Mixed Concerns in Single Table
The volunteers table combines:
- User identity (name, password)
- Session state (LoggedOn, OnCall, Muted)
- Active call state (CallSid, CallCity, CallState)
- Active chat state (Active1, Active2, ChatInvite)
- Configuration (Office, Desk, Hotline)
- Permissions (Trainer, Trainee, AdminUser, etc.)

#### 3. TraineeID Comma-Separated List
```sql
TraineeID varchar(45) -- stores "trainee1,trainee2,trainee3"
```
- No referential integrity
- Hard to query efficiently
- Limited by varchar(45) length
- Requires FIND_IN_SET() for lookups

#### 4. Redundant Permission Fields
- `AdminUser` + `AdminResources` + LoggedOn values 2,7,9 all indicate admin-type access
- `ResourceOnly` permission vs LoggedOn=5 vs LoggedOn=9 overlap
- No clear hierarchy or inheritance

#### 5. LoggedOn Overloaded Semantics
```
0 = Logged out
1 = Regular volunteer
2 = Full Admin (stealth in GroupChat)
4 = Trainer
5 = Resource Only
6 = Trainee
7 = Admin Mini
8 = GroupChat Monitor
9 = Resource Admin
```
- Mixes "login method" with "current role"
- Value 3 is skipped (historical?)
- Some values require additional permission checks

#### 6. Session State in User Table
- `LoggedOn`, `OnCall`, `Muted`, etc. are transient session data
- Stored directly on user record
- No session history, hard to audit
- Race conditions possible with concurrent updates

---

## Proposed Improved Schema

### Core Principles
1. **Separate concerns**: Identity, Permissions, Sessions, State
2. **Proper relationships**: Junction tables instead of comma-separated
3. **Clear naming**: Consistent conventions throughout
4. **Audit capability**: Track changes over time
5. **Backward compatibility**: Migration path from old schema

### New Table Structure

#### 1. users (replaces identity portion of volunteers)
```sql
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,        -- Longer for bcrypt
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) DEFAULT NULL,
    phone VARCHAR(20) DEFAULT NULL,
    skype_id VARCHAR(40) DEFAULT NULL,
    preferred_hotline VARCHAR(10) DEFAULT NULL,
    office_code CHAR(2) DEFAULT NULL,
    desk_code VARCHAR(6) DEFAULT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    INDEX idx_username (username),
    INDEX idx_active (is_active)
);
```

#### 2. roles (enumeration of login types)
```sql
CREATE TABLE roles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,           -- 'volunteer', 'trainer', 'admin', etc.
    name VARCHAR(50) NOT NULL,
    description TEXT,
    logged_on_value INT NOT NULL,               -- Maps to legacy LoggedOn values
    can_take_calls BOOLEAN DEFAULT FALSE,
    can_take_chats BOOLEAN DEFAULT FALSE,
    is_admin_type BOOLEAN DEFAULT FALSE,
    is_training_role BOOLEAN DEFAULT FALSE,
    sort_order INT DEFAULT 0,

    INDEX idx_code (code),
    INDEX idx_logged_on (logged_on_value)
);

-- Seed data matching legacy LoggedOn values
INSERT INTO roles (code, name, logged_on_value, can_take_calls, can_take_chats, is_admin_type, is_training_role) VALUES
('logged_out', 'Logged Out', 0, FALSE, FALSE, FALSE, FALSE),
('volunteer', 'Volunteer', 1, TRUE, TRUE, FALSE, FALSE),
('admin', 'Full Admin', 2, TRUE, TRUE, TRUE, FALSE),
('trainer', 'Trainer', 4, TRUE, TRUE, FALSE, TRUE),
('resource_only', 'Resource Only', 5, FALSE, FALSE, FALSE, FALSE),
('trainee', 'Trainee', 6, TRUE, TRUE, FALSE, TRUE),
('admin_mini', 'Admin Mini', 7, TRUE, TRUE, TRUE, FALSE),
('gc_monitor', 'GroupChat Monitor', 8, FALSE, FALSE, TRUE, FALSE),
('resource_admin', 'Resource Admin', 9, FALSE, FALSE, TRUE, FALSE);
```

#### 3. user_permissions (replaces boolean permission flags)
```sql
CREATE TABLE user_permissions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    granted_by INT DEFAULT NULL,                -- Admin who granted permission
    granted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NULL,                  -- Optional expiration
    is_active BOOLEAN DEFAULT TRUE,

    UNIQUE KEY unique_user_role (user_id, role_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES roles(id),
    FOREIGN KEY (granted_by) REFERENCES users(id) ON DELETE SET NULL,

    INDEX idx_user (user_id),
    INDEX idx_role (role_id),
    INDEX idx_active (is_active)
);
```

#### 4. sessions (replaces LoggedOn and session state)
```sql
CREATE TABLE sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    role_id INT NOT NULL,                       -- Role they logged in as
    token_hash VARCHAR(255) NOT NULL,           -- JWT token hash for validation
    hotline_id INT DEFAULT NULL,
    is_chat_only BOOLEAN DEFAULT FALSE,
    login_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_activity_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL,
    logout_at TIMESTAMP NULL,
    logout_reason VARCHAR(50) NULL,             -- 'manual', 'timeout', 'forced', etc.

    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES roles(id),

    INDEX idx_user (user_id),
    INDEX idx_active (logout_at),
    INDEX idx_token (token_hash),
    INDEX idx_expires (expires_at)
);
```

#### 5. training_assignments (replaces TraineeID comma-separated)
```sql
CREATE TABLE training_assignments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    trainer_id INT NOT NULL,
    trainee_id INT NOT NULL,
    session_id INT DEFAULT NULL,                -- Links to active session
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    unassigned_at TIMESTAMP NULL,

    UNIQUE KEY unique_active_assignment (trainer_id, trainee_id, unassigned_at),
    FOREIGN KEY (trainer_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (trainee_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE SET NULL,

    INDEX idx_trainer (trainer_id),
    INDEX idx_trainee (trainee_id),
    INDEX idx_active (unassigned_at)
);
```

#### 6. training_sessions (detailed training state)
```sql
CREATE TABLE training_sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    trainer_session_id INT NOT NULL,            -- Trainer's session
    room_id VARCHAR(100) NOT NULL,
    active_controller_id INT NOT NULL,          -- Who has call control
    controller_role ENUM('trainer', 'trainee') NOT NULL DEFAULT 'trainer',
    is_screen_sharing BOOLEAN DEFAULT FALSE,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL,

    FOREIGN KEY (trainer_session_id) REFERENCES sessions(id) ON DELETE CASCADE,
    FOREIGN KEY (active_controller_id) REFERENCES users(id),

    INDEX idx_trainer_session (trainer_session_id),
    INDEX idx_room (room_id),
    INDEX idx_active (ended_at)
);
```

#### 7. call_state (replaces call fields in volunteers)
```sql
CREATE TABLE call_state (
    id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    call_sid VARCHAR(50) NOT NULL,
    call_status ENUM('ringing', 'connected', 'on_hold', 'ended') NOT NULL,
    caller_city VARCHAR(50) DEFAULT NULL,
    caller_state VARCHAR(20) DEFAULT NULL,
    caller_zip VARCHAR(10) DEFAULT NULL,
    is_muted BOOLEAN DEFAULT FALSE,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    connected_at TIMESTAMP NULL,
    ended_at TIMESTAMP NULL,

    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,

    INDEX idx_session (session_id),
    INDEX idx_call_sid (call_sid),
    INDEX idx_status (call_status)
);
```

#### 8. chat_state (replaces chat fields in volunteers)
```sql
CREATE TABLE chat_state (
    id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    chat_id VARCHAR(30) NOT NULL,
    slot INT NOT NULL,                          -- 1 or 2 (replaces Active1/Active2)
    status ENUM('invited', 'active', 'ended') NOT NULL,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL,
    transfer_message TEXT DEFAULT NULL,         -- From GroupChat

    FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,

    UNIQUE KEY unique_session_slot (session_id, slot, ended_at),
    INDEX idx_session (session_id),
    INDEX idx_chat (chat_id)
);
```

---

## Migration Script (One-Time Cutover)

Run this migration script during cutover to transform old data to new schema:

```sql
-- ============================================
-- VCC DATABASE MIGRATION SCRIPT
-- Run once during cutover from PHP to Node.js
-- ============================================

-- 1. Seed role definitions
INSERT INTO roles (code, name, logged_on_value, can_take_calls, can_take_chats, is_admin_type, is_training_role) VALUES
('volunteer', 'Volunteer', 1, TRUE, TRUE, FALSE, FALSE),
('admin', 'Full Admin', 2, TRUE, TRUE, TRUE, FALSE),
('trainer', 'Trainer', 4, TRUE, TRUE, FALSE, TRUE),
('resource_only', 'Resource Only', 5, FALSE, FALSE, FALSE, FALSE),
('trainee', 'Trainee', 6, TRUE, TRUE, FALSE, TRUE),
('admin_mini', 'Admin Mini', 7, TRUE, TRUE, TRUE, FALSE),
('gc_monitor', 'GroupChat Monitor', 8, FALSE, FALSE, TRUE, FALSE),
('resource_admin', 'Resource Admin', 9, FALSE, FALSE, TRUE, FALSE);

-- 2. Migrate user identity data
INSERT INTO users (id, username, password_hash, first_name, last_name, office_code, desk_code, skype_id, preferred_hotline)
SELECT UserId, UserName, Password, FirstName, LastName, Office, Desk, skypeID, PreferredHotline
FROM volunteers;

-- 3. Migrate permissions (one row per permission per user)
-- Trainer permission
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'trainer'
WHERE v.Trainer = 1;

-- Trainee permission
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'trainee'
WHERE v.Trainee = 1;

-- Admin permission
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'admin'
WHERE v.AdminUser = 1;

-- GroupChat Monitor permission
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'gc_monitor'
WHERE v.groupChatMonitor = 1;

-- Resource Admin permission
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'resource_admin'
WHERE v.resourceAdmin = 1;

-- Resource Only permission
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'resource_only'
WHERE v.ResourceOnly = 1;

-- Volunteer permission (default for all active users)
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id FROM volunteers v
JOIN roles r ON r.code = 'volunteer'
WHERE v.Volunteer = 1;

-- 4. Note: Sessions, call_state, chat_state start empty
--    (no one is logged in at cutover moment)

-- 5. Verify migration
SELECT 'Users migrated:' as metric, COUNT(*) as count FROM users
UNION ALL
SELECT 'Permissions migrated:', COUNT(*) FROM user_permissions
UNION ALL
SELECT 'Roles seeded:', COUNT(*) FROM roles;
```

---

## Benefits of New Schema

| Aspect | Old Schema | New Schema |
|--------|------------|------------|
| **Identity clarity** | UserId vs UserName confusion | Single `id` with clear `username` |
| **Session tracking** | Single LoggedOn field | Full session history with timestamps |
| **Permissions** | 9 boolean flags | Normalized permission table |
| **Training relationships** | Comma-separated string | Proper junction table |
| **Call/Chat state** | Mixed in user row | Separate state tables |
| **Audit capability** | None | Built-in timestamps, history |
| **Query complexity** | FIND_IN_SET hacks | Standard JOINs |
| **Referential integrity** | None | Foreign keys throughout |
