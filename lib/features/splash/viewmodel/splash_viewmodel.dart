import 'package:flutter/foundation.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/utils/base_view_model.dart';
import 'package:automate/features/splash/model/splash_model.dart';  // ADD THIS
import 'package:automate/features/splash/repository/splash_repository.dart';  // ADD THIS
import 'package:automate/core/router/app_router.dart';

class SplashViewModel extends BaseViewModel {
  final SplashRepository _repository = SplashRepository();  // USE REPOSITORY
  String? _navigationRoute;
  String? get navigationRoute => _navigationRoute;

  Future<void> initialize() async {
    setLoading(true);  // FIX: setLoading not setBusy

    await Future.wait([
      _checkAuthAndDetermineRoute(),
      Future.delayed(SplashConfig.minimumDisplayDuration),
    ]);

    if (_navigationRoute != null) {
      notifyListeners();
    }
    setLoading(false);  // FIX: setLoading not setBusy
  }

  Future<void> _checkAuthAndDetermineRoute() async {
    try {
      _navigationRoute = await _repository.determineInitialRoute();  // USE REPOSITORY
    } catch (_) {
      _navigationRoute = AppConstants.landing;
    }
  }
}