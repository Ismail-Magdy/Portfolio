import 'package:flutter/material.dart';
import 'package:ismailmagdy/core/constants/app_strings.dart';
import 'package:ismailmagdy/core/theme/app_colors.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_physics_controller.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/winter_season_helper.dart';

/// Compact snowflake toggle for the navbar, placed next to the logo.
///
/// - Tap: turn snow on or off.
/// - While on, a small clear button ("مسح الثلج") slides out next to it.
///   Long-pressing the snowflake clears the snow too.
///
/// Renders nothing outside winter (see [WinterSeasonHelper]).
class SnowToggleButton extends StatelessWidget {
  const SnowToggleButton({
    super.key,
    this.size = 40,
    this.padding = EdgeInsets.zero,
    this.controller,
  });

  /// Diameter of the snowflake button.
  final double size;

  /// Space around the button, applied only when it is shown, so layouts
  /// do not keep an empty gap outside winter.
  final EdgeInsetsGeometry padding;

  /// Defaults to [SnowPhysicsController.instance].
  final SnowPhysicsController? controller;

  @override
  Widget build(BuildContext context) {
    if (!WinterSeasonHelper.isWinterNow()) return const SizedBox.shrink();
    final c = controller ?? SnowPhysicsController.instance;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 260);

    return Padding(
      padding: padding,
      child: ValueListenableBuilder<bool>(
        valueListenable: c.enabled,
        builder: (context, on, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RoundGlassButton(
              size: size,
              active: on,
              duration: duration,
              tooltip: on ? AppStrings.snowOff : AppStrings.snowOn,
              onTap: c.toggle,
              onLongPress: on ? c.clearSnow : null,
              child: AnimatedRotation(
                turns: on ? 0.5 : 0,
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 600),
                curve: Curves.easeOutBack,
                child: Icon(
                  Icons.ac_unit_rounded,
                  size: size * 0.5,
                  color: on
                      ? Colors.white
                      : AppColors.textDark.withValues(alpha: 0.75),
                ),
              ),
            ),
            AnimatedSize(
              duration: duration,
              curve: Curves.easeOut,
              child: on
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: _RoundGlassButton(
                        size: size * 0.78,
                        active: false,
                        duration: duration,
                        tooltip: AppStrings.snowClear,
                        onTap: c.clearSnow,
                        child: Icon(
                          Icons.cleaning_services_rounded,
                          size: size * 0.36,
                          color: AppColors.textDark.withValues(alpha: 0.8),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular glass button matching the navbar's translucent style.
class _RoundGlassButton extends StatelessWidget {
  const _RoundGlassButton({
    required this.size,
    required this.active,
    required this.duration,
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.onLongPress,
  });

  final double size;
  final bool active;
  final Duration duration;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 350),
      child: Semantics(
        button: true,
        toggled: active,
        label: tooltip,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            onLongPress: onLongPress,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? AppColors.primary.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.05),
                border: Border.all(
                  color: active
                      ? AppColors.primary.withValues(alpha: 0.75)
                      : Colors.white.withValues(alpha: 0.12),
                  width: 1,
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 12,
                        ),
                      ]
                    : const [],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  child,
                  // Active dot indicator.
                  PositionedDirectional(
                    end: size * 0.14,
                    bottom: size * 0.14,
                    child: AnimatedScale(
                      scale: active ? 1 : 0,
                      duration: duration,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryRedesign,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
