import 'dart:convert';
import 'package:flutter/material.dart';

class SkuItem {
  final int? id;
  final String barcode;
  final String title;
  final String category;
  final double? originalPrice;
  final double? discountPrice;
  final String locationNotes;
  final bool isMarkedFound;
  final DateTime? markedAt;
  final Map<String, dynamic> rawData;

  SkuItem({
    this.id,
    required this.barcode,
    required this.title,
    this.category = '',
    this.originalPrice,
    this.discountPrice,
    this.locationNotes = '',
    this.isMarkedFound = false,
    this.markedAt,
    this.rawData = const {},
  });

  /// Normalizes a barcode string for resilient matching (trims whitespace, uppercase, strips leading zero if needed).
  static String normalizeBarcode(String raw) {
    String cleaned = raw.trim().replaceAll(RegExp(r'[\s\-\_]'), '');
    return cleaned;
  }

  /// Calculates percentage discount savings.
  double? get discountPercentage {
    if (originalPrice != null &&
        discountPrice != null &&
        originalPrice! > 0 &&
        discountPrice! < originalPrice!) {
      return ((originalPrice! - discountPrice!) / originalPrice!) * 100;
    }
    return null;
  }

  /// Amount saved.
  double? get savingsAmount {
    if (originalPrice != null && discountPrice != null) {
      return originalPrice! - discountPrice!;
    }
    return null;
  }

  /// Dynamic Clearance Price detection for Clearance Mode (5, 10, 15, 20, 25 SAR campaign).
  /// Checks discountPrice first, then inspects rawData columns matching
  /// 'clearance', 'sale price', 'price', 'sar', 'السعر', 'new price', etc.
  double? get clearancePrice {
    if (discountPrice != null && discountPrice! > 0) {
      return discountPrice;
    }

    // Check specific clearance/price keys in rawData
    for (final entry in rawData.entries) {
      final key = entry.key.toLowerCase().trim();
      if (key.contains('clearance') ||
          key.contains('sar') ||
          key.contains('السعر') ||
          key.contains('sale price') ||
          key.contains('new price') ||
          key.contains('promo price') ||
          key.contains('final price') ||
          (key.contains('price') && !key.contains('old') && !key.contains('orig') && !key.contains('was') && !key.contains('retail') && !key.contains('msrp'))) {
        final parsed = _parseNumericPrice(entry.value);
        if (parsed != null && parsed > 0) {
          return parsed;
        }
      }
    }

    // Fallback: check originalPrice if no specific sale price is present
    if (originalPrice != null && originalPrice! > 0) {
      return originalPrice;
    }

    return null;
  }

  /// Formatted clearance price string, e.g. "5 SAR", "10 SAR", "15 SAR".
  String get clearancePriceFormatted {
    final price = clearancePrice;
    if (price == null) return 'CLEARANCE';
    if (price % 1 == 0) {
      return '${price.toInt()} SAR';
    }
    return '${price.toStringAsFixed(2)} SAR';
  }

  /// High-contrast badge color tailored for the 5, 10, 15, 20, 25 SAR campaign:
  /// - 5 SAR -> Green
  /// - 10 SAR -> Blue
  /// - 15 SAR -> Orange
  /// - 20 / 25 SAR -> Purple
  /// - Other -> Vibrant Red
  Color get clearanceBadgeColor {
    final price = clearancePrice;
    if (price == null) return const Color(0xFFD32F2F);

    final rounded = price.round();
    if ((price - rounded).abs() < 0.05) {
      if (rounded == 5) return const Color(0xFF00A859); // Green
      if (rounded == 10) return const Color(0xFF0D6EFD); // Blue
      if (rounded == 15) return const Color(0xFFFF6600); // Orange
      if (rounded == 20 || rounded == 25) return const Color(0xFF8A2BE2); // Purple
    }

    return const Color(0xFFD32F2F); // Clearance Red
  }

  /// Clearance sorting helper text to guide staff into Fat Cat red boxes
  String get clearanceSortHelperText {
    final price = clearancePrice;
    if (price == null) return 'Sort to: Clearance Bin / Box';
    final rounded = price.round();
    if ((price - rounded).abs() < 0.05) {
      return 'Sort to: $rounded SAR Bin / Box';
    }
    return 'Sort to: ${price.toStringAsFixed(2)} SAR Bin / Box';
  }

  /// Detects if this item is flagged as a "Top 100" or Priority item.
  bool get isTop100Priority {
    for (final entry in rawData.entries) {
      final key = entry.key.toLowerCase().trim();
      final val = entry.value.toString().toLowerCase().trim();

      if (key.contains('top 100') ||
          key.contains('top100') ||
          key.contains('priority') ||
          key.contains('urgent') ||
          key.contains('الأولوية') ||
          key.contains('توب 100') ||
          key.contains('top_100')) {
        if (val.isNotEmpty && val != '0' && val != 'false' && val != 'no' && val != 'n') {
          return true;
        }
      }

      if (val.contains('top 100') || val.contains('top100') || val == 'priority' || val == 'high priority') {
        return true;
      }
    }

    // Check title or locationNotes for Top 100 flag
    if (title.toLowerCase().contains('top 100') ||
        title.toLowerCase().contains('priority') ||
        locationNotes.toLowerCase().contains('top 100') ||
        locationNotes.toLowerCase().contains('priority')) {
      return true;
    }

    return false;
  }

  /// Extracts department name if present in rawData or category
  String get department {
    for (final entry in rawData.entries) {
      final key = entry.key.toLowerCase().trim();
      if (key.contains('dept') || key.contains('department') || key.contains('القسم')) {
        final val = entry.value.toString().trim();
        if (val.isNotEmpty) return val;
      }
    }
    return category;
  }

  /// Helper to safely parse numeric price from messy string or num.
  static double? _parseNumericPrice(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    String str = val.toString().trim();
    // Strip everything except digits and decimal point
    str = str.replaceAll(RegExp(r'[^\d\.]'), '');
    return double.tryParse(str);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'barcode': normalizeBarcode(barcode),
      'raw_barcode': barcode,
      'title': title,
      'category': category,
      'original_price': originalPrice,
      'discount_price': discountPrice,
      'location_notes': locationNotes,
      'is_marked_found': isMarkedFound ? 1 : 0,
      'marked_at': markedAt?.toIso8601String(),
      'raw_data_json': jsonEncode(rawData),
    };
  }

  factory SkuItem.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic> parsedRaw = {};
    if (map['raw_data_json'] != null && (map['raw_data_json'] as String).isNotEmpty) {
      try {
        parsedRaw = jsonDecode(map['raw_data_json'] as String) as Map<String, dynamic>;
      } catch (_) {}
    }

    return SkuItem(
      id: map['id'] as int?,
      barcode: map['raw_barcode'] as String? ?? map['barcode'] as String? ?? '',
      title: map['title'] as String? ?? 'Unnamed Item',
      category: map['category'] as String? ?? '',
      originalPrice: (map['original_price'] as num?)?.toDouble(),
      discountPrice: (map['discount_price'] as num?)?.toDouble(),
      locationNotes: map['location_notes'] as String? ?? '',
      isMarkedFound: (map['is_marked_found'] as int? ?? 0) == 1,
      markedAt: map['marked_at'] != null ? DateTime.tryParse(map['marked_at'] as String) : null,
      rawData: parsedRaw,
    );
  }

  SkuItem copyWith({
    int? id,
    String? barcode,
    String? title,
    String? category,
    double? originalPrice,
    double? discountPrice,
    String? locationNotes,
    bool? isMarkedFound,
    DateTime? markedAt,
    Map<String, dynamic>? rawData,
  }) {
    return SkuItem(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      title: title ?? this.title,
      category: category ?? this.category,
      originalPrice: originalPrice ?? this.originalPrice,
      discountPrice: discountPrice ?? this.discountPrice,
      locationNotes: locationNotes ?? this.locationNotes,
      isMarkedFound: isMarkedFound ?? this.isMarkedFound,
      markedAt: markedAt ?? this.markedAt,
      rawData: rawData ?? this.rawData,
    );
  }
}
