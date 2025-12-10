/**
 * Call Manager
 *
 * In-memory state management for active calls.
 * Persists to database for historical records only.
 */

const { query } = require('../config/database');

// Active calls: callSid → CallState
const activeCalls = new Map();

// User to call mapping: volunteerId → callSid
const userCalls = new Map();

/**
 * @typedef {Object} CallState
 * @property {string} callSid - Twilio call SID
 * @property {number} volunteerId - Volunteer's user ID
 * @property {string} volunteerUsername - Volunteer's username
 * @property {number|null} hotlineId - Hotline ID
 * @property {string} status - Call status: ringing, connected, on_hold
 * @property {boolean} isMuted - Is volunteer muted
 * @property {boolean} isTrainingCall - Is this a training call
 * @property {string|null} callerPhone - Caller's phone number
 * @property {string|null} callerCity - Caller's city
 * @property {string|null} callerState - Caller's state
 * @property {Date} startedAt - When call started
 * @property {Date|null} connectedAt - When call was answered
 * @property {number|null} logId - Database log ID
 */

/**
 * Register a new incoming call (ringing)
 */
async function registerCall(callSid, volunteerId, volunteerUsername, callInfo = {}) {
  const { hotlineId, callerPhone, callerCity, callerState, callerZip, isTrainingCall = false } = callInfo;

  // Write to database for historical record
  const result = await query(
    `INSERT INTO call_log
     (call_sid, volunteer_id, hotline_id, caller_phone, caller_city, caller_state, caller_zip, is_training_call)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [callSid, volunteerId, hotlineId, callerPhone, callerCity, callerState, callerZip, isTrainingCall]
  );

  const callState = {
    callSid,
    volunteerId,
    volunteerUsername,
    hotlineId,
    status: 'ringing',
    isMuted: false,
    isTrainingCall,
    callerPhone,
    callerCity,
    callerState,
    startedAt: new Date(),
    connectedAt: null,
    logId: result.insertId
  };

  activeCalls.set(callSid, callState);
  userCalls.set(volunteerId, callSid);

  return callState;
}

/**
 * Mark call as connected (answered)
 */
async function connectCall(callSid) {
  const callState = activeCalls.get(callSid);
  if (!callState) return null;

  callState.status = 'connected';
  callState.connectedAt = new Date();

  // Update database
  if (callState.logId) {
    await query(
      'UPDATE call_log SET answered_at = NOW() WHERE id = ?',
      [callState.logId]
    );
  }

  return callState;
}

/**
 * End a call
 */
async function endCall(callSid, reason = 'completed') {
  const callState = activeCalls.get(callSid);
  if (!callState) return null;

  // Calculate duration
  const endedAt = new Date();
  const durationSeconds = callState.connectedAt
    ? Math.floor((endedAt - callState.connectedAt) / 1000)
    : 0;

  // Update database
  if (callState.logId) {
    await query(
      'UPDATE call_log SET ended_at = NOW(), duration_seconds = ?, end_reason = ? WHERE id = ?',
      [durationSeconds, reason, callState.logId]
    );
  }

  // Remove from maps
  activeCalls.delete(callSid);
  userCalls.delete(callState.volunteerId);

  return { ...callState, endedAt, durationSeconds };
}

/**
 * Check if user is on a call
 */
function isUserOnCall(userId) {
  return userCalls.has(userId);
}

/**
 * Get user's active call
 */
function getUserCall(userId) {
  const callSid = userCalls.get(userId);
  return callSid ? activeCalls.get(callSid) : null;
}

/**
 * Get call by SID
 */
function getCall(callSid) {
  return activeCalls.get(callSid) || null;
}

/**
 * Mute/unmute call
 */
function setCallMuted(callSid, isMuted) {
  const callState = activeCalls.get(callSid);
  if (callState) {
    callState.isMuted = isMuted;
    return true;
  }
  return false;
}

/**
 * Put call on hold
 */
function setCallOnHold(callSid, onHold) {
  const callState = activeCalls.get(callSid);
  if (callState) {
    callState.status = onHold ? 'on_hold' : 'connected';
    return true;
  }
  return false;
}

/**
 * Get all active calls
 */
function getActiveCalls() {
  return Array.from(activeCalls.values());
}

/**
 * Get active call count
 */
function getActiveCallCount() {
  return activeCalls.size;
}

/**
 * Clean up calls for a user who disconnected
 */
async function cleanupUserCalls(userId, io) {
  const callSid = userCalls.get(userId);
  if (!callSid) return;

  const callState = activeCalls.get(callSid);
  if (callState) {
    // End the call via Twilio would happen here
    // For now, just clean up our state
    await endCall(callSid, 'volunteer_disconnected');

    // Broadcast that call ended
    io.emit('call:ended', {
      callSid,
      reason: 'volunteer_disconnected'
    });
  }
}

/**
 * Get statistics
 */
function getStats() {
  const calls = Array.from(activeCalls.values());

  return {
    totalActive: calls.length,
    ringing: calls.filter(c => c.status === 'ringing').length,
    connected: calls.filter(c => c.status === 'connected').length,
    onHold: calls.filter(c => c.status === 'on_hold').length,
    training: calls.filter(c => c.isTrainingCall).length
  };
}

module.exports = {
  registerCall,
  connectCall,
  endCall,
  isUserOnCall,
  getUserCall,
  getCall,
  setCallMuted,
  setCallOnHold,
  getActiveCalls,
  getActiveCallCount,
  cleanupUserCalls,
  getStats
};
