/**
 * Identity Routes
 *
 * HTTP endpoints for authentication.
 * Note: Actual session is established via WebSocket connection.
 */

const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const identityService = require('./identity.service');

const JWT_SECRET = process.env.JWT_SECRET;
const JWT_EXPIRY = parseInt(process.env.JWT_EXPIRY) || 28800; // 8 hours

/**
 * Generate JWT token
 */
function generateToken(payload) {
  return jwt.sign(payload, JWT_SECRET, { expiresIn: JWT_EXPIRY });
}

/**
 * POST /api/identity/login
 *
 * Step 1 of login: Verify credentials, return JWT.
 * Step 2: Client connects WebSocket with JWT to complete login.
 */
router.post('/login', async (req, res) => {
  try {
    const { username, password, role = 'volunteer', hotlineId = null, isChatOnly = false, traineeIds = [] } = req.body;

    if (!username || !password) {
      return res.status(400).json({ error: 'Username and password required' });
    }

    // Verify credentials
    const authResult = await identityService.verifyPassword(username, password);
    if (!authResult.success) {
      return res.status(401).json({ error: authResult.error });
    }

    const user = authResult.user;

    // Get user's permissions
    const permissions = await identityService.getUserPermissions(user.id);
    if (permissions.length === 0) {
      return res.status(403).json({ error: 'User has no assigned roles' });
    }

    // Check user can login as requested role
    const canLogin = await identityService.canLoginAsRole(user.id, role);
    if (!canLogin) {
      return res.status(403).json({ error: `User cannot login as ${role}` });
    }

    // Get role details
    const roleDetails = await identityService.getRole(role);
    if (!roleDetails) {
      return res.status(400).json({ error: 'Invalid role' });
    }

    // Build token payload
    const payload = identityService.buildTokenPayload(user, roleDetails, permissions);

    // Add login options to payload (used by WebSocket on connect)
    payload.loginOptions = {
      hotlineId,
      isChatOnly,
      traineeIds
    };

    // Generate JWT
    const token = generateToken(payload);

    res.json({
      success: true,
      token,
      expiresIn: JWT_EXPIRY,
      user: {
        id: user.id,
        username: user.username,
        firstName: user.first_name,
        lastName: user.last_name
      },
      role: roleDetails.code,
      capabilities: payload.capabilities,
      availableRoles: payload.availableRoles,
      passwordMigrated: authResult.migrated || false
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

/**
 * POST /api/identity/verify
 *
 * Verify password only (for pre-login checks like calendar).
 * Does NOT create a session.
 */
router.post('/verify', async (req, res) => {
  try {
    const { username, password } = req.body;

    if (!username || !password) {
      return res.status(400).json({ error: 'Username and password required' });
    }

    const authResult = await identityService.verifyPassword(username, password);

    if (!authResult.success) {
      return res.json({ valid: false });
    }

    const user = authResult.user;
    const permissions = await identityService.getUserPermissions(user.id);

    res.json({
      valid: true,
      user: {
        id: user.id,
        username: user.username,
        firstName: user.first_name,
        lastName: user.last_name,
        preferredHotlineId: user.preferred_hotline_id
      },
      availableRoles: permissions.map(p => ({
        code: p.code,
        name: p.name
      }))
    });
  } catch (err) {
    console.error('Verify error:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

/**
 * GET /api/identity/trainees
 *
 * Get available trainees for trainer login.
 */
router.get('/trainees', async (req, res) => {
  try {
    const connectionManager = require('../../core/connectionManager');
    const trainees = await identityService.getAvailableTrainees(connectionManager);

    res.json({
      trainees: trainees.map(t => ({
        id: t.id,
        username: t.username,
        firstName: t.first_name,
        lastName: t.last_name,
        displayName: `${t.first_name} ${t.last_name}`
      }))
    });
  } catch (err) {
    console.error('Get trainees error:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

/**
 * GET /api/identity/hotlines
 *
 * Get available hotlines.
 */
router.get('/hotlines', async (req, res) => {
  try {
    const hotlines = await identityService.getHotlines();
    res.json({ hotlines });
  } catch (err) {
    console.error('Get hotlines error:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

/**
 * GET /api/identity/roles
 *
 * Get all available roles (for admin UI).
 */
router.get('/roles', async (req, res) => {
  try {
    const { query } = require('../../config/database');
    const roles = await query(
      'SELECT code, name, description, can_take_calls, can_take_chats FROM roles ORDER BY sort_order'
    );
    res.json({ roles });
  } catch (err) {
    console.error('Get roles error:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

/**
 * POST /api/identity/refresh
 *
 * Refresh JWT token. Requires valid existing token.
 */
router.post('/refresh', async (req, res) => {
  try {
    const authHeader = req.headers.authorization;
    const token = authHeader?.startsWith('Bearer ') ? authHeader.slice(7) : null;

    if (!token) {
      return res.status(401).json({ error: 'No token provided' });
    }

    // Verify existing token
    let payload;
    try {
      payload = jwt.verify(token, JWT_SECRET);
    } catch (err) {
      return res.status(401).json({ error: 'Invalid or expired token' });
    }

    // Check user is still connected (via WebSocket)
    const connectionManager = require('../../core/connectionManager');
    if (!connectionManager.isUserOnline(payload.userId)) {
      return res.status(401).json({ error: 'Not logged in' });
    }

    // Generate new token with same payload but new expiry
    const newPayload = {
      userId: payload.userId,
      username: payload.username,
      firstName: payload.firstName,
      lastName: payload.lastName,
      role: payload.role,
      capabilities: payload.capabilities,
      availableRoles: payload.availableRoles
    };

    const newToken = generateToken(newPayload);

    res.json({
      success: true,
      token: newToken,
      expiresIn: JWT_EXPIRY
    });
  } catch (err) {
    console.error('Refresh error:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
