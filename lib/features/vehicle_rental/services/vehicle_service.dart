import 'package:automate/features/vehicle_rental/models/vehicle_listing.dart';

/// Frontend-only service layer for Vehicle Rental listings.
///
/// This class acts as a "bridge" between the UI screens and the backend.
/// Right now it uses an in-memory list (mock data) so the app works
/// without a real backend. When the Node.js API is ready, only this
/// file needs to change — the screens stay the same.
///
/// Teacher concept: Separation of Concerns — UI does not talk to data
/// directly; it goes through a service / repository.
class VehicleService {
  // ── Singleton pattern ──────────────────────────────────────────────
  // Only ONE instance of VehicleService exists in the whole app.
  // This keeps the mock data consistent across all screens.
  static final VehicleService _instance = VehicleService._internal();
  factory VehicleService() => _instance;
  VehicleService._internal();

  /// Supported vehicle categories used in create/edit and search filters.
  static const List<String> categories = [
    'Sedan',
    'SUV',
    'Hatchback',
    'Pickup',
    'Van',
    'Electric',
  ];

  // ── Owner's in-memory listings (US-M2-01, US-M2-03) ────────────────
  final List<VehicleListing> _listings = [
    VehicleListing(
      id: 'mock-001',
      title: 'Toyota Corolla 2020',
      category: 'Sedan',
      pricePerDay: 2500,
      seats: 5,
      description: 'A reliable sedan in excellent condition. Perfect for city drives and long trips.',
      pickupLocation: 'Kathmandu, Thamel',
      imagePaths: [],
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    VehicleListing(
      id: 'mock-002',
      title: 'Honda CR-V 2022',
      category: 'SUV',
      pricePerDay: 4000,
      seats: 7,
      description: 'Spacious SUV with great fuel efficiency. Ideal for family trips.',
      pickupLocation: 'Lalitpur, Pulchowk',
      imagePaths: [],
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  // ── 32 Demo listings for Search & Filter (US-M2-05, US-M2-06) ──────
  // Satisfies Acceptance Criteria: "With a demo dataset of 30+ vehicle
  // listings, results should appear within 2 seconds."
  final List<VehicleListing> _demoSearchListings = [
    VehicleListing(
      id: 'demo-001',
      title: 'Hyundai Creta SX 2023',
      category: 'SUV',
      pricePerDay: 4500,
      seats: 5,
      description: 'Comfortable compact SUV with panoramic sunroof and cruise control.',
      pickupLocation: 'Kathmandu, Lazimpat',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-002',
      title: 'Suzuki Swift VXi 2021',
      category: 'Hatchback',
      pricePerDay: 1800,
      seats: 5,
      description: 'Fuel-efficient city hatchback, easy to park in tight spaces.',
      pickupLocation: 'Kathmandu, New Baneshwor',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-003',
      title: 'BYD Atto 3 EV 2024',
      category: 'Electric',
      pricePerDay: 5000,
      seats: 5,
      description: 'Zero-emission electric SUV with 420 km range and fast charging.',
      pickupLocation: 'Lalitpur, Jhamsikhel',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-004',
      title: 'Mahindra Scorpio N 2023',
      category: 'SUV',
      pricePerDay: 5500,
      seats: 7,
      description: 'Powerful 4WD SUV built for highways and hilly terrain.',
      pickupLocation: 'Pokhara, Lakeside',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-005',
      title: 'Toyota Hilux Revo 2022',
      category: 'Pickup',
      pricePerDay: 6500,
      seats: 5,
      description: 'Heavy-duty 4x4 pickup truck suitable for rough roads and cargo.',
      pickupLocation: 'Chitwan, Bharatpur',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-006',
      title: 'Kia Seltos HTX 2022',
      category: 'SUV',
      pricePerDay: 4200,
      seats: 5,
      description: 'Modern SUV with Apple CarPlay, rear camera, and smooth automatic.',
      pickupLocation: 'Kathmandu, Maharajgunj',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-007',
      title: 'Honda City ZX 2021',
      category: 'Sedan',
      pricePerDay: 3000,
      seats: 5,
      description: 'Executive sedan with spacious rear legroom and AC.',
      pickupLocation: 'Bhaktapur, Suryabinayak',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-008',
      title: 'Tata Nexon EV Max 2023',
      category: 'Electric',
      pricePerDay: 3500,
      seats: 5,
      description: 'Affordable electric crossover ideal for Kathmandu valley trips.',
      pickupLocation: 'Lalitpur, Patan Dhoka',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-009',
      title: 'Hyundai i20 Sportz 2020',
      category: 'Hatchback',
      pricePerDay: 2000,
      seats: 5,
      description: 'Clean hatchback with great suspension and Bluetooth audio.',
      pickupLocation: 'Kathmandu, Kalanki',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-010',
      title: 'Toyota HiAce Commuter 2021',
      category: 'Van',
      pricePerDay: 7500,
      seats: 12,
      description: '12-seater group van ideal for family tours and corporate retreats.',
      pickupLocation: 'Kathmandu, Thamel',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-011',
      title: 'Suzuki Dzire ZXi 2022',
      category: 'Sedan',
      pricePerDay: 2200,
      seats: 5,
      description: 'Compact sedan with generous boot space and low fuel cost.',
      pickupLocation: 'Pokhara, Prithvi Chowk',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-012',
      title: 'Ford Ranger Wildtrak 2021',
      category: 'Pickup',
      pricePerDay: 7000,
      seats: 5,
      description: 'Rugged double-cab pickup ready for Mustang or off-road routes.',
      pickupLocation: 'Pokhara, Lakeside',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-013',
      title: 'MG ZS EV 2023',
      category: 'Electric',
      pricePerDay: 4300,
      seats: 5,
      description: 'Smooth electric SUV with panoramic roof and regenerative braking.',
      pickupLocation: 'Kathmandu, Baluwatar',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-014',
      title: 'Suzuki Ertiga VXi 2022',
      category: 'Van',
      pricePerDay: 3800,
      seats: 7,
      description: '7-seater MPV comfortable for long highway family journeys.',
      pickupLocation: 'Butwal, Traffic Chowk',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-015',
      title: 'Volkswagen Polo GT 2019',
      category: 'Hatchback',
      pricePerDay: 2300,
      seats: 4,
      description: 'Sporty German hatchback with turbo engine and solid build.',
      pickupLocation: 'Lalitpur, Kupondole',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-016',
      title: 'Toyota Fortuner 2022',
      category: 'SUV',
      pricePerDay: 8000,
      seats: 7,
      description: 'Premium 7-seater 4x4 SUV for luxury and adventure travel.',
      pickupLocation: 'Kathmandu, Durbar Marg',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-017',
      title: 'Hyundai Verna SX 2022',
      category: 'Sedan',
      pricePerDay: 3200,
      seats: 5,
      description: 'Sleek sedan with ventilated seats and digital instrument cluster.',
      pickupLocation: 'Biratnagar, Main Road',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-018',
      title: 'Tata Tiago EV 2023',
      category: 'Electric',
      pricePerDay: 1900,
      seats: 4,
      description: 'Budget-friendly compact electric car for daily city errands.',
      pickupLocation: 'Kathmandu, Koteshwor',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-019',
      title: 'Isuzu D-Max V-Cross 2021',
      category: 'Pickup',
      pricePerDay: 6000,
      seats: 5,
      description: 'Reliable 4x4 pickup with high ground clearance.',
      pickupLocation: 'Dharan, Bhanu Chowk',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-020',
      title: 'Kia Carnival Limousine 2022',
      category: 'Van',
      pricePerDay: 7800,
      seats: 8,
      description: 'Luxury 8-seater MPV with captain chairs and dual-zone AC.',
      pickupLocation: 'Kathmandu, Boudha',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-021',
      title: 'Suzuki Baleno Alpha 2022',
      category: 'Hatchback',
      pricePerDay: 2100,
      seats: 5,
      description: 'Spacious premium hatchback with 360-degree camera.',
      pickupLocation: 'Lalitpur, Satdobato',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-022',
      title: 'Skoda Octavia 2020',
      category: 'Sedan',
      pricePerDay: 3900,
      seats: 5,
      description: 'Refined European sedan with huge luggage capacity.',
      pickupLocation: 'Kathmandu, Naxal',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-023',
      title: 'Mahindra XUV700 2023',
      category: 'SUV',
      pricePerDay: 5200,
      seats: 7,
      description: 'Feature-packed 7-seater SUV with ADAS safety suite.',
      pickupLocation: 'Pokhara, Damside',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-024',
      title: 'Hyundai Kona Electric 2022',
      category: 'Electric',
      pricePerDay: 4100,
      seats: 5,
      description: 'Compact electric SUV with crisp acceleration and quiet cabin.',
      pickupLocation: 'Bhaktapur, Sallaghari',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-025',
      title: 'Suzuki Jimny 4x4 2023',
      category: 'SUV',
      pricePerDay: 4600,
      seats: 4,
      description: 'Compact off-roader built for mountain trails and narrow passes.',
      pickupLocation: 'Pokhara, Lakeside',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-026',
      title: 'Honda Amaze VX 2021',
      category: 'Sedan',
      pricePerDay: 2400,
      seats: 5,
      description: 'Easy-to-drive CVT automatic sedan for relaxed city commuting.',
      pickupLocation: 'Kathmandu, Chabahil',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-027',
      title: 'Toyota Innova Crysta 2021',
      category: 'Van',
      pricePerDay: 5800,
      seats: 7,
      description: 'Trusted 7-seater MPV for comfortable intercity travel.',
      pickupLocation: 'Chitwan, Sauraha',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-028',
      title: 'Tata Altroz XZ 2022',
      category: 'Hatchback',
      pricePerDay: 1700,
      seats: 5,
      description: '5-star safety rated hatchback at an economical daily rate.',
      pickupLocation: 'Kathmandu, Gongabu',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-029',
      title: 'Neta V Electric 2023',
      category: 'Electric',
      pricePerDay: 2600,
      seats: 5,
      description: 'Light electric crossover with touchscreen controls.',
      pickupLocation: 'Lalitpur, Imadol',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-030',
      title: 'Nissan Navara PRO-4X 2022',
      category: 'Pickup',
      pricePerDay: 6800,
      seats: 5,
      description: 'Tough pickup truck with hill-descent control.',
      pickupLocation: 'Hetauda, Main Chowk',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-031',
      title: 'Mazda3 Sedan 2020',
      category: 'Sedan',
      pricePerDay: 3400,
      seats: 5,
      description: 'Stylish sedan with responsive handling and premium interior.',
      pickupLocation: 'Kathmandu, Sanepa',
      imagePaths: [],
    ),
    VehicleListing(
      id: 'demo-032',
      title: 'Suzuki WagonR Duo 2020',
      category: 'Hatchback',
      pricePerDay: 1500,
      seats: 4,
      description: 'Most affordable city car with tall headroom and easy visibility.',
      pickupLocation: 'Kathmandu, Kalimati',
      imagePaths: [],
    ),
  ];

  // ── Search & Filter Operations (US-M2-05, US-M2-06) ────────────────

  /// Returns all available listings (owner's available listings + demo dataset).
  /// In a real app this would call: GET /api/vehicles
  List<VehicleListing> getAllSearchableListings() {
    final availableOwnerListings = _listings.where((v) => v.isAvailable).toList();
    return [...availableOwnerListings, ..._demoSearchListings];
  }

  /// Searches and filters vehicles using AND logic across all criteria.
  ///
  /// - [keyword]: case-insensitive match on title, category, or pickupLocation
  /// - [minPrice] / [maxPrice]: inclusive daily price range
  /// - [categories]: multiple category selection (OR within categories, AND with others)
  /// - [minSeats]: minimum seat count
  ///
  /// When backend integration is wired, replace with:
  ///   GET /api/vehicles?search=...&category=...&minPrice=...&maxPrice=...&seats=...
  List<VehicleListing> searchVehicles({
    String keyword = '',
    double? minPrice,
    double? maxPrice,
    List<String> categories = const [],
    int? minSeats,
  }) {
    final allListings = getAllSearchableListings();
    final query = keyword.trim().toLowerCase();

    return allListings.where((vehicle) {
      // 1. Keyword match (title, category, pickupLocation) — case-insensitive
      if (query.isNotEmpty) {
        final matchesTitle = vehicle.title.toLowerCase().contains(query);
        final matchesCategory = vehicle.category.toLowerCase().contains(query);
        final matchesLocation =
            vehicle.pickupLocation.toLowerCase().contains(query);
        if (!matchesTitle && !matchesCategory && !matchesLocation) {
          return false;
        }
      }

      // 2. Price range filter (AND)
      if (minPrice != null && vehicle.pricePerDay < minPrice) {
        return false;
      }
      if (maxPrice != null && vehicle.pricePerDay > maxPrice) {
        return false;
      }

      // 3. Multiple category selection (AND with other filters)
      if (categories.isNotEmpty && !categories.contains(vehicle.category)) {
        return false;
      }

      // 4. Seats filter (AND)
      if (minSeats != null && vehicle.seats < minSeats) {
        return false;
      }

      return true;
    }).toList();
  }

  // ── CRUD Operations (US-M2-01, US-M2-03) ───────────────────────────

  /// Returns all listings owned by the current user (simulated).
  /// In a real app this would call: GET /api/vehicles/mine
  List<VehicleListing> getMyListings() {
    return List.unmodifiable(_listings);
  }

  /// Creates a new listing and adds it to the in-memory list.
  /// In a real app this would call: POST /api/vehicles
  Future<VehicleListing> createListing({
    required String title,
    String category = 'Sedan',
    required double pricePerDay,
    required int seats,
    required String description,
    required String pickupLocation,
    required List<String> imagePaths,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));

    final newListing = VehicleListing(
      id: 'listing-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      category: category,
      pricePerDay: pricePerDay,
      seats: seats,
      description: description,
      pickupLocation: pickupLocation,
      imagePaths: imagePaths,
    );

    _listings.insert(0, newListing);
    return newListing;
  }

  /// Updates an existing listing.
  /// In a real app this would call: PUT /api/vehicles/:id
  Future<VehicleListing> updateListing({
    required String id,
    required String title,
    String? category,
    required double pricePerDay,
    required int seats,
    required String description,
    required String pickupLocation,
    required List<String> imagePaths,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));

    final index = _listings.indexWhere((l) => l.id == id);
    if (index == -1) throw Exception('Listing not found');

    final updated = _listings[index].copyWith(
      title: title,
      category: category,
      pricePerDay: pricePerDay,
      seats: seats,
      description: description,
      pickupLocation: pickupLocation,
      imagePaths: imagePaths,
    );
    _listings[index] = updated;
    return updated;
  }

  /// Deletes a listing by its ID.
  /// In a real app this would call: DELETE /api/vehicles/:id
  Future<void> deleteListing(String id) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _listings.removeWhere((l) => l.id == id);
  }
}
