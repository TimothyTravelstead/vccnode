# Crisis Support System - Architecture Plan

This document outlines how the system would be architected if built from scratch today, using Node.js with a simplified, maintainable stack.

---

## Why Node.js, Not PHP

The current PHP system has fundamental architectural problems stemming from PHP's process model:

### PHP's Process Model Problem

```
PHP-FPM Process Model:
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│  Request 1  │     │  Request 2  │     │  Request 3  │
│             │     │             │     │             │
│  PHP-FPM    │     │  PHP-FPM    │     │  PHP-FPM    │
│  Process 1  │     │  Process 2  │     │  Process 3  │
│             │     │             │     │             │
│  (blocked)  │     │  (blocked)  │     │  (blocked)  │
└─────────────┘     └─────────────┘     └─────────────┘
     │                   │                   │
     └───────────────────┴───────────────────┘
                         │
              Pool exhausted at ~20 processes
              = System-wide timeout errors
```

**Problems experienced:**
- `vccFeed.php` EventSource connections spawn processes that don't terminate
- Session file locking blocks concurrent requests from same user
- 80+ zombie PHP-FPM processes consuming 2GB+ memory
- Pool exhaustion causes 30-second timeouts across all functionality
- Required cron-based cleanup scripts as workaround

### Node.js Event Loop Model

```
Node.js Event Loop Model:
┌─────────────────────────────────────────────────────┐
│                 Single Node Process                  │
│                                                     │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐            │
│  │ Conn 1  │  │ Conn 2  │  │ Conn 3  │  ...1000s  │
│  └────┬────┘  └────┬────┘  └────┬────┘            │
│       │            │            │                  │
│       └────────────┴────────────┘                  │
│                    │                               │
│              Event Loop                            │
│         (non-blocking I/O)                         │
└─────────────────────────────────────────────────────┘
        │
        Single process handles thousands of
        concurrent connections efficiently
```

**Why this works for real-time:**
- Long-lived connections (WebSocket, SSE) don't spawn new processes
- Non-blocking I/O means one connection waiting for DB doesn't block others
- Socket.IO runs in same process - no IPC overhead
- Memory usage scales with connections, not processes

---

## Technology Stack

### Simplified, Maintainable Choices

| Layer | Technology | Rationale |
|-------|------------|-----------|
| **Runtime** | Node.js 20 LTS | Event loop handles real-time natively |
| **Language** | TypeScript (optional) | Type safety without complexity; can use plain JS |
| **Framework** | Express.js | Simple, universal knowledge, massive ecosystem |
| **Database** | MySQL 8 | Keep existing expertise; JSON columns for flexibility |
| **Real-time** | Socket.IO | Rooms, reconnection, fallbacks - battle-tested |
| **ORM/Query** | mysql2 + simple helpers | No ORM overhead; raw SQL when needed |
| **Process Mgmt** | PM2 | Clustering, monitoring, zero-downtime restarts |
| **Email** | Nodemailer | Direct replacement for PHPMailer |

### What We're NOT Using (and Why)

| Technology | Why Not |
|------------|---------|
| **Redis** | MySQL handles our scale; no need for separate cache infrastructure |
| **GraphQL** | REST is simpler; our queries are straightforward |
| **Microservices** | Adds deployment complexity without proportional benefit |
| **Kubernetes** | Overkill for 10-50 concurrent users |
| **Prisma/TypeORM** | ORM overhead not justified; raw SQL is fine |
| **NestJS** | Decorator-heavy DI framework adds learning curve |

---

## Architecture: Modular Monolith

One application with clear internal boundaries, not distributed services:

```
┌─────────────────────────────────────────────────────────────────┐
│                        NGINX                                     │
│              (reverse proxy, SSL, static files)                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                     Node.js Application                          │
│                        (PM2 managed)                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│   │  Identity   │  │  Telephony  │  │    Chat     │            │
│   │   Module    │  │   Module    │  │   Module    │            │
│   │             │  │             │  │             │            │
│   │ • Login     │  │ • Twilio    │  │ • 1:1 chat  │            │
│   │ • JWT auth  │  │   webhooks  │  │ • Group chat│            │
│   │ • Roles     │  │ • Call ctrl │  │ • Moderation│            │
│   │ • Sessions  │  │ • Conference│  │ • History   │            │
│   └─────────────┘  └─────────────┘  └─────────────┘            │
│                                                                  │
│   ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│   │  Training   │  │  Resources  │  │  Calendar   │            │
│   │   Module    │  │   Module    │  │   Module    │            │
│   │             │  │             │  │             │            │
│   │ • WebRTC    │  │ • CRUD      │  │ • Shifts    │            │
│   │   signaling │  │ • X/Y/Z     │  │ • Schedule  │            │
│   │ • Screen    │  │   search    │  │ • Availabil │            │
│   │   share     │  │ • Bulk ops  │  │   ity       │            │
│   └─────────────┘  └─────────────┘  └─────────────┘            │
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │                   Shared Services                        │   │
│   │                                                          │   │
│   │  • Database connection pool (mysql2)                     │   │
│   │  • Socket.IO instance (real-time events)                 │   │
│   │  • Auth middleware (JWT validation)                      │   │
│   │  • Email service (Nodemailer)                            │   │
│   │  • Audit logging                                         │   │
│   │  • Background job runner (simple setTimeout/setInterval) │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                          MySQL 8                                 │
│                                                                  │
│  • Users & sessions     • Call history    • Chat messages       │
│  • Resources (X/Y/Z)    • Job queue       • Audit log           │
└─────────────────────────────────────────────────────────────────┘
```

**Total components: 3** (Nginx, Node app, MySQL)

**Skills needed:**
1. JavaScript/TypeScript
2. MySQL
3. Basic Linux server admin

---

## Project Structure

```
/crisis-app
├── src/
│   ├── index.js                 # App entry point
│   ├── config/
│   │   ├── database.js          # MySQL connection pool
│   │   ├── socket.js            # Socket.IO setup
│   │   └── env.js               # Environment variables
│   │
│   ├── middleware/
│   │   ├── auth.js              # JWT validation
│   │   ├── permissions.js       # Role/permission checks
│   │   └── errorHandler.js      # Global error handling
│   │
│   ├── modules/
│   │   ├── identity/
│   │   │   ├── routes.js        # /api/auth/*, /api/users/*
│   │   │   ├── service.js       # Business logic
│   │   │   └── queries.js       # SQL queries
│   │   │
│   │   ├── telephony/
│   │   │   ├── routes.js        # /api/calls/*, /webhooks/twilio/*
│   │   │   ├── service.js
│   │   │   ├── queries.js
│   │   │   └── twilio.js        # Twilio SDK wrapper
│   │   │
│   │   ├── chat/
│   │   │   ├── routes.js        # /api/chat/*
│   │   │   ├── service.js
│   │   │   ├── queries.js
│   │   │   └── socketHandlers.js # Socket.IO events
│   │   │
│   │   ├── training/
│   │   │   ├── routes.js
│   │   │   ├── service.js
│   │   │   └── socketHandlers.js # WebRTC signaling
│   │   │
│   │   ├── resources/
│   │   │   ├── routes.js        # /api/resources/*
│   │   │   ├── service.js
│   │   │   ├── queries.js
│   │   │   └── geo.js           # X/Y/Z coordinate math
│   │   │
│   │   └── calendar/
│   │       ├── routes.js        # /api/calendar/*
│   │       ├── service.js
│   │       └── queries.js
│   │
│   ├── shared/
│   │   ├── db.js                # Query helpers
│   │   ├── email.js             # Nodemailer wrapper
│   │   ├── audit.js             # Audit logging
│   │   └── jobs.js              # Background job runner
│   │
│   └── public/                  # Static files (if not using separate frontend)
│
├── package.json
├── pm2.config.js                # PM2 process config
└── .env                         # Environment variables
```

---

## Core Implementation Examples

### 1. Application Entry Point

```javascript
// src/index.js
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const helmet = require('helmet');
const cors = require('cors');

const db = require('./config/database');
const { authMiddleware } = require('./middleware/auth');
const { errorHandler } = require('./middleware/errorHandler');

// Import route modules
const identityRoutes = require('./modules/identity/routes');
const telephonyRoutes = require('./modules/telephony/routes');
const chatRoutes = require('./modules/chat/routes');
const trainingRoutes = require('./modules/training/routes');
const resourceRoutes = require('./modules/resources/routes');
const calendarRoutes = require('./modules/calendar/routes');

// Import socket handlers
const chatSocketHandlers = require('./modules/chat/socketHandlers');
const trainingSocketHandlers = require('./modules/training/socketHandlers');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: process.env.ALLOWED_ORIGINS?.split(',') || '*' }
});

// Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Public routes (no auth)
app.use('/api/auth', identityRoutes.public);
app.use('/webhooks/twilio', telephonyRoutes.webhooks);  // Twilio callbacks

// Protected routes
app.use('/api', authMiddleware);
app.use('/api/users', identityRoutes.protected);
app.use('/api/calls', telephonyRoutes.protected);
app.use('/api/chat', chatRoutes);
app.use('/api/training', trainingRoutes);
app.use('/api/resources', resourceRoutes);
app.use('/api/calendar', calendarRoutes);

// Error handling
app.use(errorHandler);

// Socket.IO authentication
io.use(async (socket, next) => {
  try {
    const token = socket.handshake.auth.token;
    const user = await verifyToken(token);
    socket.user = user;
    next();
  } catch (err) {
    next(new Error('Authentication failed'));
  }
});

// Socket.IO connection handling
io.on('connection', (socket) => {
  const user = socket.user;
  console.log(`User connected: ${user.username}`);

  // Auto-join relevant rooms
  socket.join(`user:${user.id}`);
  if (user.roles.includes('volunteer')) socket.join('volunteers');
  if (user.roles.includes('admin')) socket.join('admins');

  // Register module-specific handlers
  chatSocketHandlers(socket, io);
  trainingSocketHandlers(socket, io);

  socket.on('disconnect', () => {
    console.log(`User disconnected: ${user.username}`);
  });
});

// Make io available to route handlers
app.set('io', io);

// Start server
const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
```

### 2. Database Connection Pool

```javascript
// src/config/database.js
const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 20,
  queueLimit: 0,
  enableKeepAlive: true,
  keepAliveInitialDelay: 0
});

// Simple query helper
async function query(sql, params = []) {
  const [rows] = await pool.execute(sql, params);
  return rows;
}

// Transaction helper
async function transaction(callback) {
  const conn = await pool.getConnection();
  await conn.beginTransaction();
  try {
    const result = await callback(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

module.exports = { pool, query, transaction };
```

### 3. JWT Authentication

```javascript
// src/middleware/auth.js
const jwt = require('jsonwebtoken');
const { query } = require('../config/database');

const JWT_SECRET = process.env.JWT_SECRET;
const JWT_EXPIRES = '8h';  // Match current 8-hour session

// Generate token on login
function generateToken(user) {
  return jwt.sign(
    {
      userId: user.id,
      username: user.username,
      roles: user.roles
    },
    JWT_SECRET,
    { expiresIn: JWT_EXPIRES }
  );
}

// Middleware to validate token
async function authMiddleware(req, res, next) {
  const authHeader = req.headers.authorization;
  const token = authHeader?.startsWith('Bearer ')
    ? authHeader.slice(7)
    : req.cookies?.token;

  if (!token) {
    return res.status(401).json({ error: 'No token provided' });
  }

  try {
    const payload = jwt.verify(token, JWT_SECRET);

    // Optionally fetch fresh user data from DB
    const [user] = await query(
      'SELECT id, username, full_name, roles, permissions FROM users WHERE id = ? AND is_active = 1',
      [payload.userId]
    );

    if (!user) {
      return res.status(401).json({ error: 'User not found or inactive' });
    }

    // Parse JSON fields
    user.roles = JSON.parse(user.roles || '[]');
    user.permissions = JSON.parse(user.permissions || '[]');

    req.user = user;
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ error: 'Token expired' });
    }
    return res.status(401).json({ error: 'Invalid token' });
  }
}

// Permission check middleware factory
function requirePermission(...requiredPermissions) {
  return (req, res, next) => {
    const user = req.user;

    // Admin has all permissions
    if (user.permissions.includes('admin:*')) {
      return next();
    }

    // Check if user has any of the required permissions
    const hasPermission = requiredPermissions.some(
      perm => user.permissions.includes(perm)
    );

    if (!hasPermission) {
      return res.status(403).json({ error: 'Permission denied' });
    }

    next();
  };
}

// Role check middleware factory
function requireRole(...requiredRoles) {
  return (req, res, next) => {
    const hasRole = requiredRoles.some(role => req.user.roles.includes(role));
    if (!hasRole) {
      return res.status(403).json({ error: 'Role not authorized' });
    }
    next();
  };
}

module.exports = {
  generateToken,
  authMiddleware,
  requirePermission,
  requireRole
};
```

### 4. Resources Module with X/Y/Z Geospatial

```javascript
// src/modules/resources/geo.js

/**
 * Convert latitude/longitude to 3D Cartesian unit vector coordinates.
 * This is the proven approach from the current system.
 */
function computeCartesian(lat, lon) {
  const latRad = (lat * Math.PI) / 180;
  const lonRad = (lon * Math.PI) / 180;

  return {
    x: Math.cos(latRad) * Math.cos(lonRad),
    y: Math.cos(latRad) * Math.sin(lonRad),
    z: Math.sin(latRad)
  };
}

/**
 * Calculate cosine threshold for distance filtering.
 * Using dot product: cos(angle) >= threshold means within radius.
 */
function getCosThreshold(radiusMiles) {
  const EARTH_RADIUS_MILES = 3959;
  return Math.cos(radiusMiles / EARTH_RADIUS_MILES);
}

module.exports = { computeCartesian, getCosThreshold };
```

```javascript
// src/modules/resources/queries.js
const { query } = require('../../config/database');
const { computeCartesian, getCosThreshold } = require('./geo');

/**
 * Find resources near a location using X/Y/Z dot product.
 * This is the same algorithm as the current PHP system.
 */
async function findNearby(lat, lon, radiusMiles, options = {}) {
  const { type, status = 'active', limit = 500 } = options;
  const { x, y, z } = computeCartesian(lat, lon);
  const cosTheta = getCosThreshold(radiusMiles);

  let sql = `
    SELECT
      id, name, type, address1, address2, city, state, zip,
      latitude, longitude,
      ROUND(3959 * ACOS(
        LEAST(1.0, GREATEST(-1.0, x * ? + y * ? + z * ?))
      ), 1) AS distance
    FROM resources
    WHERE x IS NOT NULL
      AND y IS NOT NULL
      AND z IS NOT NULL
      AND (x * ? + y * ? + z * ?) >= ?
      AND status = ?
  `;

  const params = [x, y, z, x, y, z, cosTheta, status];

  if (type) {
    sql += ' AND type = ?';
    params.push(type);
  }

  sql += ' ORDER BY distance LIMIT ?';
  params.push(limit);

  return query(sql, params);
}

/**
 * Get ZIP code coordinates from lookup table.
 */
async function getZipCoordinates(zipCode) {
  const [result] = await query(
    `SELECT latitude, longitude, City as city, State as state, locationText
     FROM ZipCodesPostal
     WHERE Zip = ? AND locationtype = 'PRIMARY'
     LIMIT 1`,
    [zipCode]
  );
  return result;
}

/**
 * Insert or update a resource, computing X/Y/Z from lat/lon.
 */
async function upsertResource(resource) {
  const { latitude, longitude } = resource;
  let x = null, y = null, z = null;

  if (latitude && longitude) {
    const coords = computeCartesian(latitude, longitude);
    x = coords.x;
    y = coords.y;
    z = coords.z;
  }

  if (resource.id) {
    // Update
    await query(
      `UPDATE resources SET
        name = ?, type = ?, address1 = ?, address2 = ?,
        city = ?, state = ?, zip = ?,
        latitude = ?, longitude = ?, x = ?, y = ?, z = ?,
        contact = ?, status = ?, updated_at = NOW()
       WHERE id = ?`,
      [
        resource.name, resource.type, resource.address1, resource.address2,
        resource.city, resource.state, resource.zip,
        latitude, longitude, x, y, z,
        JSON.stringify(resource.contact || {}), resource.status || 'active',
        resource.id
      ]
    );
    return resource.id;
  } else {
    // Insert
    const result = await query(
      `INSERT INTO resources
        (id, name, type, address1, address2, city, state, zip,
         latitude, longitude, x, y, z, contact, status, created_at)
       VALUES (UUID(), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())`,
      [
        resource.name, resource.type, resource.address1, resource.address2,
        resource.city, resource.state, resource.zip,
        latitude, longitude, x, y, z,
        JSON.stringify(resource.contact || {}), resource.status || 'active'
      ]
    );
    return result.insertId;
  }
}

module.exports = { findNearby, getZipCoordinates, upsertResource };
```

```javascript
// src/modules/resources/routes.js
const express = require('express');
const router = express.Router();
const { requirePermission } = require('../../middleware/auth');
const resourceQueries = require('./queries');

// GET /api/resources?zip=10001&radius=25&type=housing
router.get('/', async (req, res, next) => {
  try {
    const { zip, radius = 25, type } = req.query;

    if (!zip) {
      return res.status(400).json({ error: 'ZIP code required' });
    }

    // Look up ZIP coordinates
    const zipData = await resourceQueries.getZipCoordinates(zip);
    if (!zipData) {
      return res.status(404).json({ error: 'ZIP code not found' });
    }

    // Find nearby resources
    const resources = await resourceQueries.findNearby(
      zipData.latitude,
      zipData.longitude,
      parseInt(radius),
      { type }
    );

    res.json({
      search: {
        zip,
        place: zipData.locationText,
        city: zipData.city,
        state: zipData.state,
        radius: parseInt(radius)
      },
      count: resources.length,
      resources
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/resources/:id
router.get('/:id', async (req, res, next) => {
  try {
    const [resource] = await resourceQueries.getById(req.params.id);
    if (!resource) {
      return res.status(404).json({ error: 'Resource not found' });
    }
    res.json(resource);
  } catch (err) {
    next(err);
  }
});

// POST /api/resources (requires permission)
router.post('/', requirePermission('resources:create'), async (req, res, next) => {
  try {
    const id = await resourceQueries.upsertResource(req.body);
    res.status(201).json({ id, message: 'Resource created' });
  } catch (err) {
    next(err);
  }
});

// PUT /api/resources/:id (requires permission)
router.put('/:id', requirePermission('resources:update'), async (req, res, next) => {
  try {
    await resourceQueries.upsertResource({ ...req.body, id: req.params.id });
    res.json({ message: 'Resource updated' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
```

### 5. Real-Time Chat with Socket.IO

```javascript
// src/modules/chat/socketHandlers.js

module.exports = function(socket, io) {
  const user = socket.user;

  // Join a chat room
  socket.on('chat:join', async (roomId) => {
    socket.join(`chat:${roomId}`);

    // Notify others in room
    socket.to(`chat:${roomId}`).emit('chat:user-joined', {
      roomId,
      user: { id: user.id, name: user.full_name },
      timestamp: new Date()
    });
  });

  // Leave a chat room
  socket.on('chat:leave', (roomId) => {
    socket.leave(`chat:${roomId}`);

    socket.to(`chat:${roomId}`).emit('chat:user-left', {
      roomId,
      user: { id: user.id, name: user.full_name },
      timestamp: new Date()
    });
  });

  // Send a message
  socket.on('chat:message', async (data) => {
    const { roomId, content } = data;

    // Save to database
    const message = await saveMessage(roomId, user.id, content);

    // Broadcast to room (including sender for confirmation)
    io.to(`chat:${roomId}`).emit('chat:message', {
      id: message.id,
      roomId,
      sender: { id: user.id, name: user.full_name },
      content,
      timestamp: message.created_at
    });
  });

  // Typing indicator
  socket.on('chat:typing', (roomId) => {
    socket.to(`chat:${roomId}`).emit('chat:typing', {
      roomId,
      user: { id: user.id, name: user.full_name }
    });
  });
};
```

### 6. Twilio Webhook Handlers

```javascript
// src/modules/telephony/routes.js
const express = require('express');
const router = express.Router();
const twilio = require('twilio');
const { query } = require('../../config/database');

// Twilio webhook validation middleware
const validateTwilioRequest = twilio.webhook({ validate: process.env.NODE_ENV === 'production' });

// Webhook routes (NO AUTH - called by Twilio servers)
const webhookRouter = express.Router();

// POST /webhooks/twilio/incoming - Initial call handler
webhookRouter.post('/incoming', validateTwilioRequest, async (req, res) => {
  const { CallSid, From, FromCity, FromState, FromZip } = req.body;

  // Log incoming call
  await query(
    `INSERT INTO call_events (id, call_sid, event_type, payload, created_at)
     VALUES (UUID(), ?, 'incoming', ?, NOW())`,
    [CallSid, JSON.stringify({ from: From, city: FromCity, state: FromState, zip: FromZip })]
  );

  // Generate TwiML response
  const twiml = new twilio.twiml.VoiceResponse();
  twiml.say('Thank you for calling. Please hold while we connect you.');
  twiml.dial().conference({
    startConferenceOnEnter: true,
    endConferenceOnExit: false,
    statusCallback: '/webhooks/twilio/conference-status',
    statusCallbackEvent: ['join', 'leave']
  }, `call-${CallSid}`);

  // Notify volunteers via Socket.IO
  const io = req.app.get('io');
  io.to('volunteers').emit('call:incoming', {
    callSid: CallSid,
    from: From,
    location: { city: FromCity, state: FromState, zip: FromZip },
    timestamp: new Date()
  });

  res.type('text/xml').send(twiml.toString());
});

// POST /webhooks/twilio/conference-status
webhookRouter.post('/conference-status', validateTwilioRequest, async (req, res) => {
  const { ConferenceSid, CallSid, StatusCallbackEvent } = req.body;

  await query(
    `INSERT INTO call_events (id, call_sid, event_type, payload, created_at)
     VALUES (UUID(), ?, ?, ?, NOW())`,
    [CallSid, `conference_${StatusCallbackEvent}`, JSON.stringify(req.body)]
  );

  res.sendStatus(200);
});

// Protected routes (require auth)
const protectedRouter = express.Router();

// POST /api/calls/:sid/answer - Volunteer answers call
protectedRouter.post('/:sid/answer', async (req, res, next) => {
  try {
    const { sid } = req.params;
    const user = req.user;

    // Join volunteer to conference
    const client = twilio(process.env.TWILIO_ACCOUNT_SID, process.env.TWILIO_AUTH_TOKEN);

    // ... Twilio API calls to connect volunteer

    // Notify other volunteers call was answered
    const io = req.app.get('io');
    io.to('volunteers').emit('call:answered', {
      callSid: sid,
      answeredBy: { id: user.id, name: user.full_name },
      timestamp: new Date()
    });

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

module.exports = {
  webhooks: webhookRouter,
  protected: protectedRouter
};
```

### 7. Background Jobs (No Redis Needed)

```javascript
// src/shared/jobs.js
const { query } = require('../config/database');

/**
 * Simple database-backed job queue.
 * No Redis required - MySQL handles this scale fine.
 */

// Add a job to the queue
async function enqueue(type, payload, options = {}) {
  const { runAt = new Date(), priority = 0 } = options;

  await query(
    `INSERT INTO job_queue (id, type, payload, status, priority, run_at, created_at)
     VALUES (UUID(), ?, ?, 'pending', ?, ?, NOW())`,
    [type, JSON.stringify(payload), priority, runAt]
  );
}

// Process pending jobs (run this on interval)
async function processJobs() {
  // Get batch of pending jobs
  const jobs = await query(
    `SELECT id, type, payload, attempts
     FROM job_queue
     WHERE status = 'pending' AND run_at <= NOW()
     ORDER BY priority DESC, created_at ASC
     LIMIT 10
     FOR UPDATE SKIP LOCKED`
  );

  for (const job of jobs) {
    try {
      // Mark as processing
      await query(
        `UPDATE job_queue SET status = 'processing', attempts = attempts + 1 WHERE id = ?`,
        [job.id]
      );

      // Execute job handler
      const handler = jobHandlers[job.type];
      if (handler) {
        await handler(JSON.parse(job.payload));
      }

      // Mark as completed
      await query(
        `UPDATE job_queue SET status = 'completed', completed_at = NOW() WHERE id = ?`,
        [job.id]
      );
    } catch (err) {
      console.error(`Job ${job.id} failed:`, err);

      // Retry logic
      if (job.attempts < 3) {
        await query(
          `UPDATE job_queue SET status = 'pending', run_at = DATE_ADD(NOW(), INTERVAL ? MINUTE) WHERE id = ?`,
          [Math.pow(2, job.attempts), job.id]  // Exponential backoff
        );
      } else {
        await query(
          `UPDATE job_queue SET status = 'failed', error = ? WHERE id = ?`,
          [err.message, job.id]
        );
      }
    }
  }
}

// Job handlers registry
const jobHandlers = {
  'email:send': async (payload) => {
    const { to, subject, body } = payload;
    await sendEmail(to, subject, body);
  },

  'call:log': async (payload) => {
    // Post-call logging
    await query(
      `INSERT INTO call_history (...)`,
      [...]
    );
  },

  'cleanup:sessions': async () => {
    await query(`DELETE FROM sessions WHERE expires_at < NOW()`);
  }
};

// Start job processor (every 5 seconds)
function startJobProcessor() {
  setInterval(processJobs, 5000);
  console.log('Job processor started');
}

module.exports = { enqueue, startJobProcessor };
```

---

## Database Schema

```sql
-- Users with role-based access
CREATE TABLE users (
  id CHAR(36) PRIMARY KEY,
  username VARCHAR(50) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(255),
  roles JSON NOT NULL DEFAULT '[]',
  permissions JSON NOT NULL DEFAULT '[]',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_username (username),
  INDEX idx_active (is_active)
);

-- Active sessions (optional - JWT is stateless, but useful for "force logout")
CREATE TABLE sessions (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  token_hash VARCHAR(64) NOT NULL,  -- Hash of JWT for revocation
  ip_address VARCHAR(45),
  user_agent TEXT,
  expires_at TIMESTAMP NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user (user_id),
  INDEX idx_expires (expires_at),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Resources with X/Y/Z coordinates (PRESERVED FROM CURRENT SYSTEM)
CREATE TABLE resources (
  id CHAR(36) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  type VARCHAR(50) NOT NULL,
  address1 VARCHAR(255),
  address2 VARCHAR(255),
  city VARCHAR(100),
  state VARCHAR(50),
  zip VARCHAR(20),
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  x DOUBLE,  -- cos(lat) * cos(lon)
  y DOUBLE,  -- cos(lat) * sin(lon)
  z DOUBLE,  -- sin(lat)
  contact JSON DEFAULT '{}',
  status VARCHAR(20) DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_xyz (x, y, z),
  INDEX idx_type (type),
  INDEX idx_status (status),
  INDEX idx_zip (zip)
);

-- Call events (immutable log)
CREATE TABLE call_events (
  id CHAR(36) PRIMARY KEY,
  call_sid VARCHAR(50) NOT NULL,
  event_type VARCHAR(30) NOT NULL,
  payload JSON NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_call_sid (call_sid),
  INDEX idx_type_time (event_type, created_at),
  INDEX idx_created (created_at)
);

-- Chat rooms
CREATE TABLE chat_rooms (
  id CHAR(36) PRIMARY KEY,
  type ENUM('crisis', 'group', 'training') NOT NULL,
  name VARCHAR(100),
  status ENUM('active', 'closed') DEFAULT 'active',
  metadata JSON DEFAULT '{}',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  closed_at TIMESTAMP NULL,
  INDEX idx_type_status (type, status)
);

-- Chat messages
CREATE TABLE chat_messages (
  id CHAR(36) PRIMARY KEY,
  room_id CHAR(36) NOT NULL,
  sender_id CHAR(36),
  sender_type ENUM('volunteer', 'caller', 'system') NOT NULL,
  sender_name VARCHAR(100),  -- Denormalized for display
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_room_time (room_id, created_at),
  FULLTEXT idx_content (content),
  FOREIGN KEY (room_id) REFERENCES chat_rooms(id) ON DELETE CASCADE
);

-- Calendar/shifts
CREATE TABLE shifts (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  start_time TIMESTAMP NOT NULL,
  end_time TIMESTAMP NOT NULL,
  office VARCHAR(20),
  desk VARCHAR(20),
  status ENUM('scheduled', 'active', 'completed', 'no_show') DEFAULT 'scheduled',
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user_time (user_id, start_time),
  INDEX idx_time_status (start_time, status),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Background job queue
CREATE TABLE job_queue (
  id CHAR(36) PRIMARY KEY,
  type VARCHAR(50) NOT NULL,
  payload JSON NOT NULL,
  status ENUM('pending', 'processing', 'completed', 'failed') DEFAULT 'pending',
  priority INT DEFAULT 0,
  attempts INT DEFAULT 0,
  run_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  error TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  completed_at TIMESTAMP NULL,
  INDEX idx_status_run (status, run_at),
  INDEX idx_type (type)
);

-- Audit log
CREATE TABLE audit_log (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id CHAR(36),
  action VARCHAR(100) NOT NULL,
  entity_type VARCHAR(50),
  entity_id CHAR(36),
  details JSON,
  ip_address VARCHAR(45),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user (user_id),
  INDEX idx_entity (entity_type, entity_id),
  INDEX idx_created (created_at)
);
```

---

## Deployment

### PM2 Configuration

```javascript
// pm2.config.js
module.exports = {
  apps: [{
    name: 'crisis-app',
    script: 'src/index.js',
    instances: 2,              // Or 'max' for all CPUs
    exec_mode: 'cluster',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    // Graceful restart
    kill_timeout: 5000,
    wait_ready: true,
    listen_timeout: 10000,
    // Logging
    error_file: './logs/error.log',
    out_file: './logs/out.log',
    merge_logs: true,
    // Restart on memory limit
    max_memory_restart: '500M'
  }]
};
```

### NGINX Configuration

```nginx
upstream crisis_app {
    ip_hash;  # Sticky sessions for Socket.IO
    server 127.0.0.1:3000;
    server 127.0.0.1:3001;  # If running multiple instances
}

server {
    listen 443 ssl http2;
    server_name crisis.example.com;

    ssl_certificate /etc/ssl/certs/crisis.crt;
    ssl_certificate_key /etc/ssl/private/crisis.key;

    # API and Socket.IO
    location / {
        proxy_pass http://crisis_app;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # WebSocket timeout
        proxy_read_timeout 86400;
    }

    # Static files (if serving from same server)
    location /static {
        alias /var/www/crisis-app/public;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
}
```

### Systemd Service (Alternative to PM2)

```ini
# /etc/systemd/system/crisis-app.service
[Unit]
Description=Crisis Support Application
After=network.target mysql.service

[Service]
Type=simple
User=www-data
WorkingDirectory=/var/www/crisis-app
ExecStart=/usr/bin/node src/index.js
Restart=always
RestartSec=10
Environment=NODE_ENV=production
Environment=PORT=3000

[Install]
WantedBy=multi-user.target
```

---

## Migration Strategy

### Phase 1: Parallel Development
- Build Node.js app alongside existing PHP
- Same MySQL database
- New endpoints at `/api/v2/*`

### Phase 2: Feature Parity
- Migrate one module at a time
- Start with Resources (isolated, simple)
- Then Calendar, then Chat, then Telephony

### Phase 3: Frontend Integration
- Update JavaScript to call new endpoints
- Socket.IO replaces EventSource/polling
- Gradual rollout by feature

### Phase 4: PHP Deprecation
- Route traffic to Node.js
- Keep PHP as fallback briefly
- Remove PHP when stable

---

## Key Decisions Summary

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Runtime** | Node.js | Event loop handles real-time without process exhaustion |
| **Architecture** | Modular monolith | Simple deployment, clear boundaries |
| **Database** | MySQL 8 | Keep existing expertise and data |
| **Real-time** | Socket.IO | Battle-tested, handles reconnection |
| **Geospatial** | X/Y/Z system | Proven, fast, mathematically correct |
| **Queue** | MySQL table | No Redis needed at this scale |
| **ORM** | None (raw SQL) | Full control, no abstraction overhead |
| **API** | REST only | Simple, well-understood |

---

## What This Eliminates

| Current Problem | Solution |
|-----------------|----------|
| PHP-FPM process exhaustion | Node.js event loop handles thousands of connections |
| Session file locking | JWT tokens are stateless |
| EventSource zombie processes | Socket.IO in same process |
| File-based signaling | WebSocket in same process |
| 8 different `LoggedOn` values | Clean roles/permissions arrays |
| Cron cleanup scripts | Proper connection management |

---

## Document History

| Date | Change |
|------|--------|
| 2025-12-02 | Initial architecture plan |
| 2025-12-02 | Preserved X/Y/Z geospatial system |
| 2025-12-02 | Simplified to modular monolith, removed microservices/Redis/GraphQL |
| 2025-12-02 | Committed to Node.js, removed PHP option due to process model issues |
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ 
[timtravelstead]:~$ cat /home/1203785.cloudwaysapps.com/dgqtkqjasj/public_html/ARCHITECTURE_PLAN.md
# Crisis Support System - Architecture Plan

This document outlines how the system would be architected if built from scratch today, using Node.js with a simplified, maintainable stack.

---

## Why Node.js, Not PHP

The current PHP system has fundamental architectural problems stemming from PHP's process model:

### PHP's Process Model Problem

```
PHP-FPM Process Model:
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│  Request 1  │     │  Request 2  │     │  Request 3  │
│             │     │             │     │             │
│  PHP-FPM    │     │  PHP-FPM    │     │  PHP-FPM    │
│  Process 1  │     │  Process 2  │     │  Process 3  │
│             │     │             │     │             │
│  (blocked)  │     │  (blocked)  │     │  (blocked)  │
└─────────────┘     └─────────────┘     └─────────────┘
     │                   │                   │
     └───────────────────┴───────────────────┘
                         │
              Pool exhausted at ~20 processes
              = System-wide timeout errors
```

**Problems experienced:**
- `vccFeed.php` EventSource connections spawn processes that don't terminate
- Session file locking blocks concurrent requests from same user
- 80+ zombie PHP-FPM processes consuming 2GB+ memory
- Pool exhaustion causes 30-second timeouts across all functionality
- Required cron-based cleanup scripts as workaround

### Node.js Event Loop Model

```
Node.js Event Loop Model:
┌─────────────────────────────────────────────────────┐
│                 Single Node Process                  │
│                                                     │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐            │
│  │ Conn 1  │  │ Conn 2  │  │ Conn 3  │  ...1000s  │
│  └────┬────┘  └────┬────┘  └────┬────┘            │
│       │            │            │                  │
│       └────────────┴────────────┘                  │
│                    │                               │
│              Event Loop                            │
│         (non-blocking I/O)                         │
└─────────────────────────────────────────────────────┘
        │
        Single process handles thousands of
        concurrent connections efficiently
```

**Why this works for real-time:**
- Long-lived connections (WebSocket, SSE) don't spawn new processes
- Non-blocking I/O means one connection waiting for DB doesn't block others
- Socket.IO runs in same process - no IPC overhead
- Memory usage scales with connections, not processes

---

## Technology Stack

### Simplified, Maintainable Choices

| Layer | Technology | Rationale |
|-------|------------|-----------|
| **Runtime** | Node.js 20 LTS | Event loop handles real-time natively |
| **Language** | TypeScript (optional) | Type safety without complexity; can use plain JS |
| **Framework** | Express.js | Simple, universal knowledge, massive ecosystem |
| **Database** | MySQL 8 | Keep existing expertise; JSON columns for flexibility |
| **Real-time** | Socket.IO | Rooms, reconnection, fallbacks - battle-tested |
| **ORM/Query** | mysql2 + simple helpers | No ORM overhead; raw SQL when needed |
| **Process Mgmt** | PM2 | Clustering, monitoring, zero-downtime restarts |
| **Email** | Nodemailer | Direct replacement for PHPMailer |

### What We're NOT Using (and Why)

| Technology | Why Not |
|------------|---------|
| **Redis** | MySQL handles our scale; no need for separate cache infrastructure |
| **GraphQL** | REST is simpler; our queries are straightforward |
| **Microservices** | Adds deployment complexity without proportional benefit |
| **Kubernetes** | Overkill for 10-50 concurrent users |
| **Prisma/TypeORM** | ORM overhead not justified; raw SQL is fine |
| **NestJS** | Decorator-heavy DI framework adds learning curve |

---

## Architecture: Modular Monolith

One application with clear internal boundaries, not distributed services:

```
┌─────────────────────────────────────────────────────────────────┐
│                        NGINX                                     │
│              (reverse proxy, SSL, static files)                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                     Node.js Application                          │
│                        (PM2 managed)                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│   │  Identity   │  │  Telephony  │  │    Chat     │            │
│   │   Module    │  │   Module    │  │   Module    │            │
│   │             │  │             │  │             │            │
│   │ • Login     │  │ • Twilio    │  │ • 1:1 chat  │            │
│   │ • JWT auth  │  │   webhooks  │  │ • Group chat│            │
│   │ • Roles     │  │ • Call ctrl │  │ • Moderation│            │
│   │ • Sessions  │  │ • Conference│  │ • History   │            │
│   └─────────────┘  └─────────────┘  └─────────────┘            │
│                                                                  │
│   ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│   │  Training   │  │  Resources  │  │  Calendar   │            │
│   │   Module    │  │   Module    │  │   Module    │            │
│   │             │  │             │  │             │            │
│   │ • WebRTC    │  │ • CRUD      │  │ • Shifts    │            │
│   │   signaling │  │ • X/Y/Z     │  │ • Schedule  │            │
│   │ • Screen    │  │   search    │  │ • Availabil │            │
│   │   share     │  │ • Bulk ops  │  │   ity       │            │
│   └─────────────┘  └─────────────┘  └─────────────┘            │
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │                   Shared Services                        │   │
│   │                                                          │   │
│   │  • Database connection pool (mysql2)                     │   │
│   │  • Socket.IO instance (real-time events)                 │   │
│   │  • Auth middleware (JWT validation)                      │   │
│   │  • Email service (Nodemailer)                            │   │
│   │  • Audit logging                                         │   │
│   │  • Background job runner (simple setTimeout/setInterval) │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                          MySQL 8                                 │
│                                                                  │
│  • Users & sessions     • Call history    • Chat messages       │
│  • Resources (X/Y/Z)    • Job queue       • Audit log           │
└─────────────────────────────────────────────────────────────────┘
```

**Total components: 3** (Nginx, Node app, MySQL)

**Skills needed:**
1. JavaScript/TypeScript
2. MySQL
3. Basic Linux server admin

---

## Project Structure

```
/crisis-app
├── src/
│   ├── index.js                 # App entry point
│   ├── config/
│   │   ├── database.js          # MySQL connection pool
│   │   ├── socket.js            # Socket.IO setup
│   │   └── env.js               # Environment variables
│   │
│   ├── middleware/
│   │   ├── auth.js              # JWT validation
│   │   ├── permissions.js       # Role/permission checks
│   │   └── errorHandler.js      # Global error handling
│   │
│   ├── modules/
│   │   ├── identity/
│   │   │   ├── routes.js        # /api/auth/*, /api/users/*
│   │   │   ├── service.js       # Business logic
│   │   │   └── queries.js       # SQL queries
│   │   │
│   │   ├── telephony/
│   │   │   ├── routes.js        # /api/calls/*, /webhooks/twilio/*
│   │   │   ├── service.js
│   │   │   ├── queries.js
│   │   │   └── twilio.js        # Twilio SDK wrapper
│   │   │
│   │   ├── chat/
│   │   │   ├── routes.js        # /api/chat/*
│   │   │   ├── service.js
│   │   │   ├── queries.js
│   │   │   └── socketHandlers.js # Socket.IO events
│   │   │
│   │   ├── training/
│   │   │   ├── routes.js
│   │   │   ├── service.js
│   │   │   └── socketHandlers.js # WebRTC signaling
│   │   │
│   │   ├── resources/
│   │   │   ├── routes.js        # /api/resources/*
│   │   │   ├── service.js
│   │   │   ├── queries.js
│   │   │   └── geo.js           # X/Y/Z coordinate math
│   │   │
│   │   └── calendar/
│   │       ├── routes.js        # /api/calendar/*
│   │       ├── service.js
│   │       └── queries.js
│   │
│   ├── shared/
│   │   ├── db.js                # Query helpers
│   │   ├── email.js             # Nodemailer wrapper
│   │   ├── audit.js             # Audit logging
│   │   └── jobs.js              # Background job runner
│   │
│   └── public/                  # Static files (if not using separate frontend)
│
├── package.json
├── pm2.config.js                # PM2 process config
└── .env                         # Environment variables
```

---

## Core Implementation Examples

### 1. Application Entry Point

```javascript
// src/index.js
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const helmet = require('helmet');
const cors = require('cors');

const db = require('./config/database');
const { authMiddleware } = require('./middleware/auth');
const { errorHandler } = require('./middleware/errorHandler');

// Import route modules
const identityRoutes = require('./modules/identity/routes');
const telephonyRoutes = require('./modules/telephony/routes');
const chatRoutes = require('./modules/chat/routes');
const trainingRoutes = require('./modules/training/routes');
const resourceRoutes = require('./modules/resources/routes');
const calendarRoutes = require('./modules/calendar/routes');

// Import socket handlers
const chatSocketHandlers = require('./modules/chat/socketHandlers');
const trainingSocketHandlers = require('./modules/training/socketHandlers');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: process.env.ALLOWED_ORIGINS?.split(',') || '*' }
});

// Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Public routes (no auth)
app.use('/api/auth', identityRoutes.public);
app.use('/webhooks/twilio', telephonyRoutes.webhooks);  // Twilio callbacks

// Protected routes
app.use('/api', authMiddleware);
app.use('/api/users', identityRoutes.protected);
app.use('/api/calls', telephonyRoutes.protected);
app.use('/api/chat', chatRoutes);
app.use('/api/training', trainingRoutes);
app.use('/api/resources', resourceRoutes);
app.use('/api/calendar', calendarRoutes);

// Error handling
app.use(errorHandler);

// Socket.IO authentication
io.use(async (socket, next) => {
  try {
    const token = socket.handshake.auth.token;
    const user = await verifyToken(token);
    socket.user = user;
    next();
  } catch (err) {
    next(new Error('Authentication failed'));
  }
});

// Socket.IO connection handling
io.on('connection', (socket) => {
  const user = socket.user;
  console.log(`User connected: ${user.username}`);

  // Auto-join relevant rooms
  socket.join(`user:${user.id}`);
  if (user.roles.includes('volunteer')) socket.join('volunteers');
  if (user.roles.includes('admin')) socket.join('admins');

  // Register module-specific handlers
  chatSocketHandlers(socket, io);
  trainingSocketHandlers(socket, io);

  socket.on('disconnect', () => {
    console.log(`User disconnected: ${user.username}`);
  });
});

// Make io available to route handlers
app.set('io', io);

// Start server
const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
```

### 2. Database Connection Pool

```javascript
// src/config/database.js
const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 20,
  queueLimit: 0,
  enableKeepAlive: true,
  keepAliveInitialDelay: 0
});

// Simple query helper
async function query(sql, params = []) {
  const [rows] = await pool.execute(sql, params);
  return rows;
}

// Transaction helper
async function transaction(callback) {
  const conn = await pool.getConnection();
  await conn.beginTransaction();
  try {
    const result = await callback(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

module.exports = { pool, query, transaction };
```

### 3. JWT Authentication

```javascript
// src/middleware/auth.js
const jwt = require('jsonwebtoken');
const { query } = require('../config/database');

const JWT_SECRET = process.env.JWT_SECRET;
const JWT_EXPIRES = '8h';  // Match current 8-hour session

// Generate token on login
function generateToken(user) {
  return jwt.sign(
    {
      userId: user.id,
      username: user.username,
      roles: user.roles
    },
    JWT_SECRET,
    { expiresIn: JWT_EXPIRES }
  );
}

// Middleware to validate token
async function authMiddleware(req, res, next) {
  const authHeader = req.headers.authorization;
  const token = authHeader?.startsWith('Bearer ')
    ? authHeader.slice(7)
    : req.cookies?.token;

  if (!token) {
    return res.status(401).json({ error: 'No token provided' });
  }

  try {
    const payload = jwt.verify(token, JWT_SECRET);

    // Optionally fetch fresh user data from DB
    const [user] = await query(
      'SELECT id, username, full_name, roles, permissions FROM users WHERE id = ? AND is_active = 1',
      [payload.userId]
    );

    if (!user) {
      return res.status(401).json({ error: 'User not found or inactive' });
    }

    // Parse JSON fields
    user.roles = JSON.parse(user.roles || '[]');
    user.permissions = JSON.parse(user.permissions || '[]');

    req.user = user;
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ error: 'Token expired' });
    }
    return res.status(401).json({ error: 'Invalid token' });
  }
}

// Permission check middleware factory
function requirePermission(...requiredPermissions) {
  return (req, res, next) => {
    const user = req.user;

    // Admin has all permissions
    if (user.permissions.includes('admin:*')) {
      return next();
    }

    // Check if user has any of the required permissions
    const hasPermission = requiredPermissions.some(
      perm => user.permissions.includes(perm)
    );

    if (!hasPermission) {
      return res.status(403).json({ error: 'Permission denied' });
    }

    next();
  };
}

// Role check middleware factory
function requireRole(...requiredRoles) {
  return (req, res, next) => {
    const hasRole = requiredRoles.some(role => req.user.roles.includes(role));
    if (!hasRole) {
      return res.status(403).json({ error: 'Role not authorized' });
    }
    next();
  };
}

module.exports = {
  generateToken,
  authMiddleware,
  requirePermission,
  requireRole
};
```

### 4. Resources Module with X/Y/Z Geospatial

```javascript
// src/modules/resources/geo.js

/**
 * Convert latitude/longitude to 3D Cartesian unit vector coordinates.
 * This is the proven approach from the current system.
 */
function computeCartesian(lat, lon) {
  const latRad = (lat * Math.PI) / 180;
  const lonRad = (lon * Math.PI) / 180;

  return {
    x: Math.cos(latRad) * Math.cos(lonRad),
    y: Math.cos(latRad) * Math.sin(lonRad),
    z: Math.sin(latRad)
  };
}

/**
 * Calculate cosine threshold for distance filtering.
 * Using dot product: cos(angle) >= threshold means within radius.
 */
function getCosThreshold(radiusMiles) {
  const EARTH_RADIUS_MILES = 3959;
  return Math.cos(radiusMiles / EARTH_RADIUS_MILES);
}

module.exports = { computeCartesian, getCosThreshold };
```

```javascript
// src/modules/resources/queries.js
const { query } = require('../../config/database');
const { computeCartesian, getCosThreshold } = require('./geo');

/**
 * Find resources near a location using X/Y/Z dot product.
 * This is the same algorithm as the current PHP system.
 */
async function findNearby(lat, lon, radiusMiles, options = {}) {
  const { type, status = 'active', limit = 500 } = options;
  const { x, y, z } = computeCartesian(lat, lon);
  const cosTheta = getCosThreshold(radiusMiles);

  let sql = `
    SELECT
      id, name, type, address1, address2, city, state, zip,
      latitude, longitude,
      ROUND(3959 * ACOS(
        LEAST(1.0, GREATEST(-1.0, x * ? + y * ? + z * ?))
      ), 1) AS distance
    FROM resources
    WHERE x IS NOT NULL
      AND y IS NOT NULL
      AND z IS NOT NULL
      AND (x * ? + y * ? + z * ?) >= ?
      AND status = ?
  `;

  const params = [x, y, z, x, y, z, cosTheta, status];

  if (type) {
    sql += ' AND type = ?';
    params.push(type);
  }

  sql += ' ORDER BY distance LIMIT ?';
  params.push(limit);

  return query(sql, params);
}

/**
 * Get ZIP code coordinates from lookup table.
 */
async function getZipCoordinates(zipCode) {
  const [result] = await query(
    `SELECT latitude, longitude, City as city, State as state, locationText
     FROM ZipCodesPostal
     WHERE Zip = ? AND locationtype = 'PRIMARY'
     LIMIT 1`,
    [zipCode]
  );
  return result;
}

/**
 * Insert or update a resource, computing X/Y/Z from lat/lon.
 */
async function upsertResource(resource) {
  const { latitude, longitude } = resource;
  let x = null, y = null, z = null;

  if (latitude && longitude) {
    const coords = computeCartesian(latitude, longitude);
    x = coords.x;
    y = coords.y;
    z = coords.z;
  }

  if (resource.id) {
    // Update
    await query(
      `UPDATE resources SET
        name = ?, type = ?, address1 = ?, address2 = ?,
        city = ?, state = ?, zip = ?,
        latitude = ?, longitude = ?, x = ?, y = ?, z = ?,
        contact = ?, status = ?, updated_at = NOW()
       WHERE id = ?`,
      [
        resource.name, resource.type, resource.address1, resource.address2,
        resource.city, resource.state, resource.zip,
        latitude, longitude, x, y, z,
        JSON.stringify(resource.contact || {}), resource.status || 'active',
        resource.id
      ]
    );
    return resource.id;
  } else {
    // Insert
    const result = await query(
      `INSERT INTO resources
        (id, name, type, address1, address2, city, state, zip,
         latitude, longitude, x, y, z, contact, status, created_at)
       VALUES (UUID(), ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())`,
      [
        resource.name, resource.type, resource.address1, resource.address2,
        resource.city, resource.state, resource.zip,
        latitude, longitude, x, y, z,
        JSON.stringify(resource.contact || {}), resource.status || 'active'
      ]
    );
    return result.insertId;
  }
}

module.exports = { findNearby, getZipCoordinates, upsertResource };
```

```javascript
// src/modules/resources/routes.js
const express = require('express');
const router = express.Router();
const { requirePermission } = require('../../middleware/auth');
const resourceQueries = require('./queries');

// GET /api/resources?zip=10001&radius=25&type=housing
router.get('/', async (req, res, next) => {
  try {
    const { zip, radius = 25, type } = req.query;

    if (!zip) {
      return res.status(400).json({ error: 'ZIP code required' });
    }

    // Look up ZIP coordinates
    const zipData = await resourceQueries.getZipCoordinates(zip);
    if (!zipData) {
      return res.status(404).json({ error: 'ZIP code not found' });
    }

    // Find nearby resources
    const resources = await resourceQueries.findNearby(
      zipData.latitude,
      zipData.longitude,
      parseInt(radius),
      { type }
    );

    res.json({
      search: {
        zip,
        place: zipData.locationText,
        city: zipData.city,
        state: zipData.state,
        radius: parseInt(radius)
      },
      count: resources.length,
      resources
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/resources/:id
router.get('/:id', async (req, res, next) => {
  try {
    const [resource] = await resourceQueries.getById(req.params.id);
    if (!resource) {
      return res.status(404).json({ error: 'Resource not found' });
    }
    res.json(resource);
  } catch (err) {
    next(err);
  }
});

// POST /api/resources (requires permission)
router.post('/', requirePermission('resources:create'), async (req, res, next) => {
  try {
    const id = await resourceQueries.upsertResource(req.body);
    res.status(201).json({ id, message: 'Resource created' });
  } catch (err) {
    next(err);
  }
});

// PUT /api/resources/:id (requires permission)
router.put('/:id', requirePermission('resources:update'), async (req, res, next) => {
  try {
    await resourceQueries.upsertResource({ ...req.body, id: req.params.id });
    res.json({ message: 'Resource updated' });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
```

### 5. Real-Time Chat with Socket.IO

```javascript
// src/modules/chat/socketHandlers.js

module.exports = function(socket, io) {
  const user = socket.user;

  // Join a chat room
  socket.on('chat:join', async (roomId) => {
    socket.join(`chat:${roomId}`);

    // Notify others in room
    socket.to(`chat:${roomId}`).emit('chat:user-joined', {
      roomId,
      user: { id: user.id, name: user.full_name },
      timestamp: new Date()
    });
  });

  // Leave a chat room
  socket.on('chat:leave', (roomId) => {
    socket.leave(`chat:${roomId}`);

    socket.to(`chat:${roomId}`).emit('chat:user-left', {
      roomId,
      user: { id: user.id, name: user.full_name },
      timestamp: new Date()
    });
  });

  // Send a message
  socket.on('chat:message', async (data) => {
    const { roomId, content } = data;

    // Save to database
    const message = await saveMessage(roomId, user.id, content);

    // Broadcast to room (including sender for confirmation)
    io.to(`chat:${roomId}`).emit('chat:message', {
      id: message.id,
      roomId,
      sender: { id: user.id, name: user.full_name },
      content,
      timestamp: message.created_at
    });
  });

  // Typing indicator
  socket.on('chat:typing', (roomId) => {
    socket.to(`chat:${roomId}`).emit('chat:typing', {
      roomId,
      user: { id: user.id, name: user.full_name }
    });
  });
};
```

### 6. Twilio Webhook Handlers

```javascript
// src/modules/telephony/routes.js
const express = require('express');
const router = express.Router();
const twilio = require('twilio');
const { query } = require('../../config/database');

// Twilio webhook validation middleware
const validateTwilioRequest = twilio.webhook({ validate: process.env.NODE_ENV === 'production' });

// Webhook routes (NO AUTH - called by Twilio servers)
const webhookRouter = express.Router();

// POST /webhooks/twilio/incoming - Initial call handler
webhookRouter.post('/incoming', validateTwilioRequest, async (req, res) => {
  const { CallSid, From, FromCity, FromState, FromZip } = req.body;

  // Log incoming call
  await query(
    `INSERT INTO call_events (id, call_sid, event_type, payload, created_at)
     VALUES (UUID(), ?, 'incoming', ?, NOW())`,
    [CallSid, JSON.stringify({ from: From, city: FromCity, state: FromState, zip: FromZip })]
  );

  // Generate TwiML response
  const twiml = new twilio.twiml.VoiceResponse();
  twiml.say('Thank you for calling. Please hold while we connect you.');
  twiml.dial().conference({
    startConferenceOnEnter: true,
    endConferenceOnExit: false,
    statusCallback: '/webhooks/twilio/conference-status',
    statusCallbackEvent: ['join', 'leave']
  }, `call-${CallSid}`);

  // Notify volunteers via Socket.IO
  const io = req.app.get('io');
  io.to('volunteers').emit('call:incoming', {
    callSid: CallSid,
    from: From,
    location: { city: FromCity, state: FromState, zip: FromZip },
    timestamp: new Date()
  });

  res.type('text/xml').send(twiml.toString());
});

// POST /webhooks/twilio/conference-status
webhookRouter.post('/conference-status', validateTwilioRequest, async (req, res) => {
  const { ConferenceSid, CallSid, StatusCallbackEvent } = req.body;

  await query(
    `INSERT INTO call_events (id, call_sid, event_type, payload, created_at)
     VALUES (UUID(), ?, ?, ?, NOW())`,
    [CallSid, `conference_${StatusCallbackEvent}`, JSON.stringify(req.body)]
  );

  res.sendStatus(200);
});

// Protected routes (require auth)
const protectedRouter = express.Router();

// POST /api/calls/:sid/answer - Volunteer answers call
protectedRouter.post('/:sid/answer', async (req, res, next) => {
  try {
    const { sid } = req.params;
    const user = req.user;

    // Join volunteer to conference
    const client = twilio(process.env.TWILIO_ACCOUNT_SID, process.env.TWILIO_AUTH_TOKEN);

    // ... Twilio API calls to connect volunteer

    // Notify other volunteers call was answered
    const io = req.app.get('io');
    io.to('volunteers').emit('call:answered', {
      callSid: sid,
      answeredBy: { id: user.id, name: user.full_name },
      timestamp: new Date()
    });

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

module.exports = {
  webhooks: webhookRouter,
  protected: protectedRouter
};
```

### 7. Background Jobs (No Redis Needed)

```javascript
// src/shared/jobs.js
const { query } = require('../config/database');

/**
 * Simple database-backed job queue.
 * No Redis required - MySQL handles this scale fine.
 */

// Add a job to the queue
async function enqueue(type, payload, options = {}) {
  const { runAt = new Date(), priority = 0 } = options;

  await query(
    `INSERT INTO job_queue (id, type, payload, status, priority, run_at, created_at)
     VALUES (UUID(), ?, ?, 'pending', ?, ?, NOW())`,
    [type, JSON.stringify(payload), priority, runAt]
  );
}

// Process pending jobs (run this on interval)
async function processJobs() {
  // Get batch of pending jobs
  const jobs = await query(
    `SELECT id, type, payload, attempts
     FROM job_queue
     WHERE status = 'pending' AND run_at <= NOW()
     ORDER BY priority DESC, created_at ASC
     LIMIT 10
     FOR UPDATE SKIP LOCKED`
  );

  for (const job of jobs) {
    try {
      // Mark as processing
      await query(
        `UPDATE job_queue SET status = 'processing', attempts = attempts + 1 WHERE id = ?`,
        [job.id]
      );

      // Execute job handler
      const handler = jobHandlers[job.type];
      if (handler) {
        await handler(JSON.parse(job.payload));
      }

      // Mark as completed
      await query(
        `UPDATE job_queue SET status = 'completed', completed_at = NOW() WHERE id = ?`,
        [job.id]
      );
    } catch (err) {
      console.error(`Job ${job.id} failed:`, err);

      // Retry logic
      if (job.attempts < 3) {
        await query(
          `UPDATE job_queue SET status = 'pending', run_at = DATE_ADD(NOW(), INTERVAL ? MINUTE) WHERE id = ?`,
          [Math.pow(2, job.attempts), job.id]  // Exponential backoff
        );
      } else {
        await query(
          `UPDATE job_queue SET status = 'failed', error = ? WHERE id = ?`,
          [err.message, job.id]
        );
      }
    }
  }
}

// Job handlers registry
const jobHandlers = {
  'email:send': async (payload) => {
    const { to, subject, body } = payload;
    await sendEmail(to, subject, body);
  },

  'call:log': async (payload) => {
    // Post-call logging
    await query(
      `INSERT INTO call_history (...)`,
      [...]
    );
  },

  'cleanup:sessions': async () => {
    await query(`DELETE FROM sessions WHERE expires_at < NOW()`);
  }
};

// Start job processor (every 5 seconds)
function startJobProcessor() {
  setInterval(processJobs, 5000);
  console.log('Job processor started');
}

module.exports = { enqueue, startJobProcessor };
```

---

## Database Schema

```sql
-- Users with role-based access
CREATE TABLE users (
  id CHAR(36) PRIMARY KEY,
  username VARCHAR(50) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(255),
  roles JSON NOT NULL DEFAULT '[]',
  permissions JSON NOT NULL DEFAULT '[]',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_username (username),
  INDEX idx_active (is_active)
);

-- Active sessions (optional - JWT is stateless, but useful for "force logout")
CREATE TABLE sessions (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  token_hash VARCHAR(64) NOT NULL,  -- Hash of JWT for revocation
  ip_address VARCHAR(45),
  user_agent TEXT,
  expires_at TIMESTAMP NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user (user_id),
  INDEX idx_expires (expires_at),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Resources with X/Y/Z coordinates (PRESERVED FROM CURRENT SYSTEM)
CREATE TABLE resources (
  id CHAR(36) PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  type VARCHAR(50) NOT NULL,
  address1 VARCHAR(255),
  address2 VARCHAR(255),
  city VARCHAR(100),
  state VARCHAR(50),
  zip VARCHAR(20),
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  x DOUBLE,  -- cos(lat) * cos(lon)
  y DOUBLE,  -- cos(lat) * sin(lon)
  z DOUBLE,  -- sin(lat)
  contact JSON DEFAULT '{}',
  status VARCHAR(20) DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_xyz (x, y, z),
  INDEX idx_type (type),
  INDEX idx_status (status),
  INDEX idx_zip (zip)
);

-- Call events (immutable log)
CREATE TABLE call_events (
  id CHAR(36) PRIMARY KEY,
  call_sid VARCHAR(50) NOT NULL,
  event_type VARCHAR(30) NOT NULL,
  payload JSON NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_call_sid (call_sid),
  INDEX idx_type_time (event_type, created_at),
  INDEX idx_created (created_at)
);

-- Chat rooms
CREATE TABLE chat_rooms (
  id CHAR(36) PRIMARY KEY,
  type ENUM('crisis', 'group', 'training') NOT NULL,
  name VARCHAR(100),
  status ENUM('active', 'closed') DEFAULT 'active',
  metadata JSON DEFAULT '{}',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  closed_at TIMESTAMP NULL,
  INDEX idx_type_status (type, status)
);

-- Chat messages
CREATE TABLE chat_messages (
  id CHAR(36) PRIMARY KEY,
  room_id CHAR(36) NOT NULL,
  sender_id CHAR(36),
  sender_type ENUM('volunteer', 'caller', 'system') NOT NULL,
  sender_name VARCHAR(100),  -- Denormalized for display
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_room_time (room_id, created_at),
  FULLTEXT idx_content (content),
  FOREIGN KEY (room_id) REFERENCES chat_rooms(id) ON DELETE CASCADE
);

-- Calendar/shifts
CREATE TABLE shifts (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  start_time TIMESTAMP NOT NULL,
  end_time TIMESTAMP NOT NULL,
  office VARCHAR(20),
  desk VARCHAR(20),
  status ENUM('scheduled', 'active', 'completed', 'no_show') DEFAULT 'scheduled',
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user_time (user_id, start_time),
  INDEX idx_time_status (start_time, status),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Background job queue
CREATE TABLE job_queue (
  id CHAR(36) PRIMARY KEY,
  type VARCHAR(50) NOT NULL,
  payload JSON NOT NULL,
  status ENUM('pending', 'processing', 'completed', 'failed') DEFAULT 'pending',
  priority INT DEFAULT 0,
  attempts INT DEFAULT 0,
  run_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  error TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  completed_at TIMESTAMP NULL,
  INDEX idx_status_run (status, run_at),
  INDEX idx_type (type)
);

-- Audit log
CREATE TABLE audit_log (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id CHAR(36),
  action VARCHAR(100) NOT NULL,
  entity_type VARCHAR(50),
  entity_id CHAR(36),
  details JSON,
  ip_address VARCHAR(45),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_user (user_id),
  INDEX idx_entity (entity_type, entity_id),
  INDEX idx_created (created_at)
);
```

---

## Deployment

### PM2 Configuration

```javascript
// pm2.config.js
module.exports = {
  apps: [{
    name: 'crisis-app',
    script: 'src/index.js',
    instances: 2,              // Or 'max' for all CPUs
    exec_mode: 'cluster',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    // Graceful restart
    kill_timeout: 5000,
    wait_ready: true,
    listen_timeout: 10000,
    // Logging
    error_file: './logs/error.log',
    out_file: './logs/out.log',
    merge_logs: true,
    // Restart on memory limit
    max_memory_restart: '500M'
  }]
};
```

### NGINX Configuration

```nginx
upstream crisis_app {
    ip_hash;  # Sticky sessions for Socket.IO
    server 127.0.0.1:3000;
    server 127.0.0.1:3001;  # If running multiple instances
}

server {
    listen 443 ssl http2;
    server_name crisis.example.com;

    ssl_certificate /etc/ssl/certs/crisis.crt;
    ssl_certificate_key /etc/ssl/private/crisis.key;

    # API and Socket.IO
    location / {
        proxy_pass http://crisis_app;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # WebSocket timeout
        proxy_read_timeout 86400;
    }

    # Static files (if serving from same server)
    location /static {
        alias /var/www/crisis-app/public;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
}
```

### Systemd Service (Alternative to PM2)

```ini
# /etc/systemd/system/crisis-app.service
[Unit]
Description=Crisis Support Application
After=network.target mysql.service

[Service]
Type=simple
User=www-data
WorkingDirectory=/var/www/crisis-app
ExecStart=/usr/bin/node src/index.js
Restart=always
RestartSec=10
Environment=NODE_ENV=production
Environment=PORT=3000

[Install]
WantedBy=multi-user.target
```

---

## Migration Strategy

### Phase 1: Parallel Development
- Build Node.js app alongside existing PHP
- Same MySQL database
- New endpoints at `/api/v2/*`

### Phase 2: Feature Parity
- Migrate one module at a time
- Start with Resources (isolated, simple)
- Then Calendar, then Chat, then Telephony

### Phase 3: Frontend Integration
- Update JavaScript to call new endpoints
- Socket.IO replaces EventSource/polling
- Gradual rollout by feature

### Phase 4: PHP Deprecation
- Route traffic to Node.js
- Keep PHP as fallback briefly
- Remove PHP when stable

---

## Key Decisions Summary

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Runtime** | Node.js | Event loop handles real-time without process exhaustion |
| **Architecture** | Modular monolith | Simple deployment, clear boundaries |
| **Database** | MySQL 8 | Keep existing expertise and data |
| **Real-time** | Socket.IO | Battle-tested, handles reconnection |
| **Geospatial** | X/Y/Z system | Proven, fast, mathematically correct |
| **Queue** | MySQL table | No Redis needed at this scale |
| **ORM** | None (raw SQL) | Full control, no abstraction overhead |
| **API** | REST only | Simple, well-understood |

---

## What This Eliminates

| Current Problem | Solution |
|-----------------|----------|
| PHP-FPM process exhaustion | Node.js event loop handles thousands of connections |
| Session file locking | JWT tokens are stateless |
| EventSource zombie processes | Socket.IO in same process |
| File-based signaling | WebSocket in same process |
| 8 different `LoggedOn` values | Clean roles/permissions arrays |
| Cron cleanup scripts | Proper connection management |

---

## Document History

| Date | Change |
|------|--------|
| 2025-12-02 | Initial architecture plan |
| 2025-12-02 | Preserved X/Y/Z geospatial system |
| 2025-12-02 | Simplified to modular monolith, removed microservices/Redis/GraphQL |
| 2025-12-02 | Committed to Node.js, removed PHP option due to process model issues |
