const { AppError } = require('../../common/errorHandler');
const {
  validateListingPayload,
  MAX_IMAGES,
} = require('./vehicle.validation');

/**
 * Service layer for Vehicle Rental Listings.
 * Contains all business rules for US-M2-01, US-M2-02, and US-M2-03.
 */
class VehicleService {
  constructor(vehicleRepository) {
    this.vehicleRepository = vehicleRepository;
  }

  /**
   * Public/renter search & filter for available vehicle listings.
   * Satisfies US-M2-01 AC3, US-M2-03 AC4, US-M2-05, and US-M2-06.
   */
  async searchAvailableListings(filters = {}) {
    // Normalize categories (accepts string, comma-separated string, or array)
    let categories = [];
    if (Array.isArray(filters.categories)) {
      categories = filters.categories
        .flatMap((c) => String(c).split(','))
        .map((c) => c.trim())
        .filter(Boolean);
    } else if (typeof filters.categories === 'string' && filters.categories.trim()) {
      categories = filters.categories
        .split(',')
        .map((c) => c.trim())
        .filter(Boolean);
    } else if (typeof filters.category === 'string' && filters.category.trim()) {
      categories = [filters.category.trim()];
    }

    const minPrice =
      filters.minPrice !== undefined && filters.minPrice !== ''
        ? Number(filters.minPrice)
        : undefined;
    const maxPrice =
      filters.maxPrice !== undefined && filters.maxPrice !== ''
        ? Number(filters.maxPrice)
        : undefined;
    const minSeats =
      filters.minSeats !== undefined && filters.minSeats !== ''
        ? Number(filters.minSeats)
        : undefined;

    if (minPrice !== undefined && Number.isNaN(minPrice)) {
      throw new AppError('minPrice must be a valid number.', 400);
    }
    if (maxPrice !== undefined && Number.isNaN(maxPrice)) {
      throw new AppError('maxPrice must be a valid number.', 400);
    }
    if (minPrice !== undefined && maxPrice !== undefined && minPrice > maxPrice) {
      throw new AppError('minPrice cannot be greater than maxPrice.', 400);
    }
    if (minSeats !== undefined && (!Number.isInteger(minSeats) || minSeats < 1)) {
      throw new AppError('minSeats must be a positive whole number.', 400);
    }

    return this.vehicleRepository.findAllAvailable({
      search: typeof filters.search === 'string' ? filters.search.trim() : '',
      categories,
      minPrice,
      maxPrice,
      minSeats,
    });
  }

  /**
   * Fetch all listings owned by the logged-in Vehicle Owner.
   */
  async getOwnerListings(ownerId) {
    return this.vehicleRepository.findByOwner(ownerId);
  }

  /**
   * Fetch a single listing by ID.
   */
  async getListingById(id) {
    const listing = await this.vehicleRepository.findById(id);
    if (!listing) {
      throw new AppError('Vehicle listing not found.', 404);
    }
    return listing;
  }

  /**
   * Create a new vehicle rental listing.
   * Satisfies US-M2-01 (all AC) and US-M2-02 AC4 (first image = cover photo).
   */
  async createListing(payload, user) {
    if (user.role !== 'vehicle_owner') {
      throw new AppError(
        'Only Vehicle Owners can create vehicle rental listings.',
        403
      );
    }

    const errors = validateListingPayload(payload, { isUpdate: false });
    if (Object.keys(errors).length > 0) {
      throw new AppError('Validation failed. Please check the required fields.', 400, errors);
    }

    const now = new Date().toISOString();
    const imageUrls = payload.imageUrls.map((url) => String(url).trim());

    const listingData = {
      ownerId: user.uid,
      title: payload.title.trim(),
      category: payload.category.trim(),
      pricePerDay: Number(payload.pricePerDay),
      seats: Number(payload.seats),
      description: payload.description.trim(),
      pickupLocation: payload.pickupLocation.trim(),
      imageUrls,
      // US-M2-02 AC4: first image automatically becomes the cover photo
      coverImageUrl: imageUrls[0],
      isAvailable: true,
      createdAt: now,
      updatedAt: now,
    };

    return this.vehicleRepository.create(listingData);
  }

  /**
   * Upload a single image for a vehicle listing (supports per-image progress & retry).
   * Satisfies US-M2-02 AC1, AC2, AC3.
   */
  async uploadVehicleImage(file, user, vehicleId = 'draft') {
    if (user.role !== 'vehicle_owner') {
      throw new AppError('Only Vehicle Owners can upload vehicle images.', 403);
    }

    if (!file) {
      throw new AppError('Image file is required.', 400);
    }

    if (vehicleId && vehicleId !== 'draft') {
      const existing = await this.getListingById(vehicleId);
      if (existing.ownerId !== user.uid) {
        throw new AppError('You do not have permission to upload images to this listing.', 403);
      }
      if ((existing.imageUrls || []).length >= MAX_IMAGES) {
        throw new AppError(`Maximum ${MAX_IMAGES} images allowed per listing.`, 400);
      }
    }

    return this.vehicleRepository.uploadImage({
      fileBuffer: file.buffer,
      originalName: file.originalname,
      mimeType: file.mimetype,
      ownerId: user.uid,
      vehicleId,
    });
  }

  /**
   * Edit an existing vehicle rental listing.
   * Satisfies US-M2-03 AC1.
   */
  async updateListing(id, payload, user) {
    const existing = await this.getListingById(id);

    if (existing.ownerId !== user.uid) {
      throw new AppError('You can only edit your own vehicle listings.', 403);
    }

    const errors = validateListingPayload(payload, { isUpdate: true });
    if (Object.keys(errors).length > 0) {
      throw new AppError('Validation failed.', 400, errors);
    }

    const updates = {
      updatedAt: new Date().toISOString(),
    };

    if (payload.title !== undefined) updates.title = payload.title.trim();
    if (payload.category !== undefined) updates.category = payload.category.trim();
    if (payload.pricePerDay !== undefined) updates.pricePerDay = Number(payload.pricePerDay);
    if (payload.seats !== undefined) updates.seats = Number(payload.seats);
    if (payload.description !== undefined) updates.description = payload.description.trim();
    if (payload.pickupLocation !== undefined) {
      updates.pickupLocation = payload.pickupLocation.trim();
    }
    if (payload.isAvailable !== undefined) {
      updates.isAvailable = Boolean(payload.isAvailable);
    }
    if (payload.imageUrls !== undefined) {
      const imageUrls = payload.imageUrls.map((url) => String(url).trim());
      updates.imageUrls = imageUrls;
      updates.coverImageUrl = imageUrls[0];
    }

    return this.vehicleRepository.update(id, updates);
  }

  /**
   * Delete a vehicle listing.
   * Blocks deletion if the vehicle has an Approved future booking (US-M2-03 AC3).
   */
  async deleteListing(id, user) {
    const existing = await this.getListingById(id);

    if (existing.ownerId !== user.uid) {
      throw new AppError('You can only delete your own vehicle listings.', 403);
    }

    const hasBooking = await this.vehicleRepository.hasApprovedFutureBooking(id);
    if (hasBooking) {
      throw new AppError(
        'Cannot delete this listing because it has an Approved future booking.',
        409
      );
    }

    await this.vehicleRepository.delete(id);
    return { deletedId: id };
  }
}

module.exports = VehicleService;
