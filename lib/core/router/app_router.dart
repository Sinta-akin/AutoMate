import 'package:automate/features/vehicle_rental/view/create_listing_screen.dart';
import 'package:automate/features/vehicle_rental/view/edit_listing_screen.dart';
import 'package:automate/features/vehicle_rental/view/my_listings_screen.dart';
import 'package:automate/features/vehicle_rental/view/owner_dashboard_screen.dart';
import 'package:automate/features/vehicle_rental/view/customer_dashboard_screen.dart';
import 'package:automate/features/vehicle_rental/view/search_vehicles_screen.dart';

import 'package:flutter/material.dart';

import 'package:automate/features/authentication/view/login_screen.dart';
import 'package:automate/features/authentication/view/register_screen.dart';
import 'package:automate/features/authentication/view/email_verification_screen.dart';
import 'package:automate/features/authentication/view/forgot_password_screen.dart';
import 'package:automate/features/authentication/view/role_selection_screen.dart';
import 'package:automate/features/authentication/view/welcome_back_screen.dart';
import 'package:automate/features/authentication/view/landing_screen.dart';
import 'package:automate/features/preferences/view/vehicle_questionnaire_screen.dart';
import 'package:automate/features/preferences/view/category_selection_screen.dart';
import 'package:automate/features/vehicle_rental/model/vehicle_data.dart';
import 'package:automate/features/vehicle_rental/model/vehicle.dart';
import 'package:automate/features/vehicle_rental/view/vehicle_details_screen.dart';
import 'package:automate/features/rental_booking/view/owner_availability_screen.dart';
import 'package:automate/features/dev/dev_menu_screen.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/view/workshop_browse_screen.dart';
import 'package:automate/features/service_marketplace/view/workshop_details_screen.dart';
import 'package:automate/features/ai_chatbot/view/chat_screen.dart';
import 'package:automate/features/rental_booking/view/rental_booking_screen.dart';
import 'package:automate/features/rental_booking/view/renter_bookings_screen.dart';
import 'package:automate/features/rental_booking/view/owner_rental_requests_screen.dart';
import 'package:automate/features/profile/view/document_upload_screen.dart';
import 'package:automate/core/constants/app_constants.dart';

import '../../features/splash/view/splash_view.dart';

/// Application router using named routes.
class AppRouter {
  /// Centralized role-based dashboard route resolver.
  static String getDashboardRouteForRole(dynamic role) {
    final str = role.toString().toLowerCase();
    if (str.contains('owner') || str.contains('vehicle')) {
      return AppConstants.dashboard;
    } else if (str.contains('workshop') || str.contains('shop')) {
      return AppConstants.workshopProfile;
    } else {
      return AppConstants.customerDashboard;
    }
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppConstants.landing:
        return MaterialPageRoute(
          builder: (_) => const LandingScreen(),
          settings: settings,
        );
      //   for splash screen
      case AppConstants.splash:
        return MaterialPageRoute(
            builder: (_) => const SplashScreen(),
            settings: settings);


      case AppConstants.customerDashboard:
        return MaterialPageRoute(
          builder: (_) => const CustomerDashboardScreen(),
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

      case AppConstants.documentUpload:
        return MaterialPageRoute(
          builder: (_) => const DocumentUploadScreen(),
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
      case AppConstants.dashboard:
        return MaterialPageRoute(
          builder: (_) => const OwnerDashboardScreen(),
          settings: settings,
        );
      case AppConstants.createListing:
        return MaterialPageRoute(
          builder: (_) => const CreateListingScreen(),
          settings: settings,
        );
      case AppConstants.editListing:
        final args = settings.arguments;
        if (args is RentalVehicleModel) {
          return MaterialPageRoute(
            builder: (_) => EditListingScreen(listing: args),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const OwnerDashboardScreen(),
          settings: settings,
        );
      case AppConstants.myListings:
        return MaterialPageRoute(
          builder: (_) => const MyListingsScreen(),
          settings: settings,
        );
      case AppConstants.searchVehicles:
        return MaterialPageRoute(
          builder: (_) => const SearchVehiclesScreen(),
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
        final vehicle = args is Vehicle ? args : VehicleData.vehicles.first;
        return MaterialPageRoute(
          builder: (_) => VehicleDetailsScreen(vehicle: vehicle),
          settings: settings,
        );
      case AppConstants.rentalBooking:
        final args = settings.arguments;
        RentalVehicleModel model;
        if (args is RentalVehicleModel) {
          model = args;
        } else if (args is Vehicle) {
          model = RentalVehicleModel(
            id: args.id,
            ownerId: 'demo_owner_01',
            name: args.title,
            brand: args.categoryName,
            model: args.model,
            year: 2022,
            transmission: 'Automatic',
            fuelType: 'Petrol',
            seats: args.seats,
            dailyPrice: args.dailyPrice.toDouble(),
            location: args.pickupLocation,
            imageUrl: args.images.isNotEmpty ? args.images.first : null,
            imageUrls: args.images,
            description: args.description,
            category: args.categoryName,
            isAvailable: true,
          );
        } else {
          model = const RentalVehicleModel(
            id: 'v1',
            ownerId: 'demo_owner_01',
            name: 'Toyota Fortuner',
            brand: 'Toyota',
            model: 'Fortuner 4x4',
            year: 2022,
            transmission: 'Automatic',
            fuelType: 'Diesel',
            seats: 7,
            dailyPrice: 9500,
            location: 'Lazimpat, Kathmandu',
          );
        }
        return MaterialPageRoute(
          builder: (_) => RentalBookingScreen(vehicle: model),
          settings: settings,
        );
      case AppConstants.myBookings:
        return MaterialPageRoute(
          builder: (_) => const RenterBookingsScreen(),
          settings: settings,
        );
      case AppConstants.ownerRentalRequests:
      case AppConstants.ownerBookings:
        return MaterialPageRoute(
          builder: (_) => const OwnerRentalRequestsScreen(),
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
        final workshop = args is Map<String, dynamic>
            ? args['workshop'] as Workshop
            : null;
        final packages = args is Map<String, dynamic>
            ? (args['packages'] as List)
                  .map((e) => e as ServicePackage)
                  .toList()
            : null;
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
          builder: (_) => const WorkshopBrowseScreen(),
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
