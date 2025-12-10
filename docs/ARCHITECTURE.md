# VCC Node Architecture

## Core Design Principle

**WebSocket connection IS the session.** No separate session management, no database polling, no file locking.

---

## Quick Reference

### Login Flow (Client)
```javascript
// 1. Authenticate via HTTP
const response = await fetch('/api/identity/login', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    username: 'volunteer1',
    password: 'secret',
    role: 'volunteer',        // or 'trainer', 'admin', etc.
    hotlineId: 1,             // optional
    isChatOnly: false,        // optional
    traineeIds: [2, 3]        // optional, for trainers only
  })
});
const { token } = await response.json();

// 2. Connect WebSocket with token
const socket = io('wss://vccnode.org', {
  auth: { token }
});

// 3. User is online when 'connected' event fires
socket.on('connected', (data) => {
  console.log(`Logged in as ${data.username} (${data.role})`);
  console.log('Capabilities:', data.capabilities);
});

// 4. Logout
socket.emit('logout');  // or just close the connection
```

### API Endpoints
| Endpoint | Method | Auth | Description |
|----------|--------|------|-------------|
| `/health` | GET | No | Server status + online counts |
| `/api/status` | GET | No | Detailed stats |
| `/api/identity/login` | POST | No | Authenticate, get JWT |
| `/api/identity/verify` | POST | No | Verify password only |
| `/api/identity/trainees` | GET | No | Available trainees list |
| `/api/identity/hotlines` | GET | No | Available hotlines |
| `/api/identity/roles` | GET | No | All role definitions |
| `/api/identity/refresh` | POST | JWT | Refresh token |

### WebSocket Events (Client → Server)
| Event | Payload | Description |
|-------|---------|-------------|
| `logout` | - | Explicit logout |
| `ping` | - | Keep-alive, returns `{ pong, serverTime }` |
| `users:online` | - | Get online users list |
| `user:setHotline` | `{ hotlineId }` | Change hotline |
| `user:setChatOnly` | `{ isChatOnly }` | Toggle chat-only mode |

### WebSocket Events (Server → Client)
| Event | Payload | Description |
|-------|---------|-------------|
| `connected` | `{ userId, username, role, capabilities, isNewLogin }` | Connection successful |
| `user:online` | `{ userId, username, firstName, lastName, role }` | Another user came online |
| `user:offline` | `{ userId, username }` | Another user went offline |
| `force_logout` | `{ reason }` | Admin forced logout |
| `server:shutdown` | `{ message }` | Server restarting |

---

## Authentication Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           LOGIN FLOW                                     │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  1. User submits credentials                                            │
│          │                                                               │
│          ▼                                                               │
│  2. POST /api/identity/login                                            │
│     - Verify password (bcrypt)                                          │
│     - Check user has permission for requested role                      │
│     - Generate JWT (contains: userId, username, role, permissions)      │
│     - Return JWT to client                                              │
│          │                                                               │
│          ▼                                                               │
│  3. Client establishes WebSocket with JWT                               │
│     const socket = io({ auth: { token: jwt } });                        │
│          │                                                               │
│          ▼                                                               │
│  4. Server validates JWT, registers connection                          │
│     - Add to in-memory connectedUsers Map                               │
│     - Join appropriate rooms (role-based, hotline-based)                │
│     - Write session row to DB (audit only)                              │
│     - Broadcast "user online" to relevant parties                       │
│          │                                                               │
│          ▼                                                               │
│  5. USER IS NOW ONLINE                                                  │
│     - Can receive calls/chats                                           │
│     - Appears in volunteer lists                                        │
│     - All state checked via in-memory Map                               │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Logout / Disconnect Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         LOGOUT FLOW                                      │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  Trigger: Manual logout, browser close, network drop, tab close         │
│          │                                                               │
│          ▼                                                               │
│  1. WebSocket 'disconnect' event fires                                  │
│          │                                                               │
│          ▼                                                               │
│  2. Server handles disconnect                                           │
│     - Remove socket from user's connection set                          │
│     - If user has no remaining connections:                             │
│       → Remove from connectedUsers Map                                  │
│       → Update session row (logout_at, reason)                          │
│       → Clean up any active calls/chats                                 │
│       → Broadcast "user offline" to relevant parties                    │
│          │                                                               │
│          ▼                                                               │
│  3. USER IS NOW OFFLINE (instant)                                       │
│     - Removed from call routing                                         │
│     - Removed from volunteer lists                                      │
│     - No database polling required                                      │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## State Management

### In-Memory State (Source of Truth for "Online")

```javascript
// Who is connected right now?
const connectedUsers = new Map();
// Structure: userId → {
//   sockets: Set<socketId>,
//   role: 'volunteer' | 'trainer' | 'admin' | ...,
//   username: string,
//   hotlineId: number,
//   loginAt: Date
// }

// What calls are active?
const activeCalls = new Map();
// Structure: callSid → {
//   odId: number,
//   volunteerId: number,
//   status: 'ringing' | 'connected' | 'on_hold',
//   startedAt: Date
// }

// What chats are active?
const activeChats = new Map();
// Structure: chatId → {
//   odId: number,
//   oderId: number,
//   status: 'active',
//   startedAt: Date
// }

// Training sessions?
const trainingSessions = new Map();
// Structure: trainerId → {
//   odId: Set<traineeId>,
//   odrollerId: trainerId | traineeId,
//   roomId: string
// }
```

### Database (Audit Trail + Recovery)

```sql
-- Written on login, updated on logout. Never read for auth.
CREATE TABLE sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    role_code VARCHAR(20) NOT NULL,
    hotline_id INT,
    login_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    logout_at TIMESTAMP NULL,
    logout_reason ENUM('manual', 'disconnect', 'timeout', 'forced', 'server_restart'),

    FOREIGN KEY (user_id) REFERENCES users(id),
    INDEX idx_user (user_id),
    INDEX idx_login (login_at)
);

-- Written when call starts/ends. Historical record.
CREATE TABLE call_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    call_sid VARCHAR(50) NOT NULL,
    volunteer_id INT NOT NULL,
    caller_phone VARCHAR(20),
    caller_city VARCHAR(50),
    caller_state VARCHAR(20),
    hotline_id INT,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    connected_at TIMESTAMP NULL,
    ended_at TIMESTAMP NULL,
    duration_seconds INT,

    FOREIGN KEY (volunteer_id) REFERENCES users(id),
    INDEX idx_call_sid (call_sid),
    INDEX idx_volunteer (volunteer_id),
    INDEX idx_date (started_at)
);

-- Written when chat starts/ends. Historical record.
CREATE TABLE chat_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    chat_id VARCHAR(30) NOT NULL,
    volunteer_id INT NOT NULL,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP NULL,
    message_count INT DEFAULT 0,

    FOREIGN KEY (volunteer_id) REFERENCES users(id),
    INDEX idx_chat (chat_id),
    INDEX idx_volunteer (volunteer_id)
);
```

---

## Request Authentication

### WebSocket Events (Most Traffic)
```javascript
// Already authenticated - socket.user populated on connect
socket.on('some_event', (data) => {
  const user = socket.user;  // From JWT, verified on connect
  // No database lookup needed
});
```

### HTTP API Calls (Occasional)
```javascript
async function authMiddleware(req, res, next) {
  // 1. Verify JWT signature (cryptographic, no I/O)
  const payload = jwt.verify(token, JWT_SECRET);

  // 2. Check in-memory: is user connected?
  if (!connectedUsers.has(payload.userId)) {
    return res.status(401).json({ error: 'Not logged in' });
  }

  // 3. Attach user to request
  req.user = payload;
  next();
}
```

**Zero database lookups for authentication.**

---

## Scaling Considerations

### Single Server (Current)
- In-memory Maps work perfectly
- All state in one process

### Multiple Servers (Future)
If you need horizontal scaling:

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│  Server 1   │     │  Server 2   │     │  Server 3   │
│  (Node.js)  │     │  (Node.js)  │     │  (Node.js)  │
└──────┬──────┘     └──────┬──────┘     └──────┬──────┘
       │                   │                   │
       └───────────────────┼───────────────────┘
                           │
                    ┌──────▼──────┐
                    │    Redis    │
                    │  (Pub/Sub)  │
                    └─────────────┘
```

- Each server maintains its own in-memory Map
- Redis Pub/Sub broadcasts state changes
- Socket.IO has built-in Redis adapter for this

**But start simple - single server handles thousands of concurrent users.**

---

## Token Strategy

### JWT Structure
```javascript
{
  // Identity (never changes)
  "userId": 123,
  "username": "TimTrainer",

  // Role for this session (chosen at login)
  "role": "trainer",

  // Permissions (from user_permissions table)
  "permissions": ["take_calls", "take_chats", "train", "view_resources"],

  // Metadata
  "iat": 1702300000,  // Issued at
  "exp": 1702328800   // Expires (8 hours)
}
```

### Token Refresh
```javascript
// Client refreshes before expiry
socket.on('token:refresh', async (callback) => {
  const newToken = generateToken(socket.user);
  callback({ token: newToken });
});

// Or via HTTP
router.post('/api/identity/refresh', authMiddleware, (req, res) => {
  const newToken = generateToken(req.user);
  res.json({ token: newToken });
});
```

### Force Logout
```javascript
// Admin forces user offline
function forceLogout(userId, reason = 'forced') {
  const userState = connectedUsers.get(userId);
  if (!userState) return;

  // Disconnect all their sockets
  for (const socketId of userState.sockets) {
    const socket = io.sockets.sockets.get(socketId);
    if (socket) {
      socket.emit('force_logout', { reason });
      socket.disconnect(true);
    }
  }

  // State cleanup happens in disconnect handler
}
```

---

## Comparison: Old vs New

| Aspect | Old PHP System | New Node.js System |
|--------|----------------|-------------------|
| **Session storage** | File-based, locked | In-memory Map |
| **"Is user online?"** | Database query | Map.has() - O(1) |
| **Logout detection** | Polling / timeout | Instant (disconnect event) |
| **Concurrent requests** | Blocked by session lock | Non-blocking |
| **WebSocket auth** | Session bridge hack | Native JWT |
| **Server resources** | PHP-FPM pool exhausted | Single Node process |
| **Scaling** | Painful | Redis adapter ready |

---

## File Structure

```
src/
├── config/
│   ├── database.js       # MySQL connection pool
│   └── socket.js         # Socket.IO initialization
├── core/
│   ├── connectionManager.js   # In-memory state management
│   ├── callManager.js         # Active call tracking
│   └── chatManager.js         # Active chat tracking
├── middleware/
│   └── auth.js           # JWT verification + connection check
├── modules/
│   ├── identity/         # Login, logout, user management
│   ├── telephony/        # Twilio integration, call routing
│   ├── chat/             # 1:1 chat
│   ├── groupchat/        # Group chat / moderation
│   ├── training/         # Training sessions, screen share signaling
│   ├── resources/        # Resource database
│   ├── calendar/         # Volunteer scheduling
│   └── admin/            # Admin functions
└── index.js              # App entry point
```
