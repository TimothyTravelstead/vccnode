-- ============================================
-- VCC Node Initial Schema
-- WebSocket-as-Session Architecture
-- ============================================

-- ============================================
-- CORE IDENTITY TABLES
-- ============================================

-- Users table: identity only, no session state
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) DEFAULT NULL,
    phone VARCHAR(20) DEFAULT NULL,
    skype_id VARCHAR(40) DEFAULT NULL,
    preferred_hotline_id INT DEFAULT NULL,
    office_code CHAR(2) DEFAULT NULL,
    desk_code VARCHAR(6) DEFAULT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    INDEX idx_username (username),
    INDEX idx_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Roles: defines what each login type can do
CREATE TABLE roles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    description TEXT,
    can_take_calls BOOLEAN DEFAULT FALSE,
    can_take_chats BOOLEAN DEFAULT FALSE,
    can_monitor_groupchat BOOLEAN DEFAULT FALSE,
    can_train BOOLEAN DEFAULT FALSE,
    can_be_trained BOOLEAN DEFAULT FALSE,
    can_admin_users BOOLEAN DEFAULT FALSE,
    can_admin_resources BOOLEAN DEFAULT FALSE,
    can_view_resources BOOLEAN DEFAULT TRUE,
    sort_order INT DEFAULT 0,

    INDEX idx_code (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Seed roles
INSERT INTO roles (code, name, can_take_calls, can_take_chats, can_monitor_groupchat, can_train, can_be_trained, can_admin_users, can_admin_resources, sort_order) VALUES
('volunteer', 'Volunteer', TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, 1),
('trainer', 'Trainer', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, 2),
('trainee', 'Trainee', TRUE, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, 3),
('admin', 'Administrator', TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE, 4),
('admin_mini', 'Admin (Limited)', TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, 5),
('gc_monitor', 'GroupChat Monitor', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, 6),
('resource_admin', 'Resource Admin', FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 7),
('resource_only', 'Resource Only', FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 8);

-- User permissions: which roles a user CAN log in as
CREATE TABLE user_permissions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    granted_by INT DEFAULT NULL,
    granted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,

    UNIQUE KEY unique_user_role (user_id, role_id),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES roles(id),
    FOREIGN KEY (granted_by) REFERENCES users(id) ON DELETE SET NULL,

    INDEX idx_user (user_id),
    INDEX idx_active (user_id, is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- HOTLINES
-- ============================================

CREATE TABLE hotlines (
    id INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    phone_number VARCHAR(20),
    is_active BOOLEAN DEFAULT TRUE,

    INDEX idx_code (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Seed hotlines
INSERT INTO hotlines (code, name) VALUES
('youth', 'Youth Hotline'),
('senior', 'Senior Hotline'),
('national', 'National Hotline');

-- ============================================
-- SESSION AUDIT LOG
-- Written on login/logout, not read for auth
-- ============================================

CREATE TABLE sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    hotline_id INT DEFAULT NULL,
    is_chat_only BOOLEAN DEFAULT FALSE,
    login_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    logout_at TIMESTAMP NULL,
    logout_reason ENUM('manual', 'disconnect', 'timeout', 'forced', 'server_restart') DEFAULT NULL,

    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (role_id) REFERENCES roles(id),
    FOREIGN KEY (hotline_id) REFERENCES hotlines(id),

    INDEX idx_user (user_id),
    INDEX idx_login (login_at),
    INDEX idx_active (logout_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TRAINING
-- ============================================

-- Training assignments: which trainees are assigned to which trainer
CREATE TABLE training_assignments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    trainer_id INT NOT NULL,
    trainee_id INT NOT NULL,
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    unassigned_at TIMESTAMP NULL,

    FOREIGN KEY (trainer_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (trainee_id) REFERENCES users(id) ON DELETE CASCADE,

    INDEX idx_trainer (trainer_id),
    INDEX idx_trainee (trainee_id),
    INDEX idx_active (trainer_id, unassigned_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Training session control: who has call control
CREATE TABLE training_session_control (
    id INT AUTO_INCREMENT PRIMARY KEY,
    trainer_id INT NOT NULL,
    controller_id INT NOT NULL,
    controller_role ENUM('trainer', 'trainee') NOT NULL DEFAULT 'trainer',
    is_screen_sharing BOOLEAN DEFAULT FALSE,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY unique_trainer (trainer_id),
    FOREIGN KEY (trainer_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (controller_id) REFERENCES users(id) ON DELETE CASCADE,

    INDEX idx_trainer (trainer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- CALL LOGGING (Historical)
-- ============================================

CREATE TABLE call_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    call_sid VARCHAR(50) NOT NULL,
    volunteer_id INT NOT NULL,
    hotline_id INT,
    caller_phone VARCHAR(20),
    caller_city VARCHAR(50),
    caller_state VARCHAR(20),
    caller_zip VARCHAR(10),
    is_training_call BOOLEAN DEFAULT FALSE,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    answered_at TIMESTAMP NULL,
    ended_at TIMESTAMP NULL,
    duration_seconds INT DEFAULT NULL,
    end_reason VARCHAR(30) DEFAULT NULL,

    FOREIGN KEY (volunteer_id) REFERENCES users(id),
    FOREIGN KEY (hotline_id) REFERENCES hotlines(id),

    INDEX idx_call_sid (call_sid),
    INDEX idx_volunteer (volunteer_id),
    INDEX idx_date (started_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- CHAT LOGGING (Historical)
-- ============================================

CREATE TABLE chat_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    chat_id VARCHAR(30) NOT NULL,
    volunteer_id INT NOT NULL,
    hotline_id INT,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL,
    message_count INT DEFAULT 0,

    FOREIGN KEY (volunteer_id) REFERENCES users(id),
    FOREIGN KEY (hotline_id) REFERENCES hotlines(id),

    INDEX idx_chat (chat_id),
    INDEX idx_volunteer (volunteer_id),
    INDEX idx_date (started_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Chat messages
CREATE TABLE chat_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    chat_id VARCHAR(30) NOT NULL,
    sender_type ENUM('volunteer', 'caller') NOT NULL,
    sender_id INT DEFAULT NULL,
    message_text TEXT NOT NULL,
    sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (sender_id) REFERENCES users(id),

    INDEX idx_chat (chat_id),
    INDEX idx_sent (sent_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- VOLUNTEER SCHEDULING
-- ============================================

CREATE TABLE schedule_templates (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    day_of_week TINYINT NOT NULL,  -- 0=Sunday, 6=Saturday
    block INT NOT NULL,             -- 4-hour block (0-5)
    hotline_id INT,
    shift_type VARCHAR(15) DEFAULT NULL,
    shift_location VARCHAR(6) DEFAULT NULL,
    effective_from DATE DEFAULT NULL,
    effective_until DATE DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (hotline_id) REFERENCES hotlines(id),

    INDEX idx_user (user_id),
    INDEX idx_day_block (day_of_week, block)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Schedule overrides (additions/removals for specific dates)
CREATE TABLE schedule_overrides (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    override_date DATE NOT NULL,
    block INT NOT NULL,
    override_type ENUM('add', 'remove') NOT NULL,
    hotline_id INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (hotline_id) REFERENCES hotlines(id),

    UNIQUE KEY unique_override (user_id, override_date, block),
    INDEX idx_date (override_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- BLOCKED CALLERS
-- ============================================

CREATE TABLE blocked_callers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    phone_number VARCHAR(20) NOT NULL,
    block_type ENUM('admin', 'volunteer') NOT NULL,
    blocked_by INT NOT NULL,
    reason TEXT,
    blocked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NULL,
    is_active BOOLEAN DEFAULT TRUE,

    FOREIGN KEY (blocked_by) REFERENCES users(id),

    INDEX idx_phone (phone_number),
    INDEX idx_active (is_active, expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- CALLER HISTORY (for repeat caller identification)
-- ============================================

CREATE TABLE caller_history (
    id INT AUTO_INCREMENT PRIMARY KEY,
    unique_caller_id VARCHAR(80) NOT NULL,
    phone_number VARCHAR(20),
    name VARCHAR(50),
    notes TEXT,
    first_contact_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_contact_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    contact_count INT DEFAULT 1,

    UNIQUE KEY unique_caller (unique_caller_id),
    INDEX idx_phone (phone_number),
    INDEX idx_last_contact (last_contact_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- INSTANT MESSAGING (between volunteers)
-- ============================================

CREATE TABLE instant_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    from_user_id INT NOT NULL,
    to_user_id INT NOT NULL,
    message_text TEXT NOT NULL,
    sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP NULL,

    FOREIGN KEY (from_user_id) REFERENCES users(id),
    FOREIGN KEY (to_user_id) REFERENCES users(id),

    INDEX idx_to_user (to_user_id, read_at),
    INDEX idx_sent (sent_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
