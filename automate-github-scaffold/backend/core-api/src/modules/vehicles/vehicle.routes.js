const express = require('express');
const multer = require('multer');
const { authenticate, requireRole } = require('../../middleware/authMiddleware');
const { AppError } = require('../../common/errorHandler');
const VehicleRepository = require('./vehicle.repository');
const VehicleService = require('./vehicle.service');
const VehicleController = require('./vehicle.controller');

const router = express.Router();

// Store uploaded image in memory buffer before sending to Firebase Storage.
// Limit file size to 5 MB and only accept image MIME types (US-M2-02).
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 5 * 1024 * 1024, // 5 MB max per image
    files: 1, // per-image upload so progress & retries work individually
  },
  fileFilter: (req, file, cb) => {
    if (file.mimetype && file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new AppError('Only image files (JPG, PNG, WebP) are allowed.', 400));
    }
  },
});

const vehicleRepository = new VehicleRepository();

// Load 32+ demo vehicles into memory when Firebase is not configured locally
const { isFirebaseReady } = require('../../config/firebase');
if (!isFirebaseReady()) {
  try {
    const seedData = require('../../../../database/seeds/vehicles.seed.json');
    if (Array.isArray(seedData.vehicles)) {
      vehicleRepository._memoryVehicles.push(...seedData.vehicles);
    }
    if (Array.isArray(seedData.bookings)) {
      vehicleRepository._memoryBookings.push(...seedData.bookings);
    }
  } catch (_) {
    // Ignore if seed file is unavailable
  }
}

const vehicleService = new VehicleService(vehicleRepository);
const vehicleController = new VehicleController(vehicleService);

// Public / Renter search & details routes
router.get('/', vehicleController.searchListings);
router.get('/mine', authenticate, requireRole('vehicle_owner'), vehicleController.getMyListings);
router.get('/:id', vehicleController.getListingById);

// Vehicle Owner protected routes (US-M2-01, US-M2-02, US-M2-03)
router.post(
  '/',
  authenticate,
  requireRole('vehicle_owner'),
  vehicleController.createListing
);

router.post(
  '/upload-image',
  authenticate,
  requireRole('vehicle_owner'),
  upload.single('image'),
  vehicleController.uploadImage
);

router.post(
  '/:id/images',
  authenticate,
  requireRole('vehicle_owner'),
  upload.single('image'),
  vehicleController.uploadImage
);

router.put(
  '/:id',
  authenticate,
  requireRole('vehicle_owner'),
  vehicleController.updateListing
);

router.delete(
  '/:id',
  authenticate,
  requireRole('vehicle_owner'),
  vehicleController.deleteListing
);

module.exports = router;
