import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:midi_sku_finder/models/activity_mode.dart';
import 'package:midi_sku_finder/models/column_mapping.dart';
import 'package:midi_sku_finder/models/sku_item.dart';

void main() {
  group('SkuItem Normalization & Pricing Tests', () {
    test('normalizeBarcode cleans spaces, hyphens, and casing', () {
      expect(SkuItem.normalizeBarcode(' 0123-456-789 '), equals('0123456789'));
      expect(SkuItem.normalizeBarcode('upc_98765'), equals('upc98765'));
    });

    test('discountPercentage calculates correctly', () {
      final item = SkuItem(
        barcode: '123456',
        title: 'Test Shirt',
        originalPrice: 100.0,
        discountPrice: 40.0,
      );
      expect(item.discountPercentage, equals(60.0));
      expect(item.savingsAmount, equals(60.0));
    });
  });

  group('Clearance Mode & Pricing Badges Tests', () {
    test('detects clearance prices from discountPrice and rawData columns', () {
      final itemWithDiscount = SkuItem(
        barcode: '111',
        title: 'Clearance Shirt',
        discountPrice: 5.0,
      );
      expect(itemWithDiscount.clearancePrice, equals(5.0));
      expect(itemWithDiscount.clearancePriceFormatted, equals('5 SAR'));
      expect(itemWithDiscount.clearanceSortHelperText, equals('Sort to: 5 SAR Bin / Box'));
      expect(itemWithDiscount.clearanceBadgeColor, equals(const Color(0xFF00A859))); // Green

      final itemWithRawData = SkuItem(
        barcode: '222',
        title: 'Clearance Pants',
        rawData: {'Clearance Price': '10 SAR'},
      );
      expect(itemWithRawData.clearancePrice, equals(10.0));
      expect(itemWithRawData.clearancePriceFormatted, equals('10 SAR'));
      expect(itemWithRawData.clearanceSortHelperText, equals('Sort to: 10 SAR Bin / Box'));
      expect(itemWithRawData.clearanceBadgeColor, equals(const Color(0xFF0D6EFD))); // Blue

      final item15 = SkuItem(
        barcode: '333',
        title: 'Clearance Shoes',
        discountPrice: 15.0,
      );
      expect(item15.clearanceBadgeColor, equals(const Color(0xFFFF6600))); // Orange

      final item20 = SkuItem(
        barcode: '444',
        title: 'Clearance Jacket',
        discountPrice: 20.0,
      );
      expect(item20.clearanceBadgeColor, equals(const Color(0xFF8A2BE2))); // Purple

      final item25 = SkuItem(
        barcode: '555',
        title: 'Clearance Dress',
        discountPrice: 25.0,
      );
      expect(item25.clearanceBadgeColor, equals(const Color(0xFF8A2BE2))); // Purple
    });

    test('isTop100Priority accurately detects priority items', () {
      final normalItem = SkuItem(
        barcode: '100',
        title: 'Regular Towel',
        rawData: {'Stock': '50'},
      );
      expect(normalItem.isTop100Priority, isFalse);

      final top100Item = SkuItem(
        barcode: '101',
        title: 'Kitchen Blender',
        rawData: {'Top 100': 'Yes'},
      );
      expect(top100Item.isTop100Priority, isTrue);

      final priorityItem = SkuItem(
        barcode: '102',
        title: 'Cookware Set',
        rawData: {'Priority': '1'},
      );
      expect(priorityItem.isTop100Priority, isTrue);

      final titlePriorityItem = SkuItem(
        barcode: '103',
        title: 'Top 100 Air Fryer',
      );
      expect(titlePriorityItem.isTop100Priority, isTrue);
    });
  });

  group('ActivityMode Tests', () {
    test('ActivityMode converts to and from code string', () {
      expect(ActivityMode.discount.code, equals('discount'));
      expect(ActivityMode.clearance.code, equals('clearance'));
      expect(ActivityMode.general.code, equals('general'));

      expect(ActivityModeExtension.fromCode('clearance'), equals(ActivityMode.clearance));
      expect(ActivityModeExtension.fromCode('general'), equals(ActivityMode.general));
      expect(ActivityModeExtension.fromCode('discount'), equals(ActivityMode.discount));
      expect(ActivityModeExtension.fromCode('unknown'), equals(ActivityMode.discount));
    });
  });

  group('ColumnMapping Auto-Detection Tests', () {
    test('autoDetect correctly identifies standard retail headers', () {
      final headers = [
        'Item Barcode Number',
        'Product Description',
        'Dept Category',
        'Original MSRP Price',
        'Sale Promo Price',
        'Aisle Location Notes'
      ];

      final mapping = ColumnMapping.autoDetect(headers);

      expect(mapping.isValid, isTrue);
      expect(mapping.barcodeColIndex, equals(0));
      expect(mapping.titleColIndex, equals(1));
      expect(mapping.categoryColIndex, equals(2));
      expect(mapping.originalPriceColIndex, equals(3));
      expect(mapping.discountPriceColIndex, equals(4));
      expect(mapping.locationNotesColIndex, equals(5));
    });

    test('autoDetect correctly identifies clearance headers', () {
      final headers = [
        'SKU',
        'Item Name',
        'Department',
        'Clearance Price SAR',
        'Was Price'
      ];

      final mapping = ColumnMapping.autoDetect(headers);

      expect(mapping.isValid, isTrue);
      expect(mapping.barcodeColIndex, equals(0));
      expect(mapping.titleColIndex, equals(1));
      expect(mapping.categoryColIndex, equals(2));
      expect(mapping.discountPriceColIndex, equals(3)); // Clearance Price mapped as discount/sale price
      expect(mapping.originalPriceColIndex, equals(4));
    });
  });
}
