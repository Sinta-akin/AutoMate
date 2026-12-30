
import 'package:automate/features/splash/view/splash_view.dart';
import 'package:automate/features/splash/viewmodel/splash_viewmodel.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/router/app_router.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/features/preferences/viewmodel/preferences_view_model.dart';
import 'package:automate/features/profile/viewmodel/verification_view_model.dart';
import 'package:automate/features/rental_booking/viewmodel/bookings_view_model.dart';
import 'package:automate/features/ai_chatbot/viewmodel/chat_view_model.dart';
import 'package:automate/features/authentication/viewmodel/auth_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  debugPrint('[FirebaseInit] Firebase initialization started.');

  try {
    final app = await Firebase.initializeApp();

    debugPrint(
      '[FirebaseInit] Firebase initialization successful. '
          'App name: ${app.name}, '
          'Project ID: ${app.options.projectId}',
    );

    if (app.options.projectId != 'automate-73bb5') {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Unexpected Firebase project ID: ${app.options.projectId}',
      );
    }

    runApp(const AutoMateApp());
  } catch (e, st) {
    debugPrint('[FirebaseInit] Firebase initialization failed: $e');
    debugPrintStack(stackTrace: st);

    runApp(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text(
            'Firebase initialization failed. '
                'Please check your Firebase configuration.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ));
  }
}

// Main application widget
class AutoMateApp extends StatelessWidget {
  const AutoMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PreferencesViewModel()),
        ChangeNotifierProvider(create: (_) => VerificationViewModel()),
        ChangeNotifierProvider(create: (_) => BookingsViewModel()),
        ChangeNotifierProvider(create: (_) => ChatViewModel()),
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => SplashViewModel())
      ],
      child: MaterialApp(
        title: 'AutoMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        initialRoute: AppConstants.splash,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
