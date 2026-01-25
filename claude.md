# CLAUDE.md - VCC Node.js Project

This file provides guidance to Claude Code for the Node.js rewrite of the VCC crisis support system.

## Current Status (December 2024)

### What's Done
- **Identity Module**: Login, JWT auth, roles/permissions - COMPLETE
- **Resources Module**: Backend API for geospatial search - COMPLETE
- **Core Managers**: connectionManager, callManager, chatManager - COMPLETE
- **Database Migration**: Users and Resources fully migrated to new schema

### What's In Progress
- Frontend volunteer dashboard
- Telephony module (Twilio integration)
- Chat module
- GroupChat module

### What's Not Started
- Training module (WebRTC screen sharing)
- Calendar module
- Admin UI

---

## CRITICAL RULES

### 1. Database Schema - USE NEW SCHEMA ONLY

**The application uses ONE database: `vccnode`**

All application code queries these tables:
- `users` - User accounts
- `roles` - Role definitions
- `user_permissions` - User-role assignments
- `sessions` - WebSocket session audit trail
- `hotlines` - Hotline configurations
- `resources` - Resource database (41,602 entries)
- `zip_codes` - ZIP code coordinates (999,188 entries)
- `resource_categories` - 27 resource categories
- `call_log` - Call history
- `chat_log` - Chat session history
- `chat_messages` - Chat message history
- `training_assignments` - Trainer/trainee pairings
- `training_session_control` - Training session state

**DO NOT**:
- Query any other database
- Reference old table names in code or comments
- Create new database connections

### 2. Test Account

| Username | Password | Role | Purpose |
|----------|----------|------|---------|
| testuser | testing123 | volunteer | API testing |

**Testing commands:**
```bash
# Login and get token
curl -s -X POST http://localhost:3000/api/identity/login \
  -H "Content-Type: application/json" \
  -d '{"username":"testuser","password":"testing123","role":"volunteer"}'

# Use token for authenticated requests
TOKEN="<token from login response>"
curl -s http://localhost:3000/api/resources/meta/categories \
  -H "Authorization: Bearer $TOKEN"
```

### 3. Migration-First Development

When new data is needed:
1. Create migration script in `/migrations/`
2. Run migration to populate new tables
3. Write application code against new tables

---

## Architecture

### Runtime Stack
- Node.js 20 LTS
- Express.js (HTTP)
- Socket.IO (WebSocket)
- MySQL 8
- PM2 (process manager)
- Nginx (reverse proxy + SSL)

### WebSocket-as-Session Pattern

Connection IS the session:
- JWT authenticates WHO the user is
- WebSocket connection establishes THAT they're logged in
- In-memory Maps provide O(1) state lookups
- No database polling for online status

```
Login Flow:
1. POST /api/identity/login → JWT token
2. WebSocket connect with JWT → session created
3. In-memory state updated → user is "online"
4. WebSocket disconnect → session ended → user is "offline"
```

### File Structure

```
/var/www/vccnode/
├── src/
│   ├── index.js                    # Entry point, WebSocket handlers
│   ├── config/
│   │   ├── database.js             # MySQL connection pool
│   │   └── socket.js               # Socket.IO setup
│   ├── middleware/
│   │   ├── auth.js                 # JWT validation middleware
│   │   └── errorHandler.js         # Error handling
│   ├── core/
│   │   ├── connectionManager.js    # Online user state (in-memory)
│   │   ├── callManager.js          # Active call state (in-memory)
│   │   └── chatManager.js          # Active chat state (in-memory)
│   ├── modules/
│   │   ├── identity/
│   │   │   ├── index.js
│   │   │   ├── identity.routes.js  # HTTP endpoints
│   │   │   └── identity.service.js # Business logic
│   │   └── resources/
│   │       ├── index.js
│   │       ├── resources.routes.js # HTTP endpoints
│   │       └── resources.service.js # Geospatial search logic
│   └── shared/
│       ├── db.js                   # Query helpers
│       └── email.js                # Email (not implemented)
├── migrations/
│   ├── 001_users.js                # User migration (completed)
│   └── 003_resources.js            # Resource migration (completed)
├── public/                         # Static files
├── package.json
├── ecosystem.config.js             # PM2 config
└── .env                            # Environment variables
```

---

## Database Schema

### users
```sql
CREATE TABLE users (
  id INT PRIMARY KEY,
  username VARCHAR(50) UNIQUE,
  password_hash VARCHAR(255),      -- bcrypt (SHA1 auto-migrated on login)
  first_name VARCHAR(50),
  last_name VARCHAR(50),
  email VARCHAR(100),
  phone VARCHAR(20),
  preferred_hotline_id INT,
  is_active BOOLEAN DEFAULT TRUE
);
```

### roles
```sql
CREATE TABLE roles (
  id INT PRIMARY KEY AUTO_INCREMENT,
  code VARCHAR(20) UNIQUE,         -- 'volunteer', 'trainer', 'admin', etc.
  name VARCHAR(50),
  can_take_calls BOOLEAN,
  can_take_chats BOOLEAN,
  can_monitor_groupchat BOOLEAN,
  can_train BOOLEAN,
  can_be_trained BOOLEAN,
  can_admin_users BOOLEAN,
  can_admin_resources BOOLEAN,
  can_view_resources BOOLEAN,
  sort_order INT
);
```

### user_permissions
```sql
CREATE TABLE user_permissions (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT REFERENCES users(id),
  role_id INT REFERENCES roles(id),
  is_active BOOLEAN DEFAULT TRUE
);
```

### resources
```sql
CREATE TABLE resources (
  id INT PRIMARY KEY AUTO_INCREMENT,
  legacy_idnum INT,                -- Original ID from old system
  name VARCHAR(100),
  name2 VARCHAR(100),
  address1 VARCHAR(100),
  address2 VARCHAR(100),
  city VARCHAR(50),
  state VARCHAR(10),
  zip VARCHAR(20),
  country VARCHAR(50),
  phone VARCHAR(50),
  phone_ext VARCHAR(10),
  toll_free VARCHAR(50),
  fax VARCHAR(50),
  email VARCHAR(100),
  website VARCHAR(255),
  website2 VARCHAR(255),
  website3 VARCHAR(255),
  contact_name VARCHAR(100),
  description TEXT,
  notes TEXT,
  type1-type8 VARCHAR(20),         -- Category codes
  latitude DECIMAL(10,6),
  longitude DECIMAL(10,6),
  x DECIMAL(20,17),                -- Pre-computed for distance calc
  y DECIMAL(20,17),
  z DECIMAL(20,17),
  is_national BOOLEAN,
  is_local BOOLEAN,
  is_closed BOOLEAN,
  is_non_lgbt BOOLEAN,
  hide_address BOOLEAN,
  edit_date DATE
);
```

### zip_codes
```sql
CREATE TABLE zip_codes (
  id INT PRIMARY KEY AUTO_INCREMENT,
  zip VARCHAR(10),
  city VARCHAR(50),
  state VARCHAR(10),
  latitude DECIMAL(10,6),
  longitude DECIMAL(10,6),
  location_text VARCHAR(100),
  location_type VARCHAR(20),       -- 'PRIMARY', 'ACCEPTABLE', etc.
  country VARCHAR(10)
);
```

---

## API Endpoints

### Identity Module

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | /api/identity/login | No | Login, returns JWT |
| POST | /api/identity/verify | No | Verify credentials only |
| GET | /api/identity/trainees | No | List available trainees |
| GET | /api/identity/hotlines | No | List hotlines |
| GET | /api/identity/roles | No | List all roles |
| POST | /api/identity/refresh | Yes | Refresh JWT token |

### Resources Module

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | /api/resources/search | Yes | Search resources |
| GET | /api/resources/:id | Yes | Get single resource |
| GET | /api/resources/meta/categories | Yes | List categories |
| GET | /api/resources/meta/countries | Yes | List countries |
| POST | /api/resources/findzip | Yes | Find ZIP from city/state |

### Search Types
- `zip` - Search by ZIP code with distance radius
- `city` - Search by city and state
- `state` - Search by state only
- `name` - Search by resource name
- `national` - US national resources
- `international` - Resources by country

---

## Geospatial Search

Resources use pre-computed X/Y/Z Cartesian coordinates for fast great-circle distance calculations:

```javascript
// Convert lat/lon to unit sphere coordinates
x = cos(lat) * cos(lon)
y = cos(lat) * sin(lon)
z = sin(lat)

// Distance via dot product (much faster than haversine)
dot_product = x1*x2 + y1*y2 + z1*z2
distance_miles = EARTH_RADIUS * acos(dot_product) * conversion_factor
```

The `resources` and `zip_codes` tables have pre-computed x, y, z columns.

---

## Commands

```bash
# Development
npm install              # Install dependencies
npm run dev              # Start with nodemon

# Production
pm2 start ecosystem.config.js
pm2 logs                 # View logs
pm2 restart all          # Restart

# Database
mysql -u root -p vccnode # Connect to database

# Testing
curl -X POST http://localhost:3000/api/identity/login \
  -H "Content-Type: application/json" \
  -d '{"username":"testuser","password":"testing123","role":"volunteer"}'
```

---

## Environment Variables

```env
# Database (vccnode)
DB_HOST=localhost
DB_DATABASE=vccnode
DB_USERNAME=<username>
DB_PASSWORD=<password>

# JWT
JWT_SECRET=<secret>
JWT_ISSUER=vccnode.org
JWT_EXPIRY=28800          # 8 hours in seconds

# Server
PORT=3000
NODE_ENV=production
ALLOWED_ORIGINS=https://vccnode.org

# Twilio (not yet implemented)
TWILIO_ACCOUNT_SID=
TWILIO_AUTH_TOKEN=
TWILIO_API_KEY=
TWILIO_API_SECRET=
TWILIO_TWIML_APP_SID=
```

---

## Next Steps

1. **Frontend**: Build volunteer dashboard UI
2. **Telephony**: Twilio integration for calls
3. **Chat**: 1:1 crisis chat support
4. **GroupChat**: Multi-volunteer chat rooms
5. **Training**: WebRTC screen sharing
6. **Calendar**: Shift scheduling

---

## Code Verified Clean

All application code has been reviewed. No references to old schema exist:
- No queries to old tables
- No old table names in comments
- Single database connection to `vccnode`

## SSH Keys

- **SSH key passphrase**: `BarbMassapequa99+`
- **Key file**: `~/.ssh/id_ed25519`
- **New key (no passphrase)**: `~/.ssh/id_ed25519_vccnode` (use this one for GitHub)

---

## Production Database Access

**Production server**: `volunteerlogin.org`

### SSH Access
- **Host**: volunteerlogin.org
- **Username**: timtravelstead
- **Password**: `BarbMassapequa99+`

### Production MySQL (on volunteerlogin.org)
- **Database**: hrbnxbfdau
- **Username**: hrbnxbfdau
- **Password**: `9zcMtcPYFs`

### Local MySQL
- **Root password**: `BarbMassapequa99+`
- **Databases**:
  - `vccnode` - New application database
  - `hrbnxbfdau` - Local copy of production (synced from volunteerlogin.org)

---

## Migration Scripts

### Sync Production Data
```bash
# Full sync from production + migrate to vccnode
node migrations/003_resources.js

# Skip sync, just migrate (if local hrbnxbfdau is already current)
node migrations/003_resources.js --skip-sync
```

### Field Mappings
- `GIVE_ADDR='Y'` → `hide_address=1` (hide the address)
- `GIVE_ADDR='N'` → `hide_address=0` (show the address - 99.6% of records)
- `GeoAccuracy='undefined'` → `geo_accuracy=NULL`

---

## Important Notes

**WRITE EVERYTHING DOWN** - I do not retain memory between sessions. All credentials, decisions, and important context must be saved to this file.
