import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ismailmagdy/core/constants/app_strings.dart';
import 'package:url_launcher/url_launcher.dart';

/// Supported currencies for the live project cost estimator
enum EstimatorCurrency {
  //
  egp(
    code: "EGP",
    label: "مصري",
    symbol: "ج.م",
    rateFromUsd: 50.0,
    roundStep: 500,
  ),
  //
  usd(
    code: "USD",
    label: "دولار",
    symbol: r"$",
    rateFromUsd: 1.0,
    roundStep: 10,
  ),
  //
  sar(
    code: "SAR",
    label: "ريال",
    symbol: "ر.س",
    rateFromUsd: 3.75,
    roundStep: 50,
  ),
  //
  eur(
    code: "EUR",
    label: "يورو",
    symbol: "€",
    rateFromUsd: 0.92,
    roundStep: 10,
  );

  //
  const EstimatorCurrency({
    required this.code,
    required this.label,
    required this.symbol,
    required this.rateFromUsd,
    required this.roundStep,
  });

  final String code;
  final String label;
  final String symbol;

  /// Conversion multiplier relative to 1 USD (easy to adjust anytime).
  final double rateFromUsd;

  /// Rounding step so displayed prices look clean in each currency.
  final int roundStep;
}

/// Floating trigger button with an animated Arabic callout hint that opens
/// the interactive "Project Estimator / Calculator" modal.
///
/// Place inside a root [Stack] (e.g. bottom-left corner).
class ProjectEstimatorFloating extends StatefulWidget {
  const ProjectEstimatorFloating({
    super.key,
    this.left = 20.0,
    this.bottom = 20.0,
    this.accentColor,
    this.navigatorKey,
  });

  /// Horizontal offset from the left edge of the viewport.
  final double left;

  /// Vertical offset from the bottom edge of the viewport.
  final double bottom;

  /// Optional override color. Defaults to [Theme.of(context).colorScheme.primary].
  final Color? accentColor;

  /// Optional [NavigatorState] key when placed above [Navigator] (e.g. inside `MaterialApp.builder`).
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<ProjectEstimatorFloating> createState() =>
      _ProjectEstimatorFloatingState();
}

class _ProjectEstimatorFloatingState extends State<ProjectEstimatorFloating> {
  bool _showPeriodicHint = true;
  bool _isHovered = false;
  Timer? _hintCycleTimer;

  @override
  void initState() {
    super.initState();
    _scheduleHintCycle(visibleDuration: const Duration(seconds: 4));
  }

  @override
  void dispose() {
    _hintCycleTimer?.cancel();
    super.dispose();
  }

  void _scheduleHintCycle({required Duration visibleDuration}) {
    _hintCycleTimer?.cancel();
    _hintCycleTimer = Timer(visibleDuration, () {
      if (!mounted) return;
      final nextVisible = !_showPeriodicHint;
      setState(() => _showPeriodicHint = nextVisible);
      _scheduleHintCycle(
        visibleDuration: nextVisible
            ? const Duration(seconds: 4)
            : const Duration(seconds: 6),
      );
    });
  }

  void _openEstimatorModal() {
    final targetContext = widget.navigatorKey?.currentContext ?? context;
    showGeneralDialog<void>(
      context: targetContext,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'إغلاق حاسبة المشروع',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _ProjectEstimatorDialog(accentColor: widget.accentColor);
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return FadeTransition(
          opacity: curved,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
                child: child,
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = widget.accentColor ?? theme.colorScheme.primary;
    final hintVisible = _showPeriodicHint || _isHovered;

    return Positioned(
      left: widget.left,
      bottom: widget.bottom,
      child: SafeArea(
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Animated Callout Hint Pill
              IgnorePointer(
                ignoring: !hintVisible,
                child: AnimatedSlide(
                  offset: hintVisible ? Offset.zero : const Offset(0, 0.25),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: hintVisible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 240),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: _openEstimatorModal,
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF132238)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.45),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Text(
                              'احسب فكرة مشروعك في ثواني',
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFFE8F1F2)
                                    : const Color(0xFF1E293B),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Floating Calculator Trigger Button
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: _openEstimatorModal,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(
                            alpha: _isHovered ? 0.5 : 0.35,
                          ),
                          blurRadius: _isHovered ? 22 : 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calculate_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            'احسب مشروعك',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Center Estimator Modal
// =============================================================================

class _ProjectEstimatorDialog extends StatefulWidget {
  const _ProjectEstimatorDialog({this.accentColor});

  final Color? accentColor;

  @override
  State<_ProjectEstimatorDialog> createState() =>
      _ProjectEstimatorDialogState();
}

class _ProjectEstimatorDialogState extends State<_ProjectEstimatorDialog> {
  // Base prices in USD (converted dynamically to the selected currency).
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

  EstimatorCurrency _currency = EstimatorCurrency.egp;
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
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
        textDirection: TextDirection.rtl,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: modalWidth,
            constraints: BoxConstraints(maxHeight: screenSize.height * 0.88),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 36,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 20, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حاسبة تكلفة مشروعك',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Currency Switcher
                        Row(
                          children: [
                            Text(
                              'العملة:',
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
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
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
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
                                          fontWeight: FontWeight.w700,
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
                        _CalculatorDisplayBox(
                          estimatedPrice: estimatedPrice,
                          selectedType: _selectedType,
                          selectedFeatures: _selectedFeatures,
                          selectedTimeline: _selectedTimeline,
                          primaryColor: primary,
                          isDark: isDark,
                        ),

                        const SizedBox(height: 20),

                        // Step 1: Project Type (Single Select)
                        _SectionHeader(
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
                            return _KeypadChip(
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
                        _SectionHeader(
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
                            return _KeypadChip(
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
                        _SectionHeader(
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
                            return _KeypadChip(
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

// =============================================================================
// Digital Calculator Display Box
// =============================================================================

class _CalculatorDisplayBox extends StatelessWidget {
  const _CalculatorDisplayBox({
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: displayBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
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
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${selectedFeatures.length} مميزات',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
                fontWeight: FontWeight.w900,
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
          _DisplayRow(label: 'النوع:', value: selectedType),
          const SizedBox(height: 4),
          _DisplayRow(
            label: 'المميزات:',
            value: selectedFeatures.isEmpty
                ? 'بدون مميزات إضافية'
                : selectedFeatures.join(' • '),
          ),
          const SizedBox(height: 4),
          _DisplayRow(label: 'الموعد:', value: selectedTimeline),
        ],
      ),
    );
  }
}

class _DisplayRow extends StatelessWidget {
  const _DisplayRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, height: 1.45),
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              color: Color(0xFFE2E8F0),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Section Header & Calculator Keypad Chip
// =============================================================================

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.primary,
    required this.textPrimary,
    required this.textSecondary,
  });

  final String number;
  final String title;
  final String subtitle;
  final Color primary;
  final Color textPrimary;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            number,
            style: TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '($subtitle)',
          style: TextStyle(color: textSecondary, fontSize: 11.5),
        ),
      ],
    );
  }
}

class _KeypadChip extends StatelessWidget {
  const _KeypadChip({
    required this.label,
    required this.selected,
    required this.primary,
    required this.surfaceBg,
    required this.textPrimary,
    required this.borderColor,
    required this.onTap,
    this.priceHint,
    this.isMulti = false,
  });

  final String label;
  final String? priceHint;
  final bool selected;
  final bool isMulti;
  final Color primary;
  final Color surfaceBg;
  final Color textPrimary;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? primary.withValues(alpha: 0.16) : surfaceBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? primary : borderColor,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isMulti) ...[
                Icon(
                  selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 16,
                  color: selected
                      ? primary
                      : textPrimary.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? primary : textPrimary,
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (priceHint != null) ...[
                const SizedBox(width: 6),
                Text(
                  '($priceHint)',
                  style: TextStyle(
                    color: selected
                        ? primary.withValues(alpha: 0.85)
                        : textPrimary.withValues(alpha: 0.55),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
// 1088
