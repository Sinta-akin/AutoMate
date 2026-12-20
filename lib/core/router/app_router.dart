import 'package:automate/features/vehicle_rental/presentation/screens/create_listing_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/edit_listing_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/my_listings_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/owner_dashboard_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/search_vehicles_screen.dart';

import 'package:flutter/material.dart';
import 'package:automate/views/login_screen.dart';
import 'package:automate/views/register_screen.dart';
import 'package:automate/views/email_verification_screen.dart';
import 'package:automate/views/forgot_password_screen.dart';
import 'package:automate/views/role_selection_screen.dart';
import 'package:automate/views/welcome_back_screen.dart';
import 'package:automate/views/landing_screen.dart';
import 'package:automate/views/vehicle_questionnaire_screen.dart';
import 'package:automate/views/category_selection_screen.dart';
import 'package:automate/models/vehicle_data.dart';
import 'package:automate/models/vehicle.dart';
import 'package:automate/views/vehicle_details_screen.dart';
import 'package:automate/views/owner_booking_requests_screen.dart';
import 'package:automate/views/owner_availability_screen.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/view/screens/edit_workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/service_appointments_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_browse_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_registration_screen.dart';
import 'package:automate/features/verification/presentation/screens/verification_screen.dart';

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
      case AppConstants.vehiclePreferences:
        return MaterialPageRoute(
          builder: (_) => const VehicleQuestionnaireScreen(),
          settings: settings,
        );
      case AppConstants.categorySelection:
        return MaterialPageRoute(
          builder: (_) => const CategorySelectionScreen(),
          settings: settings,
        );
      case AppConstants.vehicleDetails:
        final args = settings.arguments;
        // Falls back to the first sample vehicle if no Vehicle is passed.
        final vehicle = args is Vehicle ? args : VehicleData.vehicles.first;
        return MaterialPageRoute(
          builder: (_) => VehicleDetailsScreen(vehicle: vehicle),
          settings: settings,
        );
      case AppConstants.ownerBookings:
        return MaterialPageRoute(
          builder: (_) => const OwnerBookingRequestsScreen(),
          settings: settings,
        );
      case AppConstants.ownerAvailability:
        return MaterialPageRoute(
          builder: (_) => const OwnerAvailabilityScreen(),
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