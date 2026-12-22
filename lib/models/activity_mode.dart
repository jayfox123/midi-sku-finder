import 'package:flutter/material.dart';

enum ActivityMode {
  discount,
  clearance,
  general,
}

extension ActivityModeExtension on ActivityMode {
  String get label {
    switch (this) {
      case ActivityMode.discount:
        return 'Discount Mode';
      case ActivityMode.clearance:
        return 'Clearance Mode';
      case ActivityMode.general:
        return 'General Check';
    }
  }

  String get shortLabel {
    switch (this) {
      case ActivityMode.discount:
        return 'Discount Mode';
      case ActivityMode.clearance:
        return 'Clearance Mode';
      case ActivityMode.general:
        return 'General Check';
    }
  }

  String get description {
    switch (this) {
      case ActivityMode.discount:
        return 'Verifies if an item is on discount or promotional offer';
      case ActivityMode.clearance:
        return 'Detects and highlights SAR clearance prices (5, 10, 15, 20, 25 SAR)';
      case ActivityMode.general:
        return 'Simple row data lookup for general inventory audits';
    }
  }

  String get code {
    switch (this) {
      case ActivityMode.discount:
        return 'discount';
      case ActivityMode.clearance:
        return 'clearance';
      case ActivityMode.general:
        return 'general';
    }
  }

  IconData get icon {
    switch (this) {
      case ActivityMode.discount:
        return Icons.local_offer_outlined;
      case ActivityMode.clearance:
        return Icons.sell;
      case ActivityMode.general:
        return Icons.inventory_2_outlined;
    }
  }

  Color get primaryColor {
    switch (this) {
      case ActivityMode.discount:
        return Colors.teal;
      case ActivityMode.clearance:
        return const Color(0xFFE53935); // Clearance Red
      case ActivityMode.general:
        return Colors.blue;
    }
  }

  static ActivityMode fromCode(String? code) {
    switch (code) {
      case 'clearance':
        return ActivityMode.clearance;
      case 'general':
        return ActivityMode.general;
      case 'discount':
      default:
        return ActivityMode.discount;
    }
  }
}
