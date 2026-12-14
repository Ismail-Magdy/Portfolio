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

class ProjectEstimatorFloating extends StatefulWidget {
  const ProjectEstimatorFloating({
    super.key,
    this.left = 20.0,
    this.bottom = 20.0,
    this.accentColor,
    this.navigatorKey,
  });

  /// Horizontal offset from the left edge of the viewport
  final double left;

  /// Vertical offset from the bottom edge of the viewport
  final double bottom;

  /// Optional override color. Defaults to [Theme.of(context).colorScheme.primary]
  final Color? accentColor;

  /// Optional [NavigatorState] key when placed above [Navigator] (e.g. inside `MaterialApp.builder`)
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
      barrierLabel: "إغلاق حاسبة المشروع",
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
    final isDark = theme.brightness == .dark;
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
            mainAxisSize: .min,
            crossAxisAlignment: .start,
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
                      padding: const .only(bottom: 10),
                      child: GestureDetector(
                        onTap: _openEstimatorModal,
                        child: Directionality(
                          textDirection: .rtl,
                          child: Container(
                            padding: const .symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF132238)
                                  : Colors.white,
                              borderRadius: .circular(999),
                              border: .all(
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
                              "احسب فكرة مشروعك في ثواني",
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFFE8F1F2)
                                    : const Color(0xFF1E293B),
                                fontSize: 12.5,
                                fontWeight: .w600,
                                decoration: .none,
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
                    padding: const .symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: .circular(999),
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
                      mainAxisSize: .min,
                      children: [
                        Icon(
                          Icons.calculate_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Directionality(
                          textDirection: .rtl,
                          child: Text(
                            "احسب مشروعك",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: .w700,
                              decoration: .none,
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
// Digital Calculator Display Box
// =============================================================================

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
