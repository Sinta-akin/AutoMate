const { getAuth, getDb, isFirebaseReady } = require('../config/firebase');

/**
 * Verifies the Firebase ID token from the Authorization header:
 *   Authorization: Bearer <firebase-id-token>
 *
 * In development mode (when Firebase credentials are not configured yet),
 * you can also test endpoints using headers:
 *   x-dev-user-id: owner-001
 *   x-dev-user-role: vehicle_owner
 */
async function authenticate(req, res, next) {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.startsWith('Bearer ')
    ? authHeader.slice(7).trim()
    : null;

  // Development fallback when Firebase Admin is not configured locally
  if (!isFirebaseReady()) {
    const devUserId = req.headers['x-dev-user-id'];
    const devRole = req.headers['x-dev-user-role'] || 'customer';

    if (!devUserId && !token) {
      return res.status(401).json({
        success: false,
        message: 'Authentication required. Provide Bearer token or x-dev-user-id header.',
      });
    }

    req.user = {
      uid: devUserId || 'dev-owner-001',
      role: devRole,
    };
    return next();
  }

  if (!token) {
    return res.status(401).json({
      success: false,
      message: 'Missing or invalid Authorization header.',
    });
  }

  try {
    const decoded = await getAuth().verifyIdToken(token);
    let role = decoded.role || 'customer';

    // Look up user role from Firestore `users` collection if not in custom claims
    if (!decoded.role && getDb()) {
      const userDoc = await getDb().collection('users').doc(decoded.uid).get();
      if (userDoc.exists && userDoc.data().role) {
        role = userDoc.data().role;
      }
    }

    req.user = {
      uid: decoded.uid,
      email: decoded.email || null,
      role,
    };
    return next();
  } catch (error) {
    return res.status(401).json({
      success: false,
      message: 'Invalid or expired authentication token.',
    });
  }
}

/**
 * Role-based access control middleware.
 * Example: requireRole('vehicle_owner')
 * Satisfies US-M2-01 AC4: non-Vehicle Owners cannot create listings.
 */
function requireRole(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: 'Authentication required.',
      });
    }

    if (!allowedRoles.includes(req.user.role)) {
      return res.status(403).json({
        success: false,
        message: `Access denied. Only ${allowedRoles.join(', ')} can perform this action.`,
      });
    }

    return next();
  };
}

module.exports = {
  authenticate,
  requireRole,
};
