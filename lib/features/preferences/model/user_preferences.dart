/// A customer's saved vehicle preferences (questionnaire + categories).
class UserPreferences {
  final String? userId;
  final int? minBudget;
  final int? maxBudget;
  final String? vehicleType;
  final String? primaryUse;
  final Set<String> categoryIds;
  final bool questionnaireCompleted;
  final DateTime? updatedAt;
  final List<String>? vehicleTypes;
  final String? transmission;
  final String? fuelType;
  final double? budgetMin;
  final double? budgetMax;
  final String? primaryUseCase;
  final List<String>? mustHaveFeatures;

  const UserPreferences({
    this.userId,
    this.minBudget,
    this.maxBudget,
    this.vehicleType,
    this.primaryUse,
    this.categoryIds = const {},
    this.questionnaireCompleted = false,
    this.updatedAt,
    this.vehicleTypes,
    this.transmission,
    this.fuelType,
    this.budgetMin,
    this.budgetMax,
    this.primaryUseCase,
    this.mustHaveFeatures,
  });

  UserPreferences copyWith({
    String? userId,
    int? minBudget,
    int? maxBudget,
    String? vehicleType,
    String? primaryUse,
    Set<String>? categoryIds,
    bool? questionnaireCompleted,
    DateTime? updatedAt,
    List<String>? vehicleTypes,
    String? transmission,
    String? fuelType,
    double? budgetMin,
    double? budgetMax,
    String? primaryUseCase,
    List<String>? mustHaveFeatures,
  }) {
    return UserPreferences(
      userId: userId ?? this.userId,
      minBudget: minBudget ?? this.minBudget,
      maxBudget: maxBudget ?? this.maxBudget,
      vehicleType: vehicleType ?? this.vehicleType,
      primaryUse: primaryUse ?? this.primaryUse,
      categoryIds: categoryIds ?? this.categoryIds,
      questionnaireCompleted:
          questionnaireCompleted ?? this.questionnaireCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
      vehicleTypes: vehicleTypes ?? this.vehicleTypes,
      transmission: transmission ?? this.transmission,
      fuelType: fuelType ?? this.fuelType,
      budgetMin: budgetMin ?? this.budgetMin,
      budgetMax: budgetMax ?? this.budgetMax,
      primaryUseCase: primaryUseCase ?? this.primaryUseCase,
      mustHaveFeatures: mustHaveFeatures ?? this.mustHaveFeatures,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'minBudget': minBudget,
    'maxBudget': maxBudget,
    'vehicleType': vehicleType,
    'primaryUse': primaryUse,
    'categoryIds': categoryIds.toList(),
    'questionnaireCompleted': questionnaireCompleted,
    'updatedAt': updatedAt?.toIso8601String(),
    'vehicleTypes': vehicleTypes,
    'transmission': transmission,
    'fuelType': fuelType,
    'budgetMin': budgetMin,
    'budgetMax': budgetMax,
    'primaryUseCase': primaryUseCase,
    'mustHaveFeatures': mustHaveFeatures,
  };

  Map<String, dynamic> toJson() => toMap();

  factory UserPreferences.fromMap(Map<String, dynamic> map) {
    return UserPreferences(
      userId: map['userId'] as String?,
      minBudget: (map['minBudget'] as num?)?.toInt(),
      maxBudget: (map['maxBudget'] as num?)?.toInt(),
      vehicleType: map['vehicleType'] as String?,
      primaryUse: map['primaryUse'] as String?,
      categoryIds: (map['categoryIds'] as List<dynamic>?)?.map((e) => e.toString()).toSet() ?? const {},
      questionnaireCompleted: map['questionnaireCompleted'] as bool? ?? false,
      updatedAt: map['updatedAt'] != null ? DateTime.tryParse(map['updatedAt'].toString()) : null,
      vehicleTypes: (map['vehicleTypes'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      transmission: map['transmission'] as String?,
      fuelType: map['fuelType'] as String?,
      budgetMin: (map['budgetMin'] as num?)?.toDouble(),
      budgetMax: (map['budgetMax'] as num?)?.toDouble(),
      primaryUseCase: map['primaryUseCase'] as String?,
      mustHaveFeatures: (map['mustHaveFeatures'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
    );
  }

  factory UserPreferences.fromJson(Map<String, dynamic> map) => UserPreferences.fromMap(map);
}
