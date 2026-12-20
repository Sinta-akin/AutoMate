import 'package:flutter/material.dart';

import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';
import 'package:automate/features/service_marketplace/view/screens/workshop_registration_screen.dart';

/// Dedicated screen for editing an existing workshop profile (US-M3-25 D).
class EditWorkshopProfileScreen extends StatelessWidget {
  final WorkshopModel workshop;
  final WorkshopRepository? repository;

  const EditWorkshopProfileScreen({
    super.key,
    required this.workshop,
    this.repository,
  });

  @override
  Widget build(BuildContext context) {
    return WorkshopRegistrationScreen(
      existingWorkshop: workshop,
      repository: repository,
    );
  }
}
