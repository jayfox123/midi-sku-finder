import 'package:flutter/material.dart';
import '../models/activity_mode.dart';

class ActivityModeSelector extends StatelessWidget {
  final ActivityMode currentMode;
  final ValueChanged<ActivityMode> onModeChanged;
  final bool isDarkBackground;

  const ActivityModeSelector({
    super.key,
    required this.currentMode,
    required this.onModeChanged,
    this.isDarkBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: isDarkBackground ? Colors.black.withOpacity(0.65) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkBackground ? Colors.white24 : Colors.grey.shade300,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _buildSegment(
            context,
            mode: ActivityMode.discount,
            title: 'Discount Mode',
            icon: Icons.local_offer_outlined,
            activeColor: Colors.teal.shade700,
          ),
          const SizedBox(width: 4),
          _buildSegment(
            context,
            mode: ActivityMode.clearance,
            title: 'Clearance Mode',
            icon: Icons.sell,
            activeColor: const Color(0xFFE53935), // Vibrant Clearance Red
            badgeText: 'SAR',
          ),
          const SizedBox(width: 4),
          _buildSegment(
            context,
            mode: ActivityMode.general,
            title: 'General Check',
            icon: Icons.fact_check_outlined,
            activeColor: Colors.blue.shade700,
          ),
        ],
      ),
    );
  }

  Widget _buildSegment(
    BuildContext context, {
    required ActivityMode mode,
    required String title,
    required IconData icon,
    required Color activeColor,
    String? badgeText,
  }) {
    final isSelected = currentMode == mode;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onModeChanged(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: isSelected ? activeColor : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: activeColor.withOpacity(0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected
                      ? Colors.white
                      : (isDarkBackground ? Colors.white70 : Colors.grey.shade700),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : (isDarkBackground ? Colors.white70 : Colors.grey.shade700),
                    ),
                  ),
                ),
                if (badgeText != null) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white24 : (isDarkBackground ? Colors.white12 : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: isSelected ? Colors.white : (isDarkBackground ? Colors.white70 : Colors.grey.shade800),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
