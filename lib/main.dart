import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/router/app_router.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/view_models/preferences_view_model.dart';
import 'package:automate/view_models/verification_view_model.dart';

void main() {
<<<<<<< HEAD
  runApp(const ProviderScope(child: AutoMateApp()));
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
=======
>>>>>>> c03c9d9 (Fixing File Structure Pt01)
  runApp(const AutoMateApp());
}

class AutoMateApp extends StatelessWidget {
  const AutoMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PreferencesViewModel()),
        ChangeNotifierProvider(create: (_) => VerificationViewModel()),
      ],
      child: MaterialApp(
        title: 'AutoMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        initialRoute: AppConstants.landing,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
