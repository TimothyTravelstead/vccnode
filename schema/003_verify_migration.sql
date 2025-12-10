-- ============================================
-- VCC MIGRATION VERIFICATION
-- Run after migration to verify data integrity
-- ============================================

SET @source_db = 'hrbnxbfdau';

SELECT '=== MIGRATION VERIFICATION REPORT ===' AS status;

-- ============================================
-- COUNT COMPARISONS
-- ============================================

SELECT '--- Record Counts ---' AS section;

-- Compare user counts
SET @query = CONCAT('SELECT COUNT(*) INTO @source_count FROM ', @source_db, '.volunteers WHERE UserName IS NOT NULL AND UserName != ''''');
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT @source_count AS source_volunteers,
       (SELECT COUNT(*) FROM users) AS migrated_users,
       CASE
           WHEN @source_count = (SELECT COUNT(*) FROM users) THEN 'PASS'
           ELSE 'MISMATCH'
       END AS status;

-- ============================================
-- PERMISSION VERIFICATION
-- ============================================

SELECT '--- Permission Verification ---' AS section;

-- Trainer count comparison
SET @query = CONCAT('SELECT COUNT(*) INTO @source_trainers FROM ', @source_db, '.volunteers WHERE Trainer = 1');
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT 'Trainers' AS permission_type,
       @source_trainers AS source_count,
       (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'trainer') AS migrated_count,
       CASE
           WHEN @source_trainers = (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'trainer') THEN 'PASS'
           ELSE 'CHECK'
       END AS status;

-- Trainee count comparison
SET @query = CONCAT('SELECT COUNT(*) INTO @source_trainees FROM ', @source_db, '.volunteers WHERE Trainee = 1');
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT 'Trainees' AS permission_type,
       @source_trainees AS source_count,
       (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'trainee') AS migrated_count,
       CASE
           WHEN @source_trainees = (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'trainee') THEN 'PASS'
           ELSE 'CHECK'
       END AS status;

-- Admin count comparison
SET @query = CONCAT('SELECT COUNT(*) INTO @source_admins FROM ', @source_db, '.volunteers WHERE AdminUser = 1');
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT 'Admins' AS permission_type,
       @source_admins AS source_count,
       (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'admin') AS migrated_count,
       CASE
           WHEN @source_admins = (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'admin') THEN 'PASS'
           ELSE 'CHECK'
       END AS status;

-- GroupChat Monitor count comparison
SET @query = CONCAT('SELECT COUNT(*) INTO @source_gcmon FROM ', @source_db, '.volunteers WHERE groupChatMonitor = 1');
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SELECT 'GC Monitors' AS permission_type,
       @source_gcmon AS source_count,
       (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'gc_monitor') AS migrated_count,
       CASE
           WHEN @source_gcmon = (SELECT COUNT(*) FROM user_permissions up JOIN roles r ON up.role_id = r.id WHERE r.code = 'gc_monitor') THEN 'PASS'
           ELSE 'CHECK'
       END AS status;

-- ============================================
-- SAMPLE DATA CHECK
-- ============================================

SELECT '--- Sample User Comparison (first 5) ---' AS section;

SET @query = CONCAT('
SELECT v.UserName, v.FirstName, v.LastName,
       u.username AS new_username, u.first_name AS new_first, u.last_name AS new_last,
       CASE WHEN v.UserName = u.username AND v.FirstName = u.first_name THEN ''MATCH'' ELSE ''DIFF'' END AS status
FROM ', @source_db, '.volunteers v
JOIN users u ON v.UserId = u.id
LIMIT 5
');
PREPARE stmt FROM @query;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- ============================================
-- SUMMARY
-- ============================================

SELECT '--- Summary ---' AS section;

SELECT
    (SELECT COUNT(*) FROM users) AS total_users,
    (SELECT COUNT(*) FROM user_permissions) AS total_permissions,
    (SELECT COUNT(DISTINCT user_id) FROM user_permissions) AS users_with_roles,
    (SELECT COUNT(*) FROM users u LEFT JOIN user_permissions up ON u.id = up.user_id WHERE up.id IS NULL) AS users_without_roles;

SELECT '=== VERIFICATION COMPLETE ===' AS status;
