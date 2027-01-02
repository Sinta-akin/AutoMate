class MaintenanceRecordModel {
  final String id;
  final String vehicleId;
  final String vehicleName;
  final String workshopId;
  final String workshopName;
  final DateTime serviceDate;
  final String serviceType;
  final int mileage; // in kilometers
  final double cost;
  final List<String> partsReplaced;
  final String technicianNotes;
  final String? invoiceNumber;
  final int? nextServiceMileage;
  final DateTime? nextServiceDate;
  final String status; // 'completed', 'recommended'

  MaintenanceRecordModel({
    required this.id,
    required this.vehicleId,
    required this.vehicleName,
    required this.workshopId,
    required this.workshopName,
    required this.serviceDate,
    required this.serviceType,
    required this.mileage,
    required this.cost,
    required this.partsReplaced,
    required this.technicianNotes,
    this.invoiceNumber,
    this.nextServiceMileage,
    this.nextServiceDate,
    this.status = 'completed',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'vehicleName': vehicleName,
      'workshopId': workshopId,
      'workshopName': workshopName,
      'serviceDate': serviceDate.toIso8601String(),
      'serviceType': serviceType,
      'mileage': mileage,
      'cost': cost,
      'partsReplaced': partsReplaced,
      'technicianNotes': technicianNotes,
      'invoiceNumber': invoiceNumber,
      'nextServiceMileage': nextServiceMileage,
      'nextServiceDate': nextServiceDate?.toIso8601String(),
      'status': status,
    };
  }

  factory MaintenanceRecordModel.fromMap(Map<String, dynamic> map) {
    return MaintenanceRecordModel(
      id: map['id'] as String? ?? '',
      vehicleId: map['vehicleId'] as String? ?? '',
      vehicleName: map['vehicleName'] as String? ?? '',
      workshopId: map['workshopId'] as String? ?? '',
      workshopName: map['workshopName'] as String? ?? '',
      serviceDate: map['serviceDate'] != null
          ? DateTime.parse(map['serviceDate'] as String)
          : DateTime.now(),
      serviceType: map['serviceType'] as String? ?? '',
      mileage: (map['mileage'] as num?)?.toInt() ?? 0,
      cost: (map['cost'] as num?)?.toDouble() ?? 0.0,
      partsReplaced:
          (map['partsReplaced'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      technicianNotes: map['technicianNotes'] as String? ?? '',
      invoiceNumber: map['invoiceNumber'] as String?,
      nextServiceMileage: (map['nextServiceMileage'] as num?)?.toInt(),
      nextServiceDate: map['nextServiceDate'] != null
          ? DateTime.parse(map['nextServiceDate'] as String)
          : null,
      status: map['status'] as String? ?? 'completed',
    );
  }

  MaintenanceRecordModel copyWith({
    String? id,
    String? vehicleId,
    String? vehicleName,
    String? workshopId,
    String? workshopName,
    DateTime? serviceDate,
    String? serviceType,
    int? mileage,
    double? cost,
    List<String>? partsReplaced,
    String? technicianNotes,
    String? invoiceNumber,
    int? nextServiceMileage,
    DateTime? nextServiceDate,
    String? status,
  }) {
    return MaintenanceRecordModel(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleName: vehicleName ?? this.vehicleName,
      workshopId: workshopId ?? this.workshopId,
      workshopName: workshopName ?? this.workshopName,
      serviceDate: serviceDate ?? this.serviceDate,
      serviceType: serviceType ?? this.serviceType,
      mileage: mileage ?? this.mileage,
      cost: cost ?? this.cost,
      partsReplaced: partsReplaced ?? this.partsReplaced,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      nextServiceMileage: nextServiceMileage ?? this.nextServiceMileage,
      nextServiceDate: nextServiceDate ?? this.nextServiceDate,
      status: status ?? this.status,
    );
  }
}
