import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity_mode.dart';
import '../models/column_mapping.dart';
import '../models/sku_item.dart';
import '../services/database_service.dart';
import '../services/file_parser_service.dart';

class SkuProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();

  String _fileName = '';
  int _totalCount = 0;
  int _markedCount = 0;
  DateTime? _lastLoadedAt;
  ActivityMode _activityMode = ActivityMode.discount;
  String _detectedBarcodeHeader = 'Barcode/SKU';

  bool _isImporting = false;
  double _importProgress = 0.0;
  String _importStatusMessage = '';

  // Getters
  String get fileName => _fileName;
  int get totalCount => _totalCount;
  int get markedCount => _markedCount;
  DateTime? get lastLoadedAt => _lastLoadedAt;
  bool get hasDataset => _totalCount > 0;
  ActivityMode get activityMode => _activityMode;
  bool get isDiscountMode => _activityMode == ActivityMode.discount;
  bool get isClearanceMode => _activityMode == ActivityMode.clearance;
  bool get isGeneralMode => _activityMode == ActivityMode.general;
  String get detectedBarcodeHeader => _detectedBarcodeHeader;
  String get activeModeLabel => _activityMode.label;

  bool get isImporting => _isImporting;
  double get importProgress => _importProgress;
  String get importStatusMessage => _importStatusMessage;

  SkuProvider() {
    loadSavedState();
  }

  /// Restores metadata and persisted activity mode on app start.
  Future<void> loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    _fileName = prefs.getString('sku_active_filename') ?? '';
    _detectedBarcodeHeader = prefs.getString('sku_detected_barcode_header') ?? 'Barcode/SKU';

    final savedModeStr = prefs.getString('sku_activity_mode');
    if (savedModeStr != null) {
      _activityMode = ActivityModeExtension.fromCode(savedModeStr);
    } else {
      final legacyDiscount = prefs.getBool('sku_is_discount_mode');
      if (legacyDiscount != null) {
        _activityMode = legacyDiscount ? ActivityMode.discount : ActivityMode.general;
      } else {
        _activityMode = ActivityMode.clearance; // Default to clearance campaign
      }
    }

    final loadedStr = prefs.getString('sku_last_loaded_at');
    if (loadedStr != null) {
      _lastLoadedAt = DateTime.tryParse(loadedStr);
    }

    await refreshStats();
  }

  Future<void> refreshStats() async {
    final stats = await _dbService.getStats();
    _totalCount = stats['total'] ?? 0;
    _markedCount = stats['marked'] ?? 0;
    notifyListeners();
  }

  /// Switch activity mode (Discount Mode, Clearance Mode, General Inventory).
  Future<void> setActivityMode(ActivityMode mode) async {
    _activityMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sku_activity_mode', mode.code);
    await prefs.setBool('sku_is_discount_mode', mode == ActivityMode.discount);
    notifyListeners();
  }

  /// Legacy toggle mode helper.
  Future<void> toggleMode(bool discountMode) async {
    await setActivityMode(discountMode ? ActivityMode.discount : ActivityMode.general);
  }

  /// Import dataset from file.
  Future<bool> importFile({
    required String filePath,
    required ColumnMapping mapping,
    required String fileName,
    String barcodeHeader = 'Barcode/SKU',
    ActivityMode? targetMode,
  }) async {
    _isImporting = true;
    _importProgress = 0.0;
    _importStatusMessage = 'Parsing $fileName...';
    notifyListeners();

    try {
      // 1. Parse File
      final items = await FileParserService.parseDataset(
        filePath: filePath,
        mapping: mapping,
        onProgress: (processed) {
          _importStatusMessage = 'Parsed $processed rows...';
          notifyListeners();
        },
      );

      if (items.isEmpty) {
        _isImporting = false;
        _importStatusMessage = 'No valid SKU items found in file.';
        notifyListeners();
        return false;
      }

      _importStatusMessage = 'Storing ${items.length} items in local database...';
      _importProgress = 0.5;
      notifyListeners();

      // 2. Batch replace into SQLite
      await _dbService.replaceDataset(
        items,
        onProgress: (processed, total) {
          _importProgress = 0.5 + (processed / total) * 0.5;
          _importStatusMessage = 'Imported $processed / $total items...';
          notifyListeners();
        },
      );

      // 3. Save preferences
      final now = DateTime.now();
      _fileName = fileName;
      _lastLoadedAt = now;
      _detectedBarcodeHeader = barcodeHeader;

      if (targetMode != null) {
        _activityMode = targetMode;
      } else if (!mapping.isDiscountMode) {
        _activityMode = ActivityMode.general;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sku_active_filename', fileName);
      await prefs.setString('sku_last_loaded_at', now.toIso8601String());
      await prefs.setString('sku_activity_mode', _activityMode.code);
      await prefs.setBool('sku_is_discount_mode', _activityMode == ActivityMode.discount);
      await prefs.setString('sku_detected_barcode_header', barcodeHeader);

      await refreshStats();

      _isImporting = false;
      _importProgress = 1.0;
      _importStatusMessage = 'Imported $_totalCount items successfully!';
      notifyListeners();
      return true;
    } catch (e) {
      _isImporting = false;
      _importStatusMessage = 'Import failed: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Lookup barcode against SQLite database.
  Future<SkuItem?> lookup(String barcode) async {
    return await _dbService.lookupBarcode(barcode);
  }

  /// Toggle item marked found status.
  Future<SkuItem?> toggleMarkedFound(SkuItem item) async {
    if (item.id == null) return null;
    final updated = await _dbService.toggleMarkedFound(item.id!, item.isMarkedFound);
    await refreshStats();
    return updated;
  }

  /// Clear dataset.
  Future<void> clearDataset() async {
    await _dbService.clearAllItems();
    _fileName = '';
    _lastLoadedAt = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sku_active_filename');
    await prefs.remove('sku_last_loaded_at');
    await prefs.remove('sku_is_discount_mode');
    await prefs.remove('sku_detected_barcode_header');

    await refreshStats();
  }
}
