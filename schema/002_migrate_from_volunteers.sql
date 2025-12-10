-- ============================================
-- VCC MIGRATION SCRIPT
-- Migrate data from legacy 'volunteers' table to new schema
--
-- Prerequisites:
--   1. Run 001_initial_schema.sql first
--   2. Have access to the old database (hrbnxbfdau or backup)
--   3. Schedule during maintenance window (no users logged in)
--
-- Usage:
--   mysql -u root -p vccnode < 002_migrate_from_volunteers.sql
-- ============================================

-- ============================================
-- CONFIGURATION
-- ============================================

-- Set the source database name (where volunteers table exists)
-- Change this if your source database has a different name
SET @source_db = 'hrbnxbfdau';

-- ============================================
-- PRE-MIGRATION CHECKS
-- ============================================

SELECT '=== PRE-MIGRATION CHECKS ===' AS status;

-- Check source table exists and get count
SET @check_query = CONCAT('SELECT COUNT(*) INTO @volunteer_count FROM ', @source_db, '.volunteers');
PREPARE stmt FROM @check_query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT CONCAT('Source volunteers table has ', @volunteer_count, ' records') AS info;

-- Check target tables are empty (safety check)
SELECT COUNT(*) INTO @existing_users FROM users;
SELECT COUNT(*) INTO @existing_permissions FROM user_permissions;

SELECT CONCAT('Target users table has ', @existing_users, ' records') AS info;
SELECT CONCAT('Target user_permissions table has ', @existing_permissions, ' records') AS info;

-- ============================================
-- MIGRATE USERS
-- ============================================

SELECT '=== MIGRATING USERS ===' AS status;

-- Insert users from volunteers table
-- Note: Password field is copied as-is (supports both SHA1 and bcrypt)
SET @migrate_users = CONCAT('
INSERT INTO users (id, username, password_hash, first_name, last_name,
                   preferred_hotline_id, office_code, desk_code, skype_id, is_active)
SELECT
    UserId,
    UserName,
    Password,
    FirstName,
    LastName,
    CASE PreferredHotline
        WHEN ''Youth'' THEN (SELECT id FROM hotlines WHERE code = ''youth'')
        WHEN ''youth'' THEN (SELECT id FROM hotlines WHERE code = ''youth'')
        WHEN ''Senior'' THEN (SELECT id FROM hotlines WHERE code = ''senior'')
        WHEN ''senior'' THEN (SELECT id FROM hotlines WHERE code = ''senior'')
        WHEN ''National'' THEN (SELECT id FROM hotlines WHERE code = ''national'')
        WHEN ''national'' THEN (SELECT id FROM hotlines WHERE code = ''national'')
        ELSE NULL
    END,
    Office,
    Desk,
    skypeID,
    1  -- All migrated users are active
FROM ', @source_db, '.volunteers
WHERE UserName IS NOT NULL AND UserName != ''''
');

PREPARE stmt FROM @migrate_users;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT ROW_COUNT() AS users_migrated;

-- ============================================
-- MIGRATE PERMISSIONS
-- ============================================

SELECT '=== MIGRATING PERMISSIONS ===' AS status;

-- Volunteer permission (most users have this)
SET @migrate_volunteer = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''volunteer''
AND (v.Volunteer = 1 OR v.Volunteer IS NULL)  -- Default to volunteer if not specified
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_volunteer;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('Volunteer permissions: ', ROW_COUNT()) AS migrated;

-- Trainer permission
SET @migrate_trainer = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''trainer''
AND v.Trainer = 1
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_trainer;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('Trainer permissions: ', ROW_COUNT()) AS migrated;

-- Trainee permission
SET @migrate_trainee = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''trainee''
AND v.Trainee = 1
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_trainee;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('Trainee permissions: ', ROW_COUNT()) AS migrated;

-- Admin permission
SET @migrate_admin = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''admin''
AND v.AdminUser = 1
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_admin;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('Admin permissions: ', ROW_COUNT()) AS migrated;

-- GroupChat Monitor permission
SET @migrate_gcmonitor = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''gc_monitor''
AND v.groupChatMonitor = 1
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_gcmonitor;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('GroupChat Monitor permissions: ', ROW_COUNT()) AS migrated;

-- Resource Admin permission
SET @migrate_resourceadmin = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''resource_admin''
AND v.resourceAdmin = 1
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_resourceadmin;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('Resource Admin permissions: ', ROW_COUNT()) AS migrated;

-- Resource Only permission
SET @migrate_resourceonly = CONCAT('
INSERT INTO user_permissions (user_id, role_id)
SELECT v.UserId, r.id
FROM ', @source_db, '.volunteers v
CROSS JOIN roles r
WHERE r.code = ''resource_only''
AND v.ResourceOnly = 1
AND v.UserName IS NOT NULL AND v.UserName != ''''
');
PREPARE stmt FROM @migrate_resourceonly;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SELECT CONCAT('Resource Only permissions: ', ROW_COUNT()) AS migrated;

-- ============================================
-- POST-MIGRATION VERIFICATION
-- ============================================

SELECT '=== POST-MIGRATION VERIFICATION ===' AS status;

-- Count totals
SELECT
    (SELECT COUNT(*) FROM users) AS total_users,
    (SELECT COUNT(*) FROM user_permissions) AS total_permissions,
    (SELECT COUNT(DISTINCT user_id) FROM user_permissions) AS users_with_permissions;

-- Permission breakdown
SELECT r.code, r.name, COUNT(up.id) AS user_count
FROM roles r
LEFT JOIN user_permissions up ON r.id = up.role_id
GROUP BY r.id
ORDER BY r.sort_order;

-- Users without any permissions (should be 0)
SELECT COUNT(*) AS users_without_permissions
FROM users u
LEFT JOIN user_permissions up ON u.id = up.user_id
WHERE up.id IS NULL;

-- ============================================
-- RESET AUTO_INCREMENT
-- ============================================

-- Ensure new users get IDs after migrated ones
SELECT MAX(id) INTO @max_user_id FROM users;
SET @reset_auto = CONCAT('ALTER TABLE users AUTO_INCREMENT = ', @max_user_id + 1);
PREPARE stmt FROM @reset_auto;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT CONCAT('Auto-increment set to ', @max_user_id + 1) AS info;

SELECT '=== MIGRATION COMPLETE ===' AS status;
