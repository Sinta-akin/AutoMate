/**
 * Controller layer for Vehicle Rental Listings.
 * Translates HTTP requests into VehicleService calls and returns JSON responses.
 */
class VehicleController {
  constructor(vehicleService) {
    this.vehicleService = vehicleService;
  }

  // GET /api/vehicles
  // Supports US-M2-05 (search/keyword) and US-M2-06 (price, categories, seats)
  searchListings = async (req, res, next) => {
    try {
      const {
        search,
        keyword,
        category,
        categories,
        minPrice,
        maxPrice,
        minSeats,
        seats,
      } = req.query;

      const listings = await this.vehicleService.searchAvailableListings({
        search: search ?? keyword,
        categories: categories ?? category,
        minPrice,
        maxPrice,
        minSeats: minSeats ?? seats,
      });

      res.status(200).json({
        success: true,
        count: listings.length,
        data: listings,
      });
    } catch (error) {
      next(error);
    }
  };

  // GET /api/vehicles/mine
  getMyListings = async (req, res, next) => {
    try {
      const listings = await this.vehicleService.getOwnerListings(req.user.uid);
      res.status(200).json({ success: true, data: listings });
    } catch (error) {
      next(error);
    }
  };

  // GET /api/vehicles/:id
  getListingById = async (req, res, next) => {
    try {
      const listing = await this.vehicleService.getListingById(req.params.id);
      res.status(200).json({ success: true, data: listing });
    } catch (error) {
      next(error);
    }
  };

  // POST /api/vehicles
  createListing = async (req, res, next) => {
    try {
      const created = await this.vehicleService.createListing(req.body, req.user);
      res.status(201).json({
        success: true,
        message: 'Vehicle listing created successfully.',
        data: created,
      });
    } catch (error) {
      next(error);
    }
  };

  // POST /api/vehicles/upload-image (or POST /api/vehicles/:id/images)
  uploadImage = async (req, res, next) => {
    try {
      const vehicleId = req.params.id || req.body.vehicleId || 'draft';
      const uploaded = await this.vehicleService.uploadVehicleImage(
        req.file,
        req.user,
        vehicleId
      );
      res.status(201).json({
        success: true,
        message: 'Image uploaded successfully.',
        data: uploaded,
      });
    } catch (error) {
      next(error);
    }
  };

  // PUT /api/vehicles/:id
  updateListing = async (req, res, next) => {
    try {
      const updated = await this.vehicleService.updateListing(
        req.params.id,
        req.body,
        req.user
      );
      res.status(200).json({
        success: true,
        message: 'Vehicle listing updated successfully.',
        data: updated,
      });
    } catch (error) {
      next(error);
    }
  };

  // DELETE /api/vehicles/:id
  deleteListing = async (req, res, next) => {
    try {
      const result = await this.vehicleService.deleteListing(
        req.params.id,
        req.user
      );
      res.status(200).json({
        success: true,
        message: 'Vehicle listing deleted successfully.',
        data: result,
      });
    } catch (error) {
      next(error);
    }
  };
}

module.exports = VehicleController;
