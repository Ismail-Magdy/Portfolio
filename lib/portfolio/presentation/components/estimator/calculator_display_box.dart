import 'package:flutter/material.dart';
import 'package:ismailmagdy/portfolio/presentation/components/estimator/display_row.dart';

class CalculatorDisplayBox extends StatelessWidget {
  const CalculatorDisplayBox({
    super.key,
    required this.estimatedPrice,
    required this.selectedType,
    required this.selectedFeatures,
    required this.selectedTimeline,
    required this.primaryColor,
    required this.isDark,
  });

  final String estimatedPrice;
  final String selectedType;
  final Set<String> selectedFeatures;
  final String selectedTimeline;
  final Color primaryColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final displayBg = isDark
        ? const Color(0xFF07111D)
        : const Color(0xFF0F172A);

    return Container(
      width: double.infinity,
      padding: const .all(16),
      decoration: BoxDecoration(
        color: displayBg,
        borderRadius: .circular(16),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: .circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF22C55E).withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'التكلفة التقديرية لمشروعك',
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 12,
                  fontWeight: .w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const .symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.16),
                  borderRadius: .circular(999),
                ),
                child: Text(
                  '${selectedFeatures.length} مميزات',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 11,
                    fontWeight: .w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              estimatedPrice,
              key: ValueKey(estimatedPrice),
              style: const TextStyle(
                color: Color(0xFFF8FAFC),
                fontSize: 26,
                fontWeight: .w900,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'تقدير مبدئي قابل للتعديل حسب تفاصيل المشروع النهائية',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          const SizedBox(height: 10),
          DisplayRow(label: 'النوع:', value: selectedType),
          const SizedBox(height: 4),
          DisplayRow(
            label: 'المميزات:',
            value: selectedFeatures.isEmpty
                ? 'بدون مميزات إضافية'
                : selectedFeatures.join(' • '),
          ),
          const SizedBox(height: 4),
          DisplayRow(label: 'الموعد:', value: selectedTimeline),
        ],
      ),
    );
  }
}
