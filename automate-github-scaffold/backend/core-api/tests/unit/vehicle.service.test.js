const { describe, it, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const VehicleRepository = require('../../src/modules/vehicles/vehicle.repository');
const VehicleService = require('../../src/modules/vehicles/vehicle.service');

describe('VehicleService (US-M2-01, US-M2-02, US-M2-03)', () => {
  let repo;
  let service;

  const ownerUser = { uid: 'owner-rina', role: 'vehicle_owner' };
  const otherOwner = { uid: 'owner-other', role: 'vehicle_owner' };
  const customerUser = { uid: 'renter-arjun', role: 'customer' };

  const validPayload = {
    title: 'Toyota Corolla 2020',
    category: 'Sedan',
    pricePerDay: 2500,
    seats: 5,
    description: 'Clean and well-maintained sedan.',
    pickupLocation: 'Kathmandu, Thamel',
    imageUrls: [
      'https://example.com/photo1.jpg',
      'https://example.com/photo2.jpg',
    ],
  };

  beforeEach(() => {
    repo = new VehicleRepository();
    service = new VehicleService(repo);
  });

  it('US-M2-01: creates a listing for a vehicle_owner and sets first image as cover', async () => {
    const created = await service.createListing(validPayload, ownerUser);

    assert.ok(created.id);
    assert.equal(created.ownerId, 'owner-rina');
    assert.equal(created.coverImageUrl, 'https://example.com/photo1.jpg');
    assert.equal(created.isAvailable, true);

    const searchResults = await service.searchAvailableListings();
    assert.equal(searchResults.length, 1);
    assert.equal(searchResults[0].title, 'Toyota Corolla 2020');
  });

  it('US-M2-01: blocks non-vehicle_owner from creating a listing (403)', async () => {
    await assert.rejects(
      () => service.createListing(validPayload, customerUser),
      (err) => err.statusCode === 403
    );
  });

  it('US-M2-01: blocks creation when required fields are missing (400)', async () => {
    await assert.rejects(
      () => service.createListing({ title: '' }, ownerUser),
      (err) => err.statusCode === 400 && Boolean(err.errors.title && err.errors.category)
    );
  });

  it('US-M2-02: blocks creation when more than 6 images are provided', async () => {
    const tooManyImages = {
      ...validPayload,
      imageUrls: ['1.jpg', '2.jpg', '3.jpg', '4.jpg', '5.jpg', '6.jpg', '7.jpg'],
    };

    await assert.rejects(
      () => service.createListing(tooManyImages, ownerUser),
      (err) => err.statusCode === 400 && Boolean(err.errors.imageUrls)
    );
  });

  it('US-M2-03: allows owner to edit listing and updates immediately', async () => {
    const created = await service.createListing(validPayload, ownerUser);
    const updated = await service.updateListing(
      created.id,
      { pricePerDay: 3000, title: 'Toyota Corolla 2020 (Updated)' },
      ownerUser
    );

    assert.equal(updated.pricePerDay, 3000);
    assert.equal(updated.title, 'Toyota Corolla 2020 (Updated)');
  });

  it('US-M2-03: prevents another user from editing or deleting someone else listing', async () => {
    const created = await service.createListing(validPayload, ownerUser);

    await assert.rejects(
      () => service.updateListing(created.id, { pricePerDay: 1000 }, otherOwner),
      (err) => err.statusCode === 403
    );

    await assert.rejects(
      () => service.deleteListing(created.id, otherOwner),
      (err) => err.statusCode === 403
    );
  });

  it('US-M2-03: blocks delete if listing has an Approved future booking (409)', async () => {
    const created = await service.createListing(validPayload, ownerUser);

    // Simulate an approved future booking in memory
    repo._memoryBookings.push({
      id: 'booking-1',
      vehicleId: created.id,
      status: 'approved',
      endDate: new Date(Date.now() + 86400000).toISOString(),
    });

    await assert.rejects(
      () => service.deleteListing(created.id, ownerUser),
      (err) => err.statusCode === 409
    );
  });

  it('US-M2-03: deletes listing with no future approved bookings and removes from search', async () => {
    const created = await service.createListing(validPayload, ownerUser);
    await service.deleteListing(created.id, ownerUser);

    const searchResults = await service.searchAvailableListings();
    assert.equal(searchResults.length, 0);
  });
});
