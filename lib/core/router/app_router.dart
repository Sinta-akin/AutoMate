import 'package:flutter/material.dart';
import 'package:automate/views/auth/login_screen.dart';
import 'package:automate/views/auth/register_screen.dart';
import 'package:automate/views/auth/email_verification_screen.dart';
import 'package:automate/views/auth/forgot_password_screen.dart';
import 'package:automate/views/auth/role_selection_screen.dart';
import 'package:automate/views/auth/welcome_back_screen.dart';
import 'package:automate/views/landing/landing_screen.dart';
import 'package:automate/views/preferences/preferences_screen.dart';
import 'package:automate/views/verification/verification_screen.dart';
import 'package:automate/features/dev/presentation/screens/dev_menu_screen.dart';
import 'package:automate/features/profile/presentation/screens/profile_screen.dart';
import 'package:automate/features/profile/presentation/screens/profile_photo_screen.dart';
import 'package:automate/features/profile/presentation/screens/document_upload_screen.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/view/screens/rental_booking_screen.dart';
import 'package:automate/features/rental_booking/view/screens/renter_bookings_screen.dart';
import 'package:automate/features/rental_booking/view/screens/owner_rental_requests_screen.dart';
import 'package:automate/models/workshop_model.dart';
import 'package:automate/views/workshop/workshop_browse_screen.dart';
import 'package:automate/views/workshop/workshop_details_screen.dart';
import 'package:automate/views/chat/chat_screen.dart';
import 'package:automate/core/constants/app_constants.dart';

/// Application router using named routes.
class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppConstants.landing:
        return MaterialPageRoute(
          builder: (_) => const LandingScreen(),
          settings: settings,
        );
      case AppConstants.login:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );
      case AppConstants.register:
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );
      case AppConstants.emailVerification:
        return MaterialPageRoute(
          builder: (_) => const EmailVerificationScreen(),
          settings: settings,
        );
      case AppConstants.forgotPassword:
        return MaterialPageRoute(
          builder: (_) => const ForgotPasswordScreen(),
          settings: settings,
        );
      case AppConstants.roleSelection:
        return MaterialPageRoute(
          builder: (_) => const RoleSelectionScreen(),
          settings: settings,
        );
      case AppConstants.welcomeBack:
        return MaterialPageRoute(
          builder: (_) => const WelcomeBackScreen(),
          settings: settings,
        );
      case AppConstants.preferences:
        return MaterialPageRoute(
          builder: (_) => const PreferencesScreen(),
          settings: settings,
        );
      case AppConstants.verification:
        return MaterialPageRoute(
          builder: (_) => const VerificationScreen(),
          settings: settings,
        );
      case AppConstants.devMenu:
        return MaterialPageRoute(
          builder: (_) => const DevMenuScreen(),
          settings: settings,
        );
      case AppConstants.profile:
        return MaterialPageRoute(
          builder: (_) => const ProfileScreen(),
          settings: settings,
        );
      case AppConstants.profilePhoto:
        return MaterialPageRoute(
          builder: (_) => const ProfilePhotoScreen(),
          settings: settings,
        );
      case AppConstants.documentUpload:
        final args = settings.arguments;
        final returnOnSuccess =
            args is Map<String, dynamic> && args['returnOnSuccess'] == true;
        return MaterialPageRoute(
          builder: (_) => DocumentUploadScreen(
            returnOnSuccess: returnOnSuccess,
          ),
          settings: settings,
        );
      case AppConstants.rentalBooking:
        final args = settings.arguments;
        RentalVehicleModel vehicle;
        DateTime? initialStartDate;
        DateTime? initialEndDate;
        if (args is RentalVehicleModel) {
          vehicle = args;
        } else if (args is Map<String, dynamic> &&
            args['vehicle'] is RentalVehicleModel) {
          vehicle = args['vehicle'] as RentalVehicleModel;
          initialStartDate = args['startDate'] as DateTime?;
          initialEndDate = args['endDate'] as DateTime?;
        } else {
          vehicle = const RentalVehicleModel(
            id: 'demo_vehicle_01',
            ownerId: 'demo_owner_01',
            name: 'Hyundai Creta SX',
            brand: 'Hyundai',
            model: 'Creta SX',
            year: 2023,
            transmission: 'Automatic',
            fuelType: 'Petrol',
            seats: 5,
            dailyPrice: 2000,
            location: 'Kathmandu, Nepal',
          );
        }
        return MaterialPageRoute(
          builder: (_) => RentalBookingScreen(
            vehicle: vehicle,
            initialStartDate: initialStartDate,
            initialEndDate: initialEndDate,
          ),
          settings: settings,
        );
      case AppConstants.myBookings:
        return MaterialPageRoute(
          builder: (_) => const RenterBookingsScreen(),
          settings: settings,
        );
      case AppConstants.ownerRentalRequests:
        return MaterialPageRoute(
          builder: (_) => const OwnerRentalRequestsScreen(),
          settings: settings,
        );
      case AppConstants.workshopBrowse:
        return MaterialPageRoute(
          builder: (_) => const WorkshopBrowseScreen(),
          settings: settings,
        );
      case AppConstants.workshopDetails:
        final args = settings.arguments;
        final workshop = args as Workshop;
        return MaterialPageRoute(
          builder: (_) => WorkshopDetailsScreen(workshop: workshop),
          settings: settings,
        );
      case AppConstants.servicePackageSelection:
        final args = settings.arguments;
        final workshop = args is Map<String, dynamic> ? args['workshop'] as Workshop : null;
        final packages = args is Map<String, dynamic> ? (args['packages'] as List).map((e) => e as ServicePackage).toList() : null;
        if (workshop != null && packages != null) {
          return MaterialPageRoute(
            builder: (_) => ServicePackageSelectionScreen(
              workshop: workshop,
              servicePackages: packages,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => WorkshopBrowseScreen(),
          settings: settings,
        );
      case AppConstants.chat:
        return MaterialPageRoute(
          builder: (_) => const ChatScreen(),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const LandingScreen(),
          settings: settings,
        );
    }
  }
}
