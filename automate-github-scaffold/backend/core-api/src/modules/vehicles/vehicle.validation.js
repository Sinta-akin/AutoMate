const ALLOWED_CATEGORIES = [
  'Sedan',
  'SUV',
  'Hatchback',
  'Pickup',
  'Van',
  'Electric',
  'Other',
];

const MIN_IMAGES = 1;
const MAX_IMAGES = 6;

/**
 * Validates create/update payload for a vehicle rental listing.
 * Satisfies US-M2-01 AC1 & AC2 and US-M2-02 AC1.
 *
 * Returns an object of field errors (empty object = valid).
 */
function validateListingPayload(body, { isUpdate = false } = {}) {
  const errors = {};

  if (!isUpdate || body.title !== undefined) {
    if (typeof body.title !== 'string' || body.title.trim().length === 0) {
      errors.title = 'Title is required.';
    }
  }

  if (!isUpdate || body.category !== undefined) {
    if (typeof body.category !== 'string' || body.category.trim().length === 0) {
      errors.category = 'Category is required.';
    } else if (!ALLOWED_CATEGORIES.includes(body.category.trim())) {
      errors.category = `Category must be one of: ${ALLOWED_CATEGORIES.join(', ')}.`;
    }
  }

  if (!isUpdate || body.pricePerDay !== undefined) {
    const price = Number(body.pricePerDay);
    if (body.pricePerDay === undefined || body.pricePerDay === '' || Number.isNaN(price) || price <= 0) {
      errors.pricePerDay = 'Price per day must be a positive number.';
    }
  }

  if (!isUpdate || body.seats !== undefined) {
    const seats = Number(body.seats);
    if (
      body.seats === undefined ||
      body.seats === '' ||
      !Number.isInteger(seats) ||
      seats < 1 ||
      seats > 20
    ) {
      errors.seats = 'Seats must be a whole number between 1 and 20.';
    }
  }

  if (!isUpdate || body.description !== undefined) {
    if (
      typeof body.description !== 'string' ||
      body.description.trim().length === 0
    ) {
      errors.description = 'Description is required.';
    }
  }

  if (!isUpdate || body.pickupLocation !== undefined) {
    if (
      typeof body.pickupLocation !== 'string' ||
      body.pickupLocation.trim().length === 0
    ) {
      errors.pickupLocation = 'Pickup location is required.';
    }
  }

  if (!isUpdate || body.imageUrls !== undefined) {
    if (!Array.isArray(body.imageUrls)) {
      errors.imageUrls = 'imageUrls must be an array of image URLs.';
    } else if (body.imageUrls.length < MIN_IMAGES) {
      errors.imageUrls = `At least ${MIN_IMAGES} vehicle image is required.`;
    } else if (body.imageUrls.length > MAX_IMAGES) {
      errors.imageUrls = `Maximum ${MAX_IMAGES} vehicle images are allowed.`;
    }
  }

  return errors;
}

module.exports = {
  ALLOWED_CATEGORIES,
  MIN_IMAGES,
  MAX_IMAGES,
  validateListingPayload,
};
