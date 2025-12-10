/**
 * VCC Node Main Entry Point
 *
 * WebSocket-as-Session Architecture:
 * - JWT for authentication (who is this?)
 * - WebSocket connection for session state (are they logged in?)
 * - In-memory Maps for instant state lookups (no database polling)
 */

require('dotenv').config();

const express = require('express');
const http = require('http');
const helmet = require('helmet');
const cors = require('cors');
const cookieParser = require('cookie-parser');
const jwt = require('jsonwebtoken');
const path = require('path');

const { initSocket, getIO } = require('./config/socket');
const { pool } = require('./config/database');
const connectionManager = require('./core/connectionManager');
const callManager = require('./core/callManager');
const chatManager = require('./core/chatManager');
const identityService = require('./modules/identity/identity.service');

// Routes
const identityRoutes = require('./modules/identity/identity.routes');

const app = express();
const server = http.createServer(app);
const io = initSocket(server);

const JWT_SECRET = process.env.JWT_SECRET;

// ============================================
// EXPRESS MIDDLEWARE
// ============================================

app.use(helmet({
  contentSecurityPolicy: false
}));

app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(',') || '*',
  credentials: true
}));

app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(cookieParser());

// Static files (login page, etc.)
app.use(express.static(path.join(__dirname, '../public')));

// ============================================
// HTTP ROUTES
// ============================================

// Health check (no auth required)
app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    stats: {
      onlineUsers: connectionManager.getOnlineCount(),
      activeCalls: callManager.getActiveCallCount(),
      activeChats: chatManager.getActiveChatCount()
    }
  });
});

// Identity routes (login, verify, etc.)
app.use('/api/identity', identityRoutes);

// Status endpoint (requires connection)
app.get('/api/status', (req, res) => {
  res.json({
    online: connectionManager.getStats(),
    calls: callManager.getStats(),
    chats: chatManager.getStats()
  });
});

// ============================================
// WEBSOCKET AUTHENTICATION
// ============================================

io.use(async (socket, next) => {
  try {
    const token = socket.handshake.auth.token;
    if (!token) {
      return next(new Error('Authentication required'));
    }

    // Verify JWT
    const payload = jwt.verify(token, JWT_SECRET);
    socket.user = payload;
    next();
  } catch (err) {
    console.error('Socket auth error:', err.message);
    next(new Error('Authentication failed'));
  }
});

// ============================================
// WEBSOCKET CONNECTION HANDLING
// ============================================

io.on('connection', async (socket) => {
  const user = socket.user;
  console.log(`[CONNECT] ${user.username} (${user.role}) - socket ${socket.id}`);

  try {
    // Register connection (this IS the login)
    const { isNewLogin, userState } = await connectionManager.registerConnection(
      socket,
      user,
      user.loginOptions || {}
    );

    // Join user-specific room
    socket.join(`user:${user.userId}`);

    // Join role-based room
    socket.join(`role:${user.role}`);

    // Join hotline room if applicable
    if (userState.hotlineId) {
      socket.join(`hotline:${userState.hotlineId}`);
    }

    // Handle trainer-specific setup
    if (user.role === 'trainer' && user.loginOptions?.traineeIds?.length > 0) {
      await identityService.createTrainingAssignments(
        user.userId,
        user.loginOptions.traineeIds
      );
      socket.join(`training:${user.userId}`);
    }

    // Handle trainee-specific setup
    if (user.role === 'trainee') {
      const trainer = await identityService.getTrainerForTrainee(user.userId);
      if (trainer) {
        socket.join(`training:${trainer.trainer_id}`);
      }
    }

    // Notify client of successful connection
    socket.emit('connected', {
      userId: user.userId,
      username: user.username,
      role: user.role,
      capabilities: user.capabilities,
      isNewLogin
    });

    // Broadcast to others that user is online
    if (isNewLogin) {
      socket.broadcast.emit('user:online', {
        userId: user.userId,
        username: user.username,
        firstName: user.firstName,
        lastName: user.lastName,
        role: user.role
      });
    }

    // ----------------------------------------
    // SOCKET EVENT HANDLERS
    // ----------------------------------------

    // Logout (explicit)
    socket.on('logout', async () => {
      console.log(`[LOGOUT] ${user.username} - explicit logout`);
      socket.disconnect(true);
    });

    // Ping (keep-alive / token refresh check)
    socket.on('ping', (callback) => {
      callback({ pong: true, serverTime: Date.now() });
    });

    // Get online users
    socket.on('users:online', (callback) => {
      const onlineUsers = connectionManager.getOnlineUsers().map(u => ({
        userId: u.userId,
        username: u.username,
        firstName: u.firstName,
        lastName: u.lastName,
        role: u.role,
        hotlineId: u.hotlineId
      }));
      callback({ users: onlineUsers });
    });

    // Update hotline
    socket.on('user:setHotline', async ({ hotlineId }, callback) => {
      connectionManager.updateUserHotline(user.userId, hotlineId);

      // Leave old hotline room, join new
      const rooms = Array.from(socket.rooms);
      rooms.forEach(room => {
        if (room.startsWith('hotline:')) {
          socket.leave(room);
        }
      });
      if (hotlineId) {
        socket.join(`hotline:${hotlineId}`);
      }

      callback?.({ success: true });
    });

    // Update chat-only mode
    socket.on('user:setChatOnly', async ({ isChatOnly }, callback) => {
      connectionManager.updateUserChatOnly(user.userId, isChatOnly);
      callback?.({ success: true });
    });

    // ----------------------------------------
    // DISCONNECT HANDLING
    // ----------------------------------------

    socket.on('disconnect', async (reason) => {
      console.log(`[DISCONNECT] ${user.username} - ${reason}`);

      const { wasLogout } = await connectionManager.unregisterConnection(
        socket.id,
        reason === 'client namespace disconnect' ? 'manual' : 'disconnect'
      );

      if (wasLogout) {
        // Clean up any active calls
        await callManager.cleanupUserCalls(user.userId, io);

        // Clean up any active chats
        await chatManager.cleanupUserChats(user.userId, io);

        // Clean up training assignments if trainer
        if (user.role === 'trainer') {
          await identityService.clearTrainingAssignments(user.userId);
        }

        // Broadcast that user is offline
        io.emit('user:offline', {
          userId: user.userId,
          username: user.username
        });
      }
    });

  } catch (err) {
    console.error(`[ERROR] Connection setup failed for ${user.username}:`, err);
    socket.emit('error', { message: 'Connection setup failed' });
    socket.disconnect(true);
  }
});

// ============================================
// ERROR HANDLING
// ============================================

app.use((err, req, res, next) => {
  console.error('Unhandled error:', err);
  res.status(500).json({ error: 'Internal server error' });
});

// ============================================
// SERVER STARTUP
// ============================================

async function start() {
  // Clean up any stale sessions from previous run
  await connectionManager.cleanupStaleSessions();

  const PORT = process.env.PORT || 3000;
  server.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
    console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
  });
}

// ============================================
// GRACEFUL SHUTDOWN
// ============================================

async function shutdown(signal) {
  console.log(`${signal} received, shutting down...`);

  // Close all socket connections
  io.emit('server:shutdown', { message: 'Server is restarting' });

  // Mark all sessions as ended
  await connectionManager.cleanupStaleSessions();

  // Close server
  server.close(() => {
    pool.end();
    console.log('Server closed');
    process.exit(0);
  });

  // Force exit after 10 seconds
  setTimeout(() => {
    console.log('Forcing exit');
    process.exit(1);
  }, 10000);
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));

// Start the server
start().catch(err => {
  console.error('Failed to start server:', err);
  process.exit(1);
});

module.exports = { app, server, io };
