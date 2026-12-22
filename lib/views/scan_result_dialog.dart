import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/activity_mode.dart';
import '../models/sku_item.dart';
import '../providers/sku_provider.dart';
import '../services/audio_feedback_service.dart';

class ScanResultDialog extends StatefulWidget {
  final String barcode;
  final SkuItem? item;
  final VoidCallback onScanNext;

  const ScanResultDialog({
    super.key,
    required this.barcode,
    this.item,
    required this.onScanNext,
  });

  static Future<void> show(
    BuildContext context, {
    required String barcode,
    required SkuItem? item,
    required VoidCallback onScanNext,
  }) {
    if (item != null) {
      AudioFeedbackService.playMatchFound();
    } else {
      AudioFeedbackService.playNoMatch();
    }

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ScanResultDialog(
        barcode: barcode,
        item: item,
        onScanNext: onScanNext,
      ),
    );
  }

  @override
  State<ScanResultDialog> createState() => _ScanResultDialogState();
}

class _ScanResultDialogState extends State<ScanResultDialog> {
  late SkuItem? _currentItem;
  bool _isToggling = false;

  @override
  void initState() {
    super.initState();
    _currentItem = widget.item;
  }

  Future<void> _toggleMark() async {
    if (_currentItem == null) return;
    setState(() {
      _isToggling = true;
    });

    final provider = Provider.of<SkuProvider>(context, listen: false);
    final updated = await provider.toggleMarkedFound(_currentItem!);

    if (mounted) {
      setState(() {
        _currentItem = updated ?? _currentItem?.copyWith(isMarkedFound: !_currentItem!.isMarkedFound);
        _isToggling = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final skuProvider = Provider.of<SkuProvider>(context);
    final isMatch = _currentItem != null;

    Color bannerColor;
    String bannerTitle;

    if (isMatch) {
      switch (skuProvider.activityMode) {
        case ActivityMode.clearance:
          bannerColor = _currentItem!.clearanceBadgeColor;
          bannerTitle = 'CLEARANCE MATCH • ${_currentItem!.clearancePriceFormatted}';
          break;
        case ActivityMode.discount:
          bannerColor = Colors.green.shade700;
          bannerTitle = 'ITEM FOUND';
          break;
        case ActivityMode.general:
          bannerColor = Colors.blue.shade700;
          bannerTitle = 'ITEM FOUND';
          break;
      }
    } else {
      switch (skuProvider.activityMode) {
        case ActivityMode.clearance:
          bannerColor = const Color(0xFFC62828);
          bannerTitle = 'NOT ON CLEARANCE LIST';
          break;
        case ActivityMode.discount:
          bannerColor = Colors.amber.shade800;
          bannerTitle = 'ITEM NOT FOUND';
          break;
        case ActivityMode.general:
          bannerColor = Colors.amber.shade800;
          bannerTitle = 'ITEM NOT FOUND';
          break;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).canvasColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: bannerColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Icon(
                  isMatch ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bannerTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'Barcode: ${widget.barcode}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onScanNext();
                  },
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20.0),
            child: isMatch ? _buildMatchDetails(context, skuProvider) : _buildNoMatchDetails(context, skuProvider),
          ),

          // Bottom Action Button (SafeArea protected from Android nav bar)
          SafeArea(
            bottom: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMatch ? Colors.green.shade800 : Colors.blue.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text(
                  'SCAN NEXT ITEM',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onScanNext();
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildMatchDetails(BuildContext context, SkuProvider provider) {
    final item = _currentItem!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mode-Specific Card Display
        if (provider.isClearanceMode)
          _buildClearanceCard(context, item, provider)
        else if (provider.isDiscountMode && (item.discountPrice != null || item.originalPrice != null))
          _buildDiscountDetails(context, item, provider)
        else
          _buildGeneralInventoryDetails(context, item, provider),

        const SizedBox(height: 16),

        // Isolate / Mark Handled Action Button
        _buildMarkHandledButton(context, item, provider),
      ],
    );
  }

  /// Specialized Clearance Mode Card with Price Badge & Sorting Guide
  Widget _buildClearanceCard(BuildContext context, SkuItem item, SkuProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top 100 Priority Indicator
        if (item.isTop100Priority) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.amber.shade700, Colors.orange.shade800],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withOpacity(0.35),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'TOP 100 PRIORITY ITEM',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ],

        // High-Contrast Bold Clearance Price Badge
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          decoration: BoxDecoration(
            color: item.clearanceBadgeColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: item.clearanceBadgeColor.withOpacity(0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                item.clearancePriceFormatted,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.clearanceSortHelperText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Directly sort into Fat Cat red clearance box',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Complete Row Details (Title, Category, Department, Old Price vs Clearance)
        Text(
          item.title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        // Department, Category, Location Pills
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (item.department.isNotEmpty)
              Chip(
                avatar: const Icon(Icons.apartment, size: 16, color: Colors.indigo),
                label: Text('Dept: ${item.department}'),
                backgroundColor: Colors.indigo.shade50,
                side: BorderSide(color: Colors.indigo.shade200),
                visualDensity: VisualDensity.compact,
              ),
            if (item.category.isNotEmpty && item.category != item.department)
              Chip(
                avatar: const Icon(Icons.category, size: 16, color: Colors.teal),
                label: Text(item.category),
                backgroundColor: Colors.teal.shade50,
                side: BorderSide(color: Colors.teal.shade200),
                visualDensity: VisualDensity.compact,
              ),
            if (item.locationNotes.isNotEmpty)
              Chip(
                avatar: const Icon(Icons.place, size: 16, color: Colors.blueGrey),
                label: Text(item.locationNotes),
                backgroundColor: Colors.blueGrey.shade50,
                side: BorderSide(color: Colors.blueGrey.shade200),
                visualDensity: VisualDensity.compact,
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                'Items Isolated: ${provider.markedCount}',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.red.shade900),
              ),
            ),
          ],
        ),

        // Old Price vs Clearance Price Row
        if (item.originalPrice != null && item.originalPrice! > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ORIGINAL PRICE', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    Text(
                      '${item.originalPrice!.toStringAsFixed(2)} SAR',
                      style: const TextStyle(
                        fontSize: 16,
                        decoration: TextDecoration.lineThrough,
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (item.clearancePrice != null && item.originalPrice! > item.clearancePrice!)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade700,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'SAVE ${(item.originalPrice! - item.clearancePrice!).toStringAsFixed(0)} SAR',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // Additional attributes if present in rawData
        if (item.rawData.length > 3) ...[
          const SizedBox(height: 12),
          _buildCompactRawDataTable(item),
        ],
      ],
    );
  }

  /// Discount Mode Details
  Widget _buildDiscountDetails(BuildContext context, SkuItem item, SkuProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (item.category.isNotEmpty)
              Chip(
                avatar: const Icon(Icons.category, size: 16, color: Colors.teal),
                label: Text(item.category),
                backgroundColor: Colors.teal.shade50,
                side: BorderSide(color: Colors.teal.shade200),
                visualDensity: VisualDensity.compact,
              ),
            if (item.locationNotes.isNotEmpty)
              Chip(
                avatar: const Icon(Icons.place, size: 16, color: Colors.indigo),
                label: Text(item.locationNotes),
                backgroundColor: Colors.indigo.shade50,
                side: BorderSide(color: Colors.indigo.shade200),
                visualDensity: VisualDensity.compact,
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Scanned: ${provider.markedCount} / ${provider.totalCount}',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildDiscountPricingCard(item),
      ],
    );
  }

  /// General Inventory Details
  Widget _buildGeneralInventoryDetails(BuildContext context, SkuItem item, SkuProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (item.category.isNotEmpty)
              Chip(
                avatar: const Icon(Icons.category, size: 16, color: Colors.teal),
                label: Text(item.category),
                backgroundColor: Colors.teal.shade50,
                side: BorderSide(color: Colors.teal.shade200),
                visualDensity: VisualDensity.compact,
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Total Found: ${provider.markedCount} / ${provider.totalCount}',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildGeneralInventoryCard(item),
      ],
    );
  }

  /// Reusable Isolate / Mark Handled Button with Live Counter
  Widget _buildMarkHandledButton(BuildContext context, SkuItem item, SkuProvider provider) {
    final isClearance = provider.isClearanceMode;

    final String buttonTitle;
    if (isClearance) {
      buttonTitle = item.isMarkedFound ? 'ISOLATED / HANDLED' : 'ISOLATE / MARK HANDLED';
    } else {
      buttonTitle = item.isMarkedFound ? 'ISOLATED / MARKED AS FOUND' : 'MARK ITEM AS FOUND';
    }

    final String counterLabel;
    if (isClearance) {
      counterLabel = 'Items Isolated: ${provider.markedCount}';
    } else {
      counterLabel = 'Marked: ${provider.markedCount}';
    }

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        backgroundColor: item.isMarkedFound ? Colors.green.shade100 : Colors.white,
        side: BorderSide(
          color: item.isMarkedFound ? Colors.green.shade700 : (isClearance ? Colors.red.shade400 : Colors.grey.shade400),
          width: 2,
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      icon: _isToggling
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(
              item.isMarkedFound ? Icons.check_box : Icons.check_box_outline_blank,
              color: item.isMarkedFound ? Colors.green.shade800 : Colors.grey.shade800,
              size: 24,
            ),
      label: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              buttonTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: item.isMarkedFound ? Colors.green.shade900 : Colors.grey.shade900,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: item.isMarkedFound ? Colors.green.shade200 : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              counterLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: item.isMarkedFound ? Colors.green.shade900 : Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
      onPressed: _isToggling ? null : _toggleMark,
    );
  }

  Widget _buildDiscountPricingCard(SkuItem item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PROMO / DISCOUNT PRICE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.discountPrice != null
                    ? '\$${item.discountPrice!.toStringAsFixed(2)}'
                    : 'DISCOUNTED',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade900,
                ),
              ),
            ],
          ),
          if (item.originalPrice != null) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'ORIGINAL PRICE',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${item.originalPrice!.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    decoration: TextDecoration.lineThrough,
                    color: Colors.grey,
                  ),
                ),
                if (item.savingsAmount != null && item.savingsAmount! > 0)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Save \$${item.savingsAmount!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGeneralInventoryCard(SkuItem item) {
    final rawData = item.rawData;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.inventory_2, color: Colors.blue.shade800, size: 18),
              const SizedBox(width: 8),
              Text(
                'ITEM DETAILS (${rawData.length} Attributes)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          if (rawData.isEmpty)
            const Text('No additional attributes found in file.', style: TextStyle(color: Colors.grey, fontSize: 13))
          else
            _buildCompactRawDataTable(item),
        ],
      ),
    );
  }

  Widget _buildCompactRawDataTable(SkuItem item) {
    final rawData = item.rawData;

    return Container(
      constraints: const BoxConstraints(maxHeight: 160),
      child: SingleChildScrollView(
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(1.2),
            1: FlexColumnWidth(2.0),
          },
          children: [
            for (final entry in rawData.entries)
              if (entry.value.toString().trim().isNotEmpty)
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3.0),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: Colors.blueGrey.shade800,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3.0),
                      child: Text(
                        entry.value.toString(),
                        style: const TextStyle(fontSize: 12, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoMatchDetails(BuildContext context, SkuProvider provider) {
    final isClearance = provider.isClearanceMode;

    final String titleText;
    final String bodyText;
    final String helperText;

    if (isClearance) {
      titleText = 'Item Not on Clearance List';
      bodyText = 'Barcode "${widget.barcode}" is not part of this 5, 10, 15, 20, 25 SAR clearance sale campaign.';
      helperText = 'Verify product tag or check if this item belongs to regular store inventory or another department.';
    } else {
      titleText = 'Item Not Found';
      bodyText = 'Barcode "${widget.barcode}" was not found in the active spreadsheet file.';
      helperText = 'Verify item tag or check if a new Excel/CSV dataset file needs to be imported.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          Icons.search_off_rounded,
          size: 56,
          color: isClearance ? const Color(0xFFC62828) : Colors.amber.shade800,
        ),
        const SizedBox(height: 12),
        Text(
          titleText,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          bodyText,
          style: const TextStyle(color: Colors.grey, fontSize: 14),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isClearance ? Colors.red.shade50 : Colors.amber.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isClearance ? Colors.red.shade200 : Colors.amber.shade200,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: isClearance ? Colors.red.shade700 : Colors.amber.shade800,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  helperText,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
