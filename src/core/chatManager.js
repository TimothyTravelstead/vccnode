/**
 * Chat Manager
 *
 * In-memory state management for active chats.
 * Persists to database for historical records only.
 */

const { query } = require('../config/database');

// Active chats: chatId → ChatState
const activeChats = new Map();

// User to chats mapping: oderId → Set<chatId> (users can have 2 chats)
const userChats = new Map();

/**
 * @typedef {Object} ChatState
 * @property {string} chatId - Unique chat identifier
 * @property {number} oderId - Volunteer's user ID
 * @property {string} volunteerUsername - Volunteer's username
 * @property {number|null} hotlineId - Hotline ID
 * @property {string} status - Chat status: invited, active, ended
 * @property {string|null} callerName - Caller's name (if provided)
 * @property {string|null} transferMessage - Message from GroupChat transfer
 * @property {Date} startedAt - When chat started
 * @property {number} messageCount - Number of messages exchanged
 * @property {number|null} logId - Database log ID
 */

const MAX_CHATS_PER_USER = 2;

/**
 * Start a new chat
 */
async function startChat(chatId, volunteerId, volunteerUsername, chatInfo = {}) {
  const { hotlineId, callerName = null, transferMessage = null } = chatInfo;

  // Check if user already has max chats
  const userChatSet = userChats.get(volunteerId) || new Set();
  if (userChatSet.size >= MAX_CHATS_PER_USER) {
    return { error: 'User already has maximum chats' };
  }

  // Write to database for historical record
  const result = await query(
    `INSERT INTO chat_log (chat_id, volunteer_id, hotline_id)
     VALUES (?, ?, ?)`,
    [chatId, volunteerId, hotlineId]
  );

  const chatState = {
    chatId,
    volunteerId,
    volunteerUsername,
    hotlineId,
    status: 'active',
    callerName,
    transferMessage,
    startedAt: new Date(),
    messageCount: 0,
    logId: result.insertId
  };

  activeChats.set(chatId, chatState);

  if (!userChats.has(volunteerId)) {
    userChats.set(volunteerId, new Set());
  }
  userChats.get(volunteerId).add(chatId);

  return { chatState };
}

/**
 * Send invite for chat (caller waiting)
 */
async function inviteChat(chatId, volunteerId, volunteerUsername, chatInfo = {}) {
  const { hotlineId, callerName = null, transferMessage = null } = chatInfo;

  const chatState = {
    chatId,
    volunteerId,
    volunteerUsername,
    hotlineId,
    status: 'invited',
    callerName,
    transferMessage,
    startedAt: new Date(),
    messageCount: 0,
    logId: null
  };

  activeChats.set(chatId, chatState);

  return chatState;
}

/**
 * Accept chat invite
 */
async function acceptChat(chatId) {
  const chatState = activeChats.get(chatId);
  if (!chatState) return null;
  if (chatState.status !== 'invited') return null;

  // Check if user already has max chats
  const userChatSet = userChats.get(chatState.volunteerId) || new Set();
  if (userChatSet.size >= MAX_CHATS_PER_USER) {
    return { error: 'User already has maximum chats' };
  }

  chatState.status = 'active';

  // Write to database
  const result = await query(
    `INSERT INTO chat_log (chat_id, volunteer_id, hotline_id)
     VALUES (?, ?, ?)`,
    [chatId, chatState.volunteerId, chatState.hotlineId]
  );
  chatState.logId = result.insertId;

  if (!userChats.has(chatState.volunteerId)) {
    userChats.set(chatState.volunteerId, new Set());
  }
  userChats.get(chatState.volunteerId).add(chatId);

  return chatState;
}

/**
 * Decline chat invite
 */
function declineChat(chatId) {
  const chatState = activeChats.get(chatId);
  if (!chatState) return null;
  if (chatState.status !== 'invited') return null;

  activeChats.delete(chatId);
  return chatState;
}

/**
 * Record a message
 */
async function recordMessage(chatId, senderType, senderId, messageText) {
  const chatState = activeChats.get(chatId);
  if (chatState) {
    chatState.messageCount++;
  }

  // Write message to database
  await query(
    `INSERT INTO chat_messages (chat_id, sender_type, sender_id, message_text)
     VALUES (?, ?, ?, ?)`,
    [chatId, senderType, senderId, messageText]
  );
}

/**
 * End a chat
 */
async function endChat(chatId) {
  const chatState = activeChats.get(chatId);
  if (!chatState) return null;

  // Update database
  if (chatState.logId) {
    await query(
      'UPDATE chat_log SET ended_at = NOW(), message_count = ? WHERE id = ?',
      [chatState.messageCount, chatState.logId]
    );
  }

  // Remove from maps
  activeChats.delete(chatId);

  const userChatSet = userChats.get(chatState.volunteerId);
  if (userChatSet) {
    userChatSet.delete(chatId);
    if (userChatSet.size === 0) {
      userChats.delete(chatState.volunteerId);
    }
  }

  return chatState;
}

/**
 * Get user's active chats
 */
function getUserChats(userId) {
  const chatIds = userChats.get(userId);
  if (!chatIds) return [];

  return Array.from(chatIds).map(chatId => activeChats.get(chatId));
}

/**
 * Get chat by ID
 */
function getChat(chatId) {
  return activeChats.get(chatId) || null;
}

/**
 * Check if user has available chat slots
 */
function userHasChatSlot(userId) {
  const userChatSet = userChats.get(userId);
  return !userChatSet || userChatSet.size < MAX_CHATS_PER_USER;
}

/**
 * Get user's chat count
 */
function getUserChatCount(userId) {
  const userChatSet = userChats.get(userId);
  return userChatSet ? userChatSet.size : 0;
}

/**
 * Get all active chats
 */
function getActiveChats() {
  return Array.from(activeChats.values());
}

/**
 * Get active chat count
 */
function getActiveChatCount() {
  return activeChats.size;
}

/**
 * Clean up chats for a user who disconnected
 */
async function cleanupUserChats(userId, io) {
  const chatIds = userChats.get(userId);
  if (!chatIds) return;

  for (const chatId of chatIds) {
    const chatState = activeChats.get(chatId);
    if (chatState) {
      await endChat(chatId);

      // Notify caller that volunteer disconnected
      io.to(`chat:${chatId}`).emit('chat:ended', {
        chatId,
        reason: 'volunteer_disconnected'
      });
    }
  }
}

/**
 * Transfer chat to another volunteer
 */
async function transferChat(chatId, newVolunteerId, newVolunteerUsername) {
  const chatState = activeChats.get(chatId);
  if (!chatState) return null;

  // Check new volunteer has slot
  if (!userHasChatSlot(newVolunteerId)) {
    return { error: 'Target volunteer has no available chat slots' };
  }

  // Remove from old volunteer
  const oldVolunteerId = chatState.volunteerId;
  const oldUserChats = userChats.get(oldVolunteerId);
  if (oldUserChats) {
    oldUserChats.delete(chatId);
    if (oldUserChats.size === 0) {
      userChats.delete(oldVolunteerId);
    }
  }

  // Update chat state
  chatState.volunteerId = newVolunteerId;
  chatState.volunteerUsername = newVolunteerUsername;

  // Add to new volunteer
  if (!userChats.has(newVolunteerId)) {
    userChats.set(newVolunteerId, new Set());
  }
  userChats.get(newVolunteerId).add(chatId);

  return { chatState, oldVolunteerId };
}

/**
 * Get statistics
 */
function getStats() {
  const chats = Array.from(activeChats.values());

  return {
    totalActive: chats.filter(c => c.status === 'active').length,
    totalInvited: chats.filter(c => c.status === 'invited').length,
    totalMessages: chats.reduce((sum, c) => sum + c.messageCount, 0)
  };
}

module.exports = {
  startChat,
  inviteChat,
  acceptChat,
  declineChat,
  recordMessage,
  endChat,
  getUserChats,
  getChat,
  userHasChatSlot,
  getUserChatCount,
  getActiveChats,
  getActiveChatCount,
  cleanupUserChats,
  transferChat,
  getStats
};
