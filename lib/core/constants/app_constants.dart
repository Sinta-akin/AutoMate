/// Centralized app constants extracted from the Figma design and requirements.
abstract class AppConstants {
  // MARK: - Navigation routes

  static const String landing = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String emailVerification = '/email-verification';
  static const String forgotPassword = '/forgot-password';
  static const String roleSelection = '/role-selection';
  static const String welcomeBack = '/welcome-back';

  static const String preferences = '/preferences';
  static const String verification = '/verification';
  static const String devMenu = '/dev-menu';
  static const String profile = '/profile';
  static const String profilePhoto = '/profile-photo';
  static const String documentUpload = '/document-upload';
  static const String rentalBooking = '/rental-booking';
  static const String myBookings = '/my-bookings';
  static const String ownerRentalRequests = '/owner-rental-requests';

  // Vehicle Rental feature routes
  static const String dashboard = '/dashboard';
  static const String ownerDashboard = '/owner-dashboard';
  static const String myListings = '/my-listings';
  static const String createListing = '/create-listing';
  static const String editListing = '/edit-listing';
  static const String searchVehicles = '/search-vehicles';
  static const String serviceAppointment = '/service-appointment';

  // Service Marketplace feature routes (from dev)
  static const String workshopRegistration = '/workshop-registration';
  static const String workshopProfile = '/workshop-profile';
  static const String editWorkshopProfile = '/edit-workshop-profile';
  static const String workshopBrowse = '/workshop-browse';
  static const String createServicePackage = '/create-service-package';
  static const String editServicePackage = '/edit-service-package';
  static const String serviceAppointments = '/service-appointments';
  static const String knowledgeBase = '/knowledge-base';

  // MARK: - Asset paths

  static const String logo = 'assets/images/logo.png';
  static const String landingHeroImage = 'assets/images/landing_hero.png';
  static const String serviceHeroImage = 'assets/images/service_hero.png';
  static const String customerIcon = 'assets/icons/customer.png';
  static const String vehicleOwnerIcon = 'assets/icons/vehicle_owner.png';
  static const String workshopIcon = 'assets/icons/workshop.png';

  // MARK: - Validation messages

  static const String requiredField = 'This field is required';
  static const String invalidEmail = 'Please enter a valid email address';
  static const String passwordTooShort = 'Password must be at least 8 characters';
  static const String passwordMismatch = 'Passwords do not match';

  // MARK: - Simulated credentials

  static const String simulatedEmail = 'arjun.kumar@example.com';
  static const String simulatedPassword = 'password123';
}
