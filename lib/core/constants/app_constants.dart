/// Centralized app constants extracted from the Figma design and requirements.
abstract class AppConstants {
  // Navigation routes

  static const String landing = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String emailVerification = '/email-verification';
  static const String forgotPassword = '/forgot-password';
  static const String roleSelection = '/role-selection';
  static const String welcomeBack = '/welcome-back';
  static const String dashboard = '/dashboard';
  static const String customerDashboard = '/customer-dashboard';
  static const String createListing = '/create-listing';
  static const String editListing = '/edit-listing';
  static const String myListings = '/my-listings';
  static const String searchVehicles = '/search-vehicles';
  static const String preferences = '/preferences';
  static const String verification = '/verification';
  static const String devMenu = '/dev-menu';
  static const String profile = '/profile';
  static const String profilePhoto = '/profile-photo';
  static const String documentUpload = '/document-upload';
  static const String rentalBooking = '/rental-booking';
  static const String myBookings = '/my-bookings';
  static const String ownerRentalRequests = '/owner-rental-requests';
  static const String workshopBrowse = '/workshop-browse';
  static const String workshopDetails = '/workshop-details';
  static const String servicePackageSelection = '/service-package-selection';
  static const String chat = '/chat';
  static const String vehiclePreferences = '/vehicle-preferences';
  static const String categorySelection = '/category-selection';
  static const String vehicleDetails = '/vehicle-details';
  static const String ownerBookings = '/owner-bookings';
  static const String ownerAvailability = '/owner-availability';
  static const String workshopRequests = '/workshop-requests';
  static const String serviceTracking = '/service-tracking';
  static const String maintenanceHistory = '/maintenance-history';
  static const String workshopRegistration = '/workshop-registration';
  static const String workshopProfile = '/workshop-profile';
  static const String editWorkshopProfile = '/edit-workshop-profile';
  static const String createServicePackage = '/create-service-package';
  static const String editServicePackage = '/edit-service-package';
  static const String serviceAppointments = '/service-appointments';
  static const String splash = '/splash';
  // Asset paths

  static const String logo = 'assets/images/logo.png';
  static const String landingHeroImage = 'assets/images/landing_hero.png';
  static const String serviceHeroImage = 'assets/images/service_hero.png';
  static const String customerIcon = 'assets/icons/customer.png';
  static const String vehicleOwnerIcon = 'assets/icons/vehicle_owner.png';
  static const String workshopIcon = 'assets/icons/workshop.png';

  // Validation messages

  static const String requiredField = 'This field is required';
  static const String invalidEmail = 'Please enter a valid email address';
  static const String passwordTooShort =
      'Password must be at least 8 characters';
  static const String passwordMismatch = 'Passwords do not match';

  // Simulated credentials

  static const String simulatedEmail = 'arjun.kumar@example.com';
  static const String simulatedPassword = 'password123';


}
