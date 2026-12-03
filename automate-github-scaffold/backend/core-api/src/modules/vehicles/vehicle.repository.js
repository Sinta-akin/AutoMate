const { getDb, getBucket, isFirebaseReady } = require('../../config/firebase');

const VEHICLES_COLLECTION = 'vehicles';
const BOOKINGS_COLLECTION = 'bookings';

/**
 * Repository layer for Vehicle Listings and Vehicle Images.
 *
 * Talks directly to Cloud Firestore and Firebase Storage when configured,
 * and falls back to an in-memory array when Firebase credentials are not set.
 */
class VehicleRepository {
  constructor() {
    // In-memory fallback stores for local testing without Firebase credentials
    this._memoryVehicles = [];
    this._memoryBookings = [];
  }

  async findAllAvailable({ category, search } = {}) {
    if (!isFirebaseReady()) {
      return this._memoryVehicles
        .filter((v) => v.isAvailable !== false)
        .filter((v) => !category || v.category === category)
        .filter(
          (v) =>
            !search ||
            v.title.toLowerCase().includes(search.toLowerCase()) ||
            v.pickupLocation.toLowerCase().includes(search.toLowerCase())
        )
        .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
    }

    let query = getDb()
      .collection(VEHICLES_COLLECTION)
      .where('isAvailable', '==', true);

    if (category) {
      query = query.where('category', '==', category);
    }

    const snapshot = await query.orderBy('createdAt', 'desc').get();
    let results = snapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() }));

    if (search) {
      const term = search.toLowerCase();
      results = results.filter(
        (v) =>
          (v.title || '').toLowerCase().includes(term) ||
          (v.pickupLocation || '').toLowerCase().includes(term)
      );
    }

    return results;
  }

  async findByOwner(ownerId) {
    if (!isFirebaseReady()) {
      return this._memoryVehicles
        .filter((v) => v.ownerId === ownerId)
        .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));
    }

    const snapshot = await getDb()
      .collection(VEHICLES_COLLECTION)
      .where('ownerId', '==', ownerId)
      .orderBy('createdAt', 'desc')
      .get();

    return snapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  }

  async findById(id) {
    if (!isFirebaseReady()) {
      return this._memoryVehicles.find((v) => v.id === id) || null;
    }

    const doc = await getDb().collection(VEHICLES_COLLECTION).doc(id).get();
    if (!doc.exists) return null;
    return { id: doc.id, ...doc.data() };
  }

  async create(listingData) {
    if (!isFirebaseReady()) {
      const id = `veh-${Date.now()}-${Math.floor(Math.random() * 1000)}`;
      const record = { id, ...listingData };
      this._memoryVehicles.unshift(record);
      return record;
    }

    const docRef = await getDb().collection(VEHICLES_COLLECTION).add(listingData);
    return { id: docRef.id, ...listingData };
  }

  async update(id, updates) {
    if (!isFirebaseReady()) {
      const idx = this._memoryVehicles.findIndex((v) => v.id === id);
      if (idx === -1) return null;
      this._memoryVehicles[idx] = { ...this._memoryVehicles[idx], ...updates };
      return this._memoryVehicles[idx];
    }

    const docRef = getDb().collection(VEHICLES_COLLECTION).doc(id);
    await docRef.update(updates);
    const updatedDoc = await docRef.get();
    return { id: updatedDoc.id, ...updatedDoc.data() };
  }

  async delete(id) {
    if (!isFirebaseReady()) {
      const before = this._memoryVehicles.length;
      this._memoryVehicles = this._memoryVehicles.filter((v) => v.id !== id);
      return this._memoryVehicles.length < before;
    }

    await getDb().collection(VEHICLES_COLLECTION).doc(id).delete();
    return true;
  }

  /**
   * Checks if the vehicle has any Approved booking whose end date (or start date)
   * is in the future.
   * Satisfies US-M2-03 AC3.
   */
  async hasApprovedFutureBooking(vehicleId) {
    const nowIso = new Date().toISOString();

    if (!isFirebaseReady()) {
      return this._memoryBookings.some(
        (b) =>
          b.vehicleId === vehicleId &&
          String(b.status).toLowerCase() === 'approved' &&
          (b.endDate || b.startDate) >= nowIso
      );
    }

    const snapshot = await getDb()
      .collection(BOOKINGS_COLLECTION)
      .where('vehicleId', '==', vehicleId)
      .where('status', '==', 'approved')
      .where('endDate', '>=', nowIso)
      .limit(1)
      .get();

    return !snapshot.empty;
  }

  /**
   * Uploads a single vehicle image buffer to Firebase Storage
   * and returns its public/download URL.
   * Satisfies US-M2-02 AC2 & AC3 (per-image upload + retryable).
   */
  async uploadImage({ fileBuffer, originalName, mimeType, ownerId, vehicleId = 'draft' }) {
    const safeName = `${Date.now()}-${originalName.replace(/[^a-zA-Z0-9._-]/g, '_')}`;
    const storagePath = `vehicles/${ownerId}/${vehicleId}/${safeName}`;

    if (!isFirebaseReady() || !getBucket()) {
      // Return a simulated local URL when running without Firebase Storage
      return {
        storagePath,
        url: `https://mock-storage.local/${storagePath}`,
      };
    }

    const fileRef = getBucket().file(storagePath);
    await fileRef.save(fileBuffer, {
      metadata: {
        contentType: mimeType,
        cacheControl: 'public, max-age=31536000',
      },
    });

    // Make readable or generate a signed URL
    await fileRef.makePublic();
    const publicUrl = `https://storage.googleapis.com/${getBucket().name}/${storagePath}`;

    return {
      storagePath,
      url: publicUrl,
    };
  }
}

module.exports = VehicleRepository;
