import 'package:automate/features/knowledge_base/views/screens/knowledge_base_screen.dart';
import 'package:flutter/material.dart';

import 'package:automate/features/auth/presentation/screens/login_screen.dart';
import 'package:automate/features/auth/presentation/screens/register_screen.dart';
import 'package:automate/features/auth/presentation/screens/email_verification_screen.dart';
import 'package:automate/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:automate/features/auth/presentation/screens/role_selection_screen.dart';
import 'package:automate/features/auth/presentation/screens/welcome_back_screen.dart';
import 'package:automate/features/landing/presentation/screens/landing_screen.dart';
import 'package:automate/features/preferences/presentation/screens/preferences_screen.dart';
import 'package:automate/features/dev/presentation/screens/dev_menu_screen.dart';
import 'package:automate/features/profile/presentation/screens/profile_screen.dart';
import 'package:automate/features/profile/presentation/screens/profile_photo_screen.dart';
import 'package:automate/features/profile/presentation/screens/document_upload_screen.dart';
import 'package:automate/features/verification/presentation/screens/verification_screen.dart';

import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/view/screens/owner_rental_requests_screen.dart';
import 'package:automate/features/rental_booking/view/screens/rental_booking_screen.dart';
import 'package:automate/features/rental_booking/view/screens/renter_bookings_screen.dart';

import 'package:automate/features/vehicle_rental/presentation/screens/owner_dashboard_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/my_listings_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/create_listing_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/edit_listing_screen.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/search_vehicles_screen.dart';

import 'package:automate/features/bookings/presentation/screens/service_appointment_screen.dart';

import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/view/screens/edit_workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/service_appointments_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/service_package_form_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_browse_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_registration_screen.dart';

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

      // Vehicle Rental & Dashboard Routes
      case AppConstants.dashboard:
      case AppConstants.ownerDashboard:
        return MaterialPageRoute(
          builder: (_) => const OwnerDashboardScreen(),
          settings: settings,
        );

      case AppConstants.myListings:
        return MaterialPageRoute(
          builder: (_) => const MyListingsScreen(),
          settings: settings,
        );

      case AppConstants.createListing:
        return MaterialPageRoute(
          builder: (_) => const CreateListingScreen(),
          settings: settings,
        );

      case AppConstants.editListing:
        final args = settings.arguments;
        RentalVehicleModel listing;
        if (args is RentalVehicleModel) {
          listing = args;
        } else {
          listing = const RentalVehicleModel(
            id: 'demo_v_1',
            ownerId: 'demo_owner_01',
            name: 'Toyota Corolla 2022',
            brand: 'Toyota',
            model: 'Corolla',
            year: 2022,
            transmission: 'Automatic',
            fuelType: 'Petrol',
            seats: 5,
            dailyPrice: 2500,
            location: 'Kathmandu, Thamel',
          );
        }
        return MaterialPageRoute(
          builder: (_) => EditListingScreen(listing: listing),
          settings: settings,
        );

      case AppConstants.searchVehicles:
        return MaterialPageRoute(
          builder: (_) => const SearchVehiclesScreen(),
          settings: settings,
        );

      case AppConstants.serviceAppointment:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ServiceAppointmentScreen(
            workshopId: args?['workshopId'] ?? 'demo_workshop_01',
            workshopName: args?['workshopName'] ?? 'AutoFix Workshop',
            packageId: args?['packageId'] ?? 'demo_pkg_01',
            packageName: args?['packageName'] ?? 'Full Engine Diagnostic & Service',
            packagePrice: args?['packagePrice'] ?? 3500.0,
            durationMinutes: args?['durationMinutes'] ?? 60,
          ),
          settings: settings,
        );

      // Service Marketplace Routes (from dev)
      case AppConstants.workshopRegistration:
        return MaterialPageRoute(
          builder: (_) => const WorkshopRegistrationScreen(),
          settings: settings,
        );

      case AppConstants.workshopProfile:
        return MaterialPageRoute(
          builder: (_) => const WorkshopProfileScreen(),
          settings: settings,
        );

      case AppConstants.editWorkshopProfile:
        final args = settings.arguments;
        if (args is WorkshopModel) {
          return MaterialPageRoute(
            builder: (_) => EditWorkshopProfileScreen(workshop: args),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const WorkshopProfileScreen(),
          settings: settings,
        );

      case AppConstants.workshopBrowse:
        return MaterialPageRoute(
          builder: (_) => const WorkshopBrowseScreen(),
          settings: settings,
        );

      case AppConstants.createServicePackage:
        final args = settings.arguments;
        WorkshopModel? workshop;
        if (args is WorkshopModel) {
          workshop = args;
        } else if (args is Map<String, dynamic> &&
            args['workshop'] is WorkshopModel) {
          workshop = args['workshop'] as WorkshopModel;
        }
        return MaterialPageRoute(
          builder: (_) => ServicePackageFormScreen(workshop: workshop),
          settings: settings,
        );

      case AppConstants.editServicePackage:
        final args = settings.arguments;
        ServicePackageModel? package;
        WorkshopModel? workshop;
        if (args is ServicePackageModel) {
          package = args;
        } else if (args is Map<String, dynamic>) {
          if (args['package'] is ServicePackageModel) {
            package = args['package'] as ServicePackageModel;
          }
          if (args['workshop'] is WorkshopModel) {
            workshop = args['workshop'] as WorkshopModel;
          }
        }
        if (package != null) {
          return MaterialPageRoute(
            builder: (_) => EditServicePackageScreen(
              package: package!,
              workshop: workshop,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const WorkshopProfileScreen(),
          settings: settings,
        );

      case AppConstants.serviceAppointments:
        final args = settings.arguments;
        String? workshopId;
        String? workshopName;
        if (args is Map<String, dynamic>) {
          workshopId = args['workshopId'] as String?;
          workshopName = args['workshopName'] as String?;
        }
        return MaterialPageRoute(
          builder: (_) => ServiceAppointmentsScreen(
            workshopId: workshopId,
            workshopName: workshopName,
          ),
          settings: settings,
        );

            case AppConstants.knowledgeBase:
        return MaterialPageRoute(
          builder: (_) => const KnowledgeBaseScreen(),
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
