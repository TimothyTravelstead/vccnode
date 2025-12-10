# CLAUDE.md - VCC Node.js Project

This file provides guidance to Claude Code for the Node.js rewrite of the VCC crisis support system.

## Project Overview

Web-based volunteer crisis support system for LGBTQ+ helplines. Handles phone calls, chat support, volunteer management, and training.

**Server**: vccnode.org (DigitalOcean droplet)
**App Directory**: /var/www/vccnode

## Commands

```bash
npm install          # Install dependencies
npm run dev          # Development server
npm run build        # Build for production
pm2 start ecosystem.config.js  # Production start
pm2 logs             # View logs
pm2 restart all      # Restart app
```

## Architecture

See `ARCHITECTURE_PLAN.md` for full details. Key points:

- **Runtime**: Node.js 20 LTS with Express.js
- **Real-time**: Socket.IO for WebSocket connections
- **Database**: MySQL 8 (existing schema from PHP system)
- **Process Manager**: PM2
- **Reverse Proxy**: Nginx with SSL (Let's Encrypt)

### Modules

| Module | Purpose |
|--------|---------|
| identity | Login, JWT auth, roles/permissions |
| telephony | Twilio webhooks, call control, conferences |
| chat | 1:1 crisis chat support |
| groupchat | Multi-user volunteer coordination |
| training | WebRTC screen sharing, trainer/trainee sessions |
| resources | X/Y/Z geospatial search, CRUD |
| calendar | Shift scheduling |

## Database Schema

See `schema_export.sql` for full schema. Critical tables:

### volunteers (users)
- `UserId` (INT, PK) - Auto-increment ID
- `UserName` (VARCHAR, unique) - Login username
- `LoggedOn` - Session status (see below)
- `trainer` / `trainee` - Permission flags (1 or NULL)
- `groupChatMonitor` - GroupChat moderator permission

**IMPORTANT**: Other tables reference `UserName` as `userID`, NOT the numeric `UserId`.

### LoggedOn Values (User Roles)
| Value | Role |
|-------|------|
| 0 | Logged out |
| 1 | Regular volunteer |
| 2 | Full Admin (stealth in GroupChat) |
| 4 | Trainer |
| 5 | Resource Only |
| 6 | Trainee |
| 7 | Admin Mini (limited admin) |
| 8 | Group Chat Monitor (visible) |
| 9 | Resource Admin |

### Other Key Tables
- `CallerHistory` - Call logs (indexed on Date for performance)
- `Resources` - Resource database with X/Y/Z coordinates
- `ZipCodesPostal` - ZIP code lookup for geospatial search
- `groupChatRooms` - GroupChat room management
- `training_session_control` - Training session state

## External Services

### Twilio (Telephony)
- Voice SDK v2.x for browser-based calls
- Webhooks for incoming calls, conference events
- Access Tokens (not Capability Tokens)

### Geospatial (Resources)
Uses X/Y/Z Cartesian coordinates for fast distance queries:
```javascript
// Convert lat/lon to unit vector
x = cos(lat) * cos(lon)
y = cos(lat) * sin(lon)
z = sin(lat)

// Distance via dot product
cos(angle) = x1*x2 + y1*y2 + z1*z2
distance = EARTH_RADIUS * acos(dot_product)
```

## Authentication

### JWT-Based Auth
- 8-hour token expiry
- HttpOnly, Secure, SameSite cookies
- Database verification on every request (check LoggedOn != 0)

### Caller Sessions (Chat/GroupChat)
Anonymous callers don't have JWT - use session-based tracking for:
- 1:1 chat callers
- GroupChat participants

## Key Business Logic

### Training System
- Trainer can have multiple trainees simultaneously
- `TraineeID` field stores comma-separated trainee usernames
- WebRTC for screen sharing
- Training calls use separate conference management

### GroupChat Moderation
- Requires BOTH `groupChatMonitor = 1` AND appropriate `LoggedOn` value
- `LoggedOn = 2` = stealth admin (invisible)
- `LoggedOn = 8` = visible moderator

### Resource Search
- ZIP code lookup → lat/lon → X/Y/Z coordinates
- Radius search using dot product threshold
- Results ordered by distance

## Environment Variables

```env
# Database
DB_HOST=localhost
DB_DATABASE=vccnode
DB_USERNAME=
DB_PASSWORD=

# JWT
JWT_SECRET=
JWT_ISSUER=vccnode.org
JWT_EXPIRY=28800

# Twilio
TWILIO_ACCOUNT_SID=
TWILIO_AUTH_TOKEN=
TWILIO_API_KEY=
TWILIO_API_SECRET=
TWILIO_TWIML_APP_SID=

# Server
PORT=3000
NODE_ENV=production
```

## Migration Notes

This is a rewrite of a PHP system. Key differences:

| PHP System | Node.js System |
|------------|----------------|
| PHP-FPM processes | Single event loop |
| Session files | JWT + Redis (optional) |
| EventSource polling | Socket.IO |
| File-based signaling | Socket.IO rooms |
| Apache/Nginx proxy | Nginx → Node.js |

## File Structure

```
/var/www/vccnode/
├── src/
│   ├── index.js              # Entry point
│   ├── config/
│   │   ├── database.js       # MySQL pool
│   │   └── socket.js         # Socket.IO setup
│   ├── middleware/
│   │   ├── auth.js           # JWT validation
│   │   └── permissions.js    # Role checks
│   ├── modules/
│   │   ├── identity/
│   │   ├── telephony/
│   │   ├── chat/
│   │   ├── groupchat/
│   │   ├── training/
│   │   ├── resources/
│   │   └── calendar/
│   └── shared/
│       ├── db.js             # Query helpers
│       └── email.js          # Nodemailer
├── package.json
├── ecosystem.config.js       # PM2 config
├── ARCHITECTURE_PLAN.md
├── schema_export.sql
└── .env
```
