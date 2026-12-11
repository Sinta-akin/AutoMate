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
  static const String devMenu = '/dev-menu';
  static const String profile = '/profile';
  static const String profilePhoto = '/profile-photo';
  static const String documentUpload = '/document-upload';
  static const String rentalBooking = '/rental-booking';
  static const String myBookings = '/my-bookings';
  static const String ownerRentalRequests = '/owner-rental-requests';

  // Service Marketplace routes (M3: US-M3-25, US-M3-26, US-M3-27)

  static const String workshopRegistration = '/workshop-registration';
  static const String workshopProfile = '/workshop-profile';
  static const String editWorkshopProfile = '/edit-workshop-profile';
  static const String workshopBrowse = '/workshop-browse';
  static const String createServicePackage = '/create-service-package';
  static const String editServicePackage = '/edit-service-package';
  static const String serviceAppointments = '/service-appointments';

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
