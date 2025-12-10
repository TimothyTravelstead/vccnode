/**
 * Connection Manager
 *
 * In-memory state management for connected users.
 * WebSocket connection IS the session - no database polling.
 */

const { query } = require('../config/database');

// Connected users: userId → UserState
const connectedUsers = new Map();

// Socket to user mapping for quick lookup on disconnect
const socketToUser = new Map();

/**
 * @typedef {Object} UserState
 * @property {Set<string>} sockets - Set of socket IDs for this user
 * @property {number} userId - User's database ID
 * @property {string} username - Username
 * @property {string} firstName - First name
 * @property {string} lastName - Last name
 * @property {string} role - Current role code
 * @property {number} roleId - Role ID from database
 * @property {number|null} hotlineId - Current hotline
 * @property {boolean} isChatOnly - Chat only mode
 * @property {Object} permissions - Permission flags
 * @property {Date} loginAt - When user logged in
 * @property {number|null} sessionId - Database session ID (for audit)
 */

/**
 * Register a new connection
 * Called when WebSocket connects with valid JWT
 */
async function registerConnection(socket, user, loginOptions = {}) {
  // Role is at top level of user (JWT payload), not in loginOptions
  const role = user.role || loginOptions.role || 'volunteer';
  // Explicitly convert undefined to null for MySQL compatibility
  const hotlineId = loginOptions.hotlineId ?? null;
  const isChatOnly = loginOptions.isChatOnly ?? false;

  const userId = user.userId;
  const isNewLogin = !connectedUsers.has(userId);

  if (isNewLogin) {
    // First connection for this user - create state
    const roleData = await query('SELECT id FROM roles WHERE code = ?', [role || 'volunteer']);
    const roleId = roleData[0]?.id ?? null;

    // Write session to DB (audit trail only)
    // Ensure all values are null-safe for MySQL
    const sessionResult = await query(
      `INSERT INTO sessions (user_id, role_id, hotline_id, is_chat_only)
       VALUES (?, ?, ?, ?)`,
      [userId ?? null, roleId, hotlineId, isChatOnly ? 1 : 0]
    );

    connectedUsers.set(userId, {
      sockets: new Set([socket.id]),
      userId,
      username: user.username,
      firstName: user.firstName,
      lastName: user.lastName,
      role,
      roleId,
      hotlineId,
      isChatOnly,
      permissions: user.permissions || {},
      loginAt: new Date(),
      sessionId: sessionResult.insertId
    });
  } else {
    // Additional connection (new tab) - add socket to existing state
    connectedUsers.get(userId).sockets.add(socket.id);
  }

  // Map socket to user for disconnect handling
  socketToUser.set(socket.id, userId);

  return {
    isNewLogin,
    userState: connectedUsers.get(userId)
  };
}

/**
 * Unregister a connection
 * Called when WebSocket disconnects
 */
async function unregisterConnection(socketId, reason = 'disconnect') {
  const userId = socketToUser.get(socketId);
  if (!userId) return { wasLogout: false };

  socketToUser.delete(socketId);

  const userState = connectedUsers.get(userId);
  if (!userState) return { wasLogout: false };

  userState.sockets.delete(socketId);

  // Check if user has any remaining connections
  if (userState.sockets.size === 0) {
    // No more connections - user is logged out
    connectedUsers.delete(userId);

    // Update session record (audit trail)
    if (userState.sessionId) {
      await query(
        `UPDATE sessions SET logout_at = NOW(), logout_reason = ? WHERE id = ?`,
        [reason, userState.sessionId]
      );
    }

    return {
      wasLogout: true,
      userId,
      username: userState.username,
      role: userState.role
    };
  }

  return { wasLogout: false };
}

/**
 * Force logout a user
 * Called by admin or system
 */
async function forceLogout(userId, io, reason = 'forced') {
  const userState = connectedUsers.get(userId);
  if (!userState) return false;

  // Notify all sockets and disconnect them
  for (const socketId of userState.sockets) {
    const socket = io.sockets.sockets.get(socketId);
    if (socket) {
      socket.emit('force_logout', { reason });
      socket.disconnect(true);
    }
  }

  // State cleanup happens in disconnect handler
  // But we'll do it here too for immediate consistency
  connectedUsers.delete(userId);

  // Update session record
  if (userState.sessionId) {
    await query(
      `UPDATE sessions SET logout_at = NOW(), logout_reason = ? WHERE id = ?`,
      [reason, userState.sessionId]
    );
  }

  return true;
}

/**
 * Check if user is online
 * O(1) - no database lookup
 */
function isUserOnline(userId) {
  return connectedUsers.has(userId);
}

/**
 * Get user's current state
 * O(1) - no database lookup
 */
function getUserState(userId) {
  return connectedUsers.get(userId) || null;
}

/**
 * Get all online users
 */
function getOnlineUsers() {
  return Array.from(connectedUsers.values());
}

/**
 * Get online users by role
 */
function getOnlineUsersByRole(role) {
  return Array.from(connectedUsers.values())
    .filter(u => u.role === role);
}

/**
 * Get online users by hotline
 */
function getOnlineUsersByHotline(hotlineId) {
  return Array.from(connectedUsers.values())
    .filter(u => u.hotlineId === hotlineId);
}

/**
 * Get available volunteers (online, not on call, not chat-only for calls)
 * Used for call routing
 */
function getAvailableVolunteers(hotlineId = null, forCalls = true) {
  const callManager = require('./callManager');
  const chatManager = require('./chatManager');

  return Array.from(connectedUsers.values())
    .filter(u => {
      // Must be volunteer, trainer, or admin role
      if (!['volunteer', 'trainer', 'admin', 'admin_mini'].includes(u.role)) {
        return false;
      }
      // If hotline specified, must match
      if (hotlineId && u.hotlineId !== hotlineId) {
        return false;
      }
      // If looking for call availability
      if (forCalls) {
        if (u.isChatOnly) return false;
        if (callManager.isUserOnCall(u.userId)) return false;
      }
      return true;
    });
}

/**
 * Get online trainers
 */
function getOnlineTrainers() {
  return Array.from(connectedUsers.values())
    .filter(u => u.role === 'trainer');
}

/**
 * Get online trainees
 */
function getOnlineTrainees() {
  return Array.from(connectedUsers.values())
    .filter(u => u.role === 'trainee');
}

/**
 * Update user's hotline
 */
function updateUserHotline(userId, hotlineId) {
  const userState = connectedUsers.get(userId);
  if (userState) {
    userState.hotlineId = hotlineId;
    return true;
  }
  return false;
}

/**
 * Update user's chat-only status
 */
function updateUserChatOnly(userId, isChatOnly) {
  const userState = connectedUsers.get(userId);
  if (userState) {
    userState.isChatOnly = isChatOnly;
    return true;
  }
  return false;
}

/**
 * Get count of online users
 */
function getOnlineCount() {
  return connectedUsers.size;
}

/**
 * Clean up stale sessions on server restart
 */
async function cleanupStaleSessions() {
  await query(
    `UPDATE sessions
     SET logout_at = NOW(), logout_reason = 'server_restart'
     WHERE logout_at IS NULL`
  );
}

/**
 * Get statistics
 */
function getStats() {
  const users = Array.from(connectedUsers.values());

  const byRole = {};
  for (const user of users) {
    byRole[user.role] = (byRole[user.role] || 0) + 1;
  }

  const byHotline = {};
  for (const user of users) {
    if (user.hotlineId) {
      byHotline[user.hotlineId] = (byHotline[user.hotlineId] || 0) + 1;
    }
  }

  return {
    totalOnline: users.length,
    byRole,
    byHotline,
    totalSockets: socketToUser.size
  };
}

module.exports = {
  registerConnection,
  unregisterConnection,
  forceLogout,
  isUserOnline,
  getUserState,
  getOnlineUsers,
  getOnlineUsersByRole,
  getOnlineUsersByHotline,
  getAvailableVolunteers,
  getOnlineTrainers,
  getOnlineTrainees,
  updateUserHotline,
  updateUserChatOnly,
  getOnlineCount,
  cleanupStaleSessions,
  getStats
};
