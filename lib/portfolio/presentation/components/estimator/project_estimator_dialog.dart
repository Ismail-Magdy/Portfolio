// Center Estimator Modal
import 'dart:async' show Timer;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ismailmagdy/core/constants/app_strings.dart';
import 'package:ismailmagdy/portfolio/presentation/components/estimator/calculator_display_box.dart';
import 'package:ismailmagdy/portfolio/presentation/components/estimator/keypad_chip.dart';
import 'package:ismailmagdy/portfolio/presentation/components/estimator/project_estimator_floating.dart';
import 'package:ismailmagdy/portfolio/presentation/components/estimator/section_header.dart';
import 'package:url_launcher/url_launcher.dart';

class ProjectEstimatorDialog extends StatefulWidget {
  const ProjectEstimatorDialog({super.key, this.accentColor});

  final Color? accentColor;

  @override
  State<ProjectEstimatorDialog> createState() => _ProjectEstimatorDialogState();
}

class _ProjectEstimatorDialogState extends State<ProjectEstimatorDialog> {
  // Base prices in USD (converted dynamically to the selected currency)
  static const Map<String, double> _projectTypePricesUsd = {
    'تطبيق موبايل (أندرويد وآيفون)': 450,
    'موقع إلكتروني أو متجر': 300,
    'تطوير وتعديل شغل موجود': 150,
    'لوحة تحكم وإدارة': 250,
  };

  static const Map<String, double> _featurePricesUsd = {
    'تصميم عصري يخطف العين': 80,
    'دفع إلكتروني أونلاين': 90,
    'إشعارات وتنبيهات للعملاء': 60,
    'ربط خرائط أو تتبع': 100,
    'سرعة وأداء عالي': 70,
  };

  static const Map<String, double> _timelineMultipliers = {
    'مستعجل وعايز أبدأ فوراً': 1.15,
    'خلال أسبوعين لشهر': 1.0,
    'لسه بدرس الفكرة': 1.0,
  };

  EstimatorCurrency _currency = .egp;
  String _selectedType = _projectTypePricesUsd.keys.first;
  final Set<String> _selectedFeatures = {'تصميم عصري يخطف العين'};
  String _selectedTimeline = _timelineMultipliers.keys.elementAt(1);

  bool _copiedRecently = false;
  Timer? _copyFeedbackTimer;

  @override
  void dispose() {
    _copyFeedbackTimer?.cancel();
    super.dispose();
  }

  /// Calculates the total project cost in USD before currency conversion.
  double _calculateTotalUsd() {
    final base = _projectTypePricesUsd[_selectedType] ?? 0;
    final featuresSum = _selectedFeatures.fold<double>(
      0,
      (sum, f) => sum + (_featurePricesUsd[f] ?? 0),
    );
    final multiplier = _timelineMultipliers[_selectedTimeline] ?? 1.0;
    return (base + featuresSum) * multiplier;
  }

  /// Converts a USD amount to the active currency and rounds to clean steps.
  int _convertAndRound(double usdAmount) {
    final raw = usdAmount * _currency.rateFromUsd;
    final step = _currency.roundStep;
    return ((raw / step).round() * step).clamp(step, 99999999);
  }

  String _formatNumber(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      if (i > 0 && fromEnd % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  String _formattedTotalPrice() {
    final amount = _convertAndRound(_calculateTotalUsd());
    return '${_formatNumber(amount)} ${_currency.symbol}';
  }

  String _formattedOptionDelta(double usdAmount) {
    final amount = _convertAndRound(usdAmount);
    return '+${_formatNumber(amount)} ${_currency.symbol}';
  }

  String _buildFormattedMessage() {
    final featuresText = _selectedFeatures.isEmpty
        ? 'بدون مميزات إضافية حالياً'
        : _selectedFeatures.join('، ');

    return 'أهلاً يا بشمهندس، كنت بتصفح البورتفوليو وحسبت تكلفة مشروعي:\n'
        '- النوع: $_selectedType\n'
        '- المميزات: $featuresText\n'
        '- الموعد: $_selectedTimeline\n'
        '- التكلفة التقديرية: ${_formattedTotalPrice()} (${_currency.code})\n'
        'حابب نتكلم في التفاصيل!';
  }

  Future<void> _copySummary() async {
    await Clipboard.setData(ClipboardData(text: _buildFormattedMessage()));
    if (!mounted) return;
    setState(() => _copiedRecently = true);
    _copyFeedbackTimer?.cancel();
    _copyFeedbackTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedRecently = false);
    });
  }

  Future<void> _sendToWhatsApp() async {
    final message = _buildFormattedMessage();
    await Clipboard.setData(ClipboardData(text: message));

    final cleanNumber = AppStrings.whatsAppNumber.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final uri = Uri.parse(
      'https://wa.me/$cleanNumber?text=${Uri.encodeComponent(message)}',
    );
    await launchUrl(uri, mode: .externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = widget.accentColor ?? theme.colorScheme.primary;
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;
    final modalWidth = isMobile
        ? screenSize.width * 0.92
        : math.min(500.0, screenSize.width * 0.9);

    final cardBg = isDark ? const Color(0xFF0D1B2A) : const Color(0xFFFDFBF7);
    final surfaceBg = isDark
        ? const Color(0xFF15263B)
        : const Color(0xFFF1ECE1);
    final textPrimary = isDark
        ? const Color(0xFFE8F1F2)
        : const Color(0xFF1E293B);
    final textSecondary = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : Colors.black.withValues(alpha: 0.08);

    final estimatedPrice = _formattedTotalPrice();

    return Center(
      child: Directionality(
        textDirection: .rtl,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: modalWidth,
            constraints: BoxConstraints(maxHeight: screenSize.height * 0.88),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: .circular(24),
              border: .all(color: borderColor, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 36,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: .min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 20, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const .all(8),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.14),
                          borderRadius: .circular(12),
                        ),
                        child: Icon(
                          Icons.calculate_rounded,
                          color: primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: .start,
                          children: [
                            Text(
                              'حاسبة تكلفة مشروعك',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 16.5,
                                fontWeight: .w800,
                              ),
                            ),
                            Text(
                              'اختار التفاصيل واحسب التكلفة التقديرية فوراً',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'إغلاق',
                        icon: Icon(Icons.close_rounded, color: textSecondary),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, color: borderColor),

                // Scrollable Body
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        // Currency Switcher
                        Row(
                          children: [
                            Text(
                              'العملة:',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12.5,
                                fontWeight: .w700,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: EstimatorCurrency.values.map((curr) {
                                  final selected = _currency == curr;
                                  return GestureDetector(
                                    onTap: () =>
                                        setState(() => _currency = curr),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected ? primary : surfaceBg,
                                        borderRadius: .circular(999),
                                        border: .all(
                                          color: selected
                                              ? primary
                                              : borderColor,
                                        ),
                                      ),
                                      child: Text(
                                        '${curr.label} (${curr.symbol})',
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : textPrimary,
                                          fontSize: 11.5,
                                          fontWeight: .w700,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Top Calculator Digital Display Box
                        CalculatorDisplayBox(
                          estimatedPrice: estimatedPrice,
                          selectedType: _selectedType,
                          selectedFeatures: _selectedFeatures,
                          selectedTimeline: _selectedTimeline,
                          primaryColor: primary,
                          isDark: isDark,
                        ),

                        const SizedBox(height: 20),

                        // Step 1: Project Type (Single Select)
                        SectionHeader(
                          number: '1',
                          title: 'نوع الشغل',
                          subtitle: 'اختار نوع واحد',
                          primary: primary,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _projectTypePricesUsd.entries.map((entry) {
                            final selected = _selectedType == entry.key;
                            final priceTag =
                                '${_formatNumber(_convertAndRound(entry.value))} ${_currency.symbol}';
                            return KeypadChip(
                              label: entry.key,
                              priceHint: priceTag,
                              selected: selected,
                              primary: primary,
                              surfaceBg: surfaceBg,
                              textPrimary: textPrimary,
                              borderColor: borderColor,
                              onTap: () =>
                                  setState(() => _selectedType = entry.key),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 20),

                        // Step 2: Features (Multi-Select)
                        SectionHeader(
                          number: '2',
                          title: 'مميزات تهمك',
                          subtitle: 'تقدر تختار أكتر من ميزة',
                          primary: primary,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _featurePricesUsd.entries.map((entry) {
                            final selected = _selectedFeatures.contains(
                              entry.key,
                            );
                            return KeypadChip(
                              label: entry.key,
                              priceHint: _formattedOptionDelta(entry.value),
                              selected: selected,
                              isMulti: true,
                              primary: primary,
                              surfaceBg: surfaceBg,
                              textPrimary: textPrimary,
                              borderColor: borderColor,
                              onTap: () {
                                setState(() {
                                  if (selected) {
                                    _selectedFeatures.remove(entry.key);
                                  } else {
                                    _selectedFeatures.add(entry.key);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 20),

                        // Step 3: Timeline (Single Select)
                        SectionHeader(
                          number: '3',
                          title: 'موعد البدء المتوقع',
                          subtitle: 'اختار الموعد المناسب ليك',
                          primary: primary,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _timelineMultipliers.entries.map((entry) {
                            final selected = _selectedTimeline == entry.key;
                            final hint = entry.value > 1.0
                                ? '+15% أولوية'
                                : null;
                            return KeypadChip(
                              label: entry.key,
                              priceHint: hint,
                              selected: selected,
                              primary: primary,
                              surfaceBg: surfaceBg,
                              textPrimary: textPrimary,
                              borderColor: borderColor,
                              onTap: () =>
                                  setState(() => _selectedTimeline = entry.key),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),

                Divider(height: 1, color: borderColor),

                // Bottom Action Bar
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _sendToWhatsApp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.chat_rounded, size: 19),
                          label: const Text(
                            'ابعت التفاصيل على واتساب',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: _copySummary,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _copiedRecently
                              ? primary
                              : textPrimary,
                          side: BorderSide(
                            color: _copiedRecently ? primary : borderColor,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(
                          _copiedRecently
                              ? Icons.check_rounded
                              : Icons.copy_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _copiedRecently ? 'تم النسخ' : 'نسخ الملخص',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
