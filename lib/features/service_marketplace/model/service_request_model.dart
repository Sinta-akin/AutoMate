enum ServiceRequestStatus {
  pending,
  accepted,
  rejected,
  inProgress,
  readyForPickup,
  completed,
  cancelled;

  String get label {
    switch (this) {
      case ServiceRequestStatus.pending:
        return 'Pending Review';
      case ServiceRequestStatus.accepted:
        return 'Accepted';
      case ServiceRequestStatus.rejected:
        return 'Rejected';
      case ServiceRequestStatus.inProgress:
        return 'In Progress';
      case ServiceRequestStatus.readyForPickup:
        return 'Ready for Pickup';
      case ServiceRequestStatus.completed:
        return 'Completed';
      case ServiceRequestStatus.cancelled:
        return 'Cancelled';
    }
  }

  int get stepIndex {
    switch (this) {
      case ServiceRequestStatus.pending:
        return 0;
      case ServiceRequestStatus.accepted:
        return 1;
      case ServiceRequestStatus.inProgress:
        return 2;
      case ServiceRequestStatus.readyForPickup:
        return 3;
      case ServiceRequestStatus.completed:
        return 4;
      default:
        return 0;
    }
  }
}

class ServiceRequestModel {
  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String vehicleId;
  final String vehicleName;
  final String licensePlate;
  final String workshopId;
  final String workshopName;
  final String serviceType;
  final String description;
  final DateTime scheduledDate;
  final ServiceRequestStatus status;
  final String? rejectionReason;
  final double estimatedCost;
  final double? finalCost;
  final DateTime createdAt;
  final DateTime? completedAt;

  ServiceRequestModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.vehicleId,
    required this.vehicleName,
    required this.licensePlate,
    required this.workshopId,
    required this.workshopName,
    required this.serviceType,
    required this.description,
    required this.scheduledDate,
    required this.status,
    this.rejectionReason,
    required this.estimatedCost,
    this.finalCost,
    required this.createdAt,
    this.completedAt,
  });

  bool get isPending => status == ServiceRequestStatus.pending;
  bool get isAccepted => status == ServiceRequestStatus.accepted;
  bool get isRejected => status == ServiceRequestStatus.rejected;
  bool get isInProgress => status == ServiceRequestStatus.inProgress;
  bool get isReadyForPickup => status == ServiceRequestStatus.readyForPickup;
  bool get isCompleted => status == ServiceRequestStatus.completed;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'vehicleId': vehicleId,
      'vehicleName': vehicleName,
      'licensePlate': licensePlate,
      'workshopId': workshopId,
      'workshopName': workshopName,
      'serviceType': serviceType,
      'description': description,
      'scheduledDate': scheduledDate.toIso8601String(),
      'status': status.name,
      'rejectionReason': rejectionReason,
      'estimatedCost': estimatedCost,
      'finalCost': finalCost,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory ServiceRequestModel.fromMap(Map<String, dynamic> map) {
    ServiceRequestStatus parseStatus(String? name) {
      return ServiceRequestStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => ServiceRequestStatus.pending,
      );
    }

    return ServiceRequestModel(
      id: map['id'] as String? ?? '',
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      vehicleId: map['vehicleId'] as String? ?? '',
      vehicleName: map['vehicleName'] as String? ?? '',
      licensePlate: map['licensePlate'] as String? ?? '',
      workshopId: map['workshopId'] as String? ?? '',
      workshopName: map['workshopName'] as String? ?? '',
      serviceType: map['serviceType'] as String? ?? '',
      description: map['description'] as String? ?? '',
      scheduledDate: map['scheduledDate'] != null
          ? DateTime.parse(map['scheduledDate'] as String)
          : DateTime.now(),
      status: parseStatus(map['status'] as String?),
      rejectionReason: map['rejectionReason'] as String?,
      estimatedCost: (map['estimatedCost'] as num?)?.toDouble() ?? 0.0,
      finalCost: (map['finalCost'] as num?)?.toDouble(),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      completedAt: map['completedAt'] != null
          ? DateTime.parse(map['completedAt'] as String)
          : null,
    );
  }

  ServiceRequestModel copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? vehicleId,
    String? vehicleName,
    String? licensePlate,
    String? workshopId,
    String? workshopName,
    String? serviceType,
    String? description,
    DateTime? scheduledDate,
    ServiceRequestStatus? status,
    String? rejectionReason,
    double? estimatedCost,
    double? finalCost,
    DateTime? createdAt,
    DateTime? completedAt,
  }) {
    return ServiceRequestModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleName: vehicleName ?? this.vehicleName,
      licensePlate: licensePlate ?? this.licensePlate,
      workshopId: workshopId ?? this.workshopId,
      workshopName: workshopName ?? this.workshopName,
      serviceType: serviceType ?? this.serviceType,
      description: description ?? this.description,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      finalCost: finalCost ?? this.finalCost,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
