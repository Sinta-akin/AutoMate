import 'package:automate/features/preferences/model/user_preferences.dart';
import 'package:automate/features/preferences/repository/user_preferences_repository.dart';

import 'package:automate/core/utils/base_view_model.dart';

class PreferencesViewModel extends BaseViewModel {
  final UserPreferencesRepository _repository;
  UserPreferences? _preferences;

  PreferencesViewModel({UserPreferencesRepository? repository})
    : _repository = repository ?? UserPreferencesRepository();

  UserPreferences? get preferences => _preferences;

  /// Load preferences for user
  Future<void> load(String userId) async {
    await runGuarded(() async {
      _preferences = await _repository.getUserPreferences(userId);
      notifyListeners();
    });
  }

  /// Save preferences
  Future<void> save(UserPreferences prefs) async {
    await runGuarded(() async {
      await _repository.saveUserPreferences(prefs);
      _preferences = prefs;
      notifyListeners();
    });
  }

  /// Update a single field and save
  Future<void> updateField({
    List<String>? vehicleTypes,
    String? transmission,
    String? fuelType,
    double? budgetMin,
    double? budgetMax,
    String? primaryUseCase,
    List<String>? mustHaveFeatures,
  }) async {
    if (_preferences == null) return;

    final updated = _preferences!.copyWith(
      vehicleTypes: vehicleTypes,
      transmission: transmission,
      fuelType: fuelType,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      primaryUseCase: primaryUseCase,
      mustHaveFeatures: mustHaveFeatures,
    );
    await save(updated);
  }
}
