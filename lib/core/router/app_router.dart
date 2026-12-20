import 'package:automate/features/vehicle_rental/presentation/screens/create_listing_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/edit_listing_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/my_listings_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens.owner_dashboard_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/search_vehicles_screen.dart';

import 'package:flutter/material.dart';

import 'package:automate/views/auth/login_screen.dart';
import 'package:automate/views/auth/register_screen.dart';
import 'package:automate/views/auth/email_verification_screen.dart';
import 'package:automate/views/auth/forgot_password_screen.dart';
import 'package:automate/views/auth/role_selection_screen.dart';
import 'package:automate/views/auth/welcome_back_screen.dart';
import 'package:automate/views/landing/landing_screen.dart';
import 'package:automate/views/vehicle_questionnaire_screen.dart';
import 'package:automate/views/category_selection_screen.dart';
import 'package:automate/models/vehicle_data.dart';
import 'package:automate/models/vehicle.dart';
import 'package:automate/views/vehicle_details_screen.dart';
import 'package:automate/views/owner_booking_requests_screen.dart';
import 'package:automate/views/owner_availability_screen.dart';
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
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/view/screens/edit_workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/service_appointments_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_browse_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_registration_screen.dart';
import 'package:automate/features/verification/presentation/screens/verification_screen.dart';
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
      case AppConstants.devMenu:
        return MaterialPageRoute(
          builder: (_) => const DevMenuScreen(),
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