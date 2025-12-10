const jwt = require('jsonwebtoken');
const { query } = require('../config/database');

const JWT_SECRET = process.env.JWT_SECRET;
const JWT_EXPIRY = process.env.JWT_EXPIRY || '28800'; // 8 hours in seconds

// Generate token on login
function generateToken(user) {
  return jwt.sign(
    {
      userId: user.UserId,
      username: user.UserName,
      loggedOn: user.LoggedOn
    },
    JWT_SECRET,
    { expiresIn: parseInt(JWT_EXPIRY) }
  );
}

// Verify token helper
function verifyToken(token) {
  return jwt.verify(token, JWT_SECRET);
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
    const payload = verifyToken(token);

    // Fetch fresh user data from DB
    const [user] = await query(
      `SELECT UserId, UserName, FirstName, LastName, LoggedOn,
              Trainer, Monitor, ResourceOnly, AdminUser, Volunteer,
              Trainee, groupChatMonitor, resourceAdmin
       FROM volunteers
       WHERE UserId = ? AND LoggedOn != 0`,
      [payload.userId]
    );

    if (!user) {
      return res.status(401).json({ error: 'User not found or logged out' });
    }

    req.user = user;
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ error: 'Token expired' });
    }
    return res.status(401).json({ error: 'Invalid token' });
  }
}

// Role check middleware factory
function requireRole(...allowedLoggedOnValues) {
  return (req, res, next) => {
    if (!allowedLoggedOnValues.includes(req.user.LoggedOn)) {
      return res.status(403).json({ error: 'Access denied' });
    }
    next();
  };
}

// Permission check middleware
function requirePermission(permission) {
  return (req, res, next) => {
    const user = req.user;

    // Admin has all permissions
    if (user.LoggedOn === 2 || user.AdminUser === 1) {
      return next();
    }

    const permissionMap = {
      'trainer': user.Trainer === 1,
      'monitor': user.Monitor === 1,
      'resourceOnly': user.ResourceOnly === 1,
      'volunteer': user.Volunteer === 1,
      'trainee': user.Trainee === 1,
      'groupChatMonitor': user.groupChatMonitor === 1,
      'resourceAdmin': user.resourceAdmin === 1
    };

    if (!permissionMap[permission]) {
      return res.status(403).json({ error: 'Permission denied' });
    }

    next();
  };
}

module.exports = {
  generateToken,
  verifyToken,
  authMiddleware,
  requireRole,
  requirePermission
};
