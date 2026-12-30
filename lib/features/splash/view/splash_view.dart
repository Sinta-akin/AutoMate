import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/features/splash/viewmodel/splash_viewmodel.dart';
import 'package:automate/features/splash/model/splash_model.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SplashViewModel>().initialize().then((_) {
        final route = context.read<SplashViewModel>().navigationRoute;
        if (route != null && mounted) {
          Navigator.pushNamedAndRemoveUntil(context, route, (route) => false);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // or your theme color
      body: Center(
        child: Image.asset(
          SplashConfig.logoAsset,
          width: 120,
          height: 120,
          errorBuilder: (_, __, ___) => const Icon(Icons.directions_car, size: 80),
        ),
      ),
    );
  }
}