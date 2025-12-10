/**
 * Identity Service
 *
 * Handles user authentication and authorization.
 * Works with WebSocket-as-session architecture.
 */

const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const { query } = require('../../config/database');

/**
 * Verify password - supports both legacy SHA1 and bcrypt
 * Migrates SHA1 passwords to bcrypt on successful login
 */
async function verifyPassword(username, plainPassword) {
  const users = await query(
    `SELECT u.id, u.username, u.password_hash, u.first_name, u.last_name,
            u.preferred_hotline_id, u.is_active
     FROM users u
     WHERE u.username = ? AND u.is_active = TRUE`,
    [username]
  );

  if (users.length === 0) {
    return { success: false, error: 'Invalid credentials' };
  }

  const user = users[0];
  const storedPassword = user.password_hash;

  // Check if password is bcrypt (starts with $2)
  if (storedPassword && storedPassword.startsWith('$2')) {
    const match = await bcrypt.compare(plainPassword, storedPassword);
    if (!match) {
      return { success: false, error: 'Invalid credentials' };
    }
    return { success: true, user };
  }

  // Legacy SHA1 check and migration
  const sha1Hash = crypto.createHash('sha1').update(plainPassword).digest('hex');
  if (sha1Hash.toLowerCase() === storedPassword?.toLowerCase()) {
    // Migrate to bcrypt
    const bcryptHash = await bcrypt.hash(plainPassword, 10);
    await query(
      'UPDATE users SET password_hash = ? WHERE id = ?',
      [bcryptHash, user.id]
    );
    return { success: true, user, migrated: true };
  }

  return { success: false, error: 'Invalid credentials' };
}

/**
 * Get user's permissions (roles they can log in as)
 */
async function getUserPermissions(userId) {
  const permissions = await query(
    `SELECT r.code, r.name, r.can_take_calls, r.can_take_chats,
            r.can_monitor_groupchat, r.can_train, r.can_be_trained,
            r.can_admin_users, r.can_admin_resources
     FROM user_permissions up
     JOIN roles r ON up.role_id = r.id
     WHERE up.user_id = ? AND up.is_active = TRUE
     ORDER BY r.sort_order`,
    [userId]
  );

  return permissions;
}

/**
 * Check if user can log in as a specific role
 */
async function canLoginAsRole(userId, roleCode) {
  const [permission] = await query(
    `SELECT 1 FROM user_permissions up
     JOIN roles r ON up.role_id = r.id
     WHERE up.user_id = ? AND r.code = ? AND up.is_active = TRUE`,
    [userId, roleCode]
  );

  return !!permission;
}

/**
 * Get role details
 */
async function getRole(roleCode) {
  const [role] = await query(
    'SELECT * FROM roles WHERE code = ?',
    [roleCode]
  );
  return role || null;
}

/**
 * Get available trainees (for trainer login)
 * Returns users who have trainee permission but are not currently online
 */
async function getAvailableTrainees(connectionManager) {
  // Get all users with trainee permission
  const trainees = await query(
    `SELECT u.id, u.username, u.first_name, u.last_name
     FROM users u
     JOIN user_permissions up ON u.id = up.user_id
     JOIN roles r ON up.role_id = r.id
     WHERE r.code = 'trainee' AND up.is_active = TRUE AND u.is_active = TRUE
     ORDER BY u.last_name, u.first_name`
  );

  // Filter out those already online (if connectionManager provided)
  if (connectionManager) {
    return trainees.filter(t => !connectionManager.isUserOnline(t.id));
  }

  return trainees;
}

/**
 * Get hotlines
 */
async function getHotlines() {
  return await query(
    'SELECT id, code, name FROM hotlines WHERE is_active = TRUE ORDER BY name'
  );
}

/**
 * Build JWT payload for user
 */
function buildTokenPayload(user, role, permissions) {
  // Extract capability flags from role
  const capabilities = [];
  if (role.can_take_calls) capabilities.push('take_calls');
  if (role.can_take_chats) capabilities.push('take_chats');
  if (role.can_monitor_groupchat) capabilities.push('monitor_groupchat');
  if (role.can_train) capabilities.push('train');
  if (role.can_be_trained) capabilities.push('be_trained');
  if (role.can_admin_users) capabilities.push('admin_users');
  if (role.can_admin_resources) capabilities.push('admin_resources');
  if (role.can_view_resources) capabilities.push('view_resources');

  return {
    userId: user.id,
    username: user.username,
    firstName: user.first_name,
    lastName: user.last_name,
    role: role.code,
    capabilities,
    // Include all role codes user can switch to
    availableRoles: permissions.map(p => p.code)
  };
}

/**
 * Create training assignments
 */
async function createTrainingAssignments(trainerId, traineeIds) {
  if (!traineeIds || traineeIds.length === 0) return;

  for (const traineeId of traineeIds) {
    await query(
      `INSERT INTO training_assignments (trainer_id, trainee_id) VALUES (?, ?)`,
      [trainerId, traineeId]
    );
  }

  // Set initial control to trainer
  await query(
    `INSERT INTO training_session_control (trainer_id, controller_id, controller_role)
     VALUES (?, ?, 'trainer')
     ON DUPLICATE KEY UPDATE controller_id = ?, controller_role = 'trainer'`,
    [trainerId, trainerId, trainerId]
  );
}

/**
 * Clear training assignments on logout
 */
async function clearTrainingAssignments(trainerId) {
  await query(
    `UPDATE training_assignments SET unassigned_at = NOW()
     WHERE trainer_id = ? AND unassigned_at IS NULL`,
    [trainerId]
  );

  await query(
    'DELETE FROM training_session_control WHERE trainer_id = ?',
    [trainerId]
  );
}

/**
 * Get trainer for a trainee
 */
async function getTrainerForTrainee(traineeId) {
  const [assignment] = await query(
    `SELECT ta.trainer_id, u.username, u.first_name, u.last_name
     FROM training_assignments ta
     JOIN users u ON ta.trainer_id = u.id
     WHERE ta.trainee_id = ? AND ta.unassigned_at IS NULL`,
    [traineeId]
  );

  return assignment || null;
}

/**
 * Get trainees for a trainer
 */
async function getTraineesForTrainer(trainerId) {
  return await query(
    `SELECT ta.trainee_id, u.username, u.first_name, u.last_name
     FROM training_assignments ta
     JOIN users u ON ta.trainee_id = u.id
     WHERE ta.trainer_id = ? AND ta.unassigned_at IS NULL`,
    [trainerId]
  );
}

/**
 * Update password
 */
async function updatePassword(userId, newPassword) {
  const bcryptHash = await bcrypt.hash(newPassword, 10);
  await query(
    'UPDATE users SET password_hash = ? WHERE id = ?',
    [bcryptHash, userId]
  );
}

/**
 * Get user by ID
 */
async function getUserById(userId) {
  const [user] = await query(
    `SELECT id, username, first_name, last_name, email, phone,
            preferred_hotline_id, is_active
     FROM users WHERE id = ?`,
    [userId]
  );
  return user || null;
}

/**
 * Get user by username
 */
async function getUserByUsername(username) {
  const [user] = await query(
    `SELECT id, username, first_name, last_name, email, phone,
            preferred_hotline_id, is_active
     FROM users WHERE username = ?`,
    [username]
  );
  return user || null;
}

module.exports = {
  verifyPassword,
  getUserPermissions,
  canLoginAsRole,
  getRole,
  getAvailableTrainees,
  getHotlines,
  buildTokenPayload,
  createTrainingAssignments,
  clearTrainingAssignments,
  getTrainerForTrainee,
  getTraineesForTrainer,
  updatePassword,
  getUserById,
  getUserByUsername
};
