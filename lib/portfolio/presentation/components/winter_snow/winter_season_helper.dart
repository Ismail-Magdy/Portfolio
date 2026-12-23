/// Seasonal gate for the interactive winter snow feature.
///
/// Winter here means the Northern Hemisphere astronomical winter:
/// December 21 through March 20, inclusive.
class WinterSeasonHelper {
  WinterSeasonHelper._();

  /// Turns the snow feature on outside winter, for testing.
  ///
  /// Defaults to `false`. Either flip it in code (for example in `main()`):
  /// ```dart
  /// WinterSeasonHelper.forceEnableForDebug = true;
  /// ```
  /// or pass `--dart-define=FORCE_WINTER_SNOW=true` to `flutter run` / `flutter build web`.
  static bool forceEnableForDebug = const bool.fromEnvironment(
    'FORCE_WINTER_SNOW',
  );

  /// Returns `true` when [date] falls between Dec 21 and Mar 20, inclusive,
  /// or when [forceEnableForDebug] is set (globally or through the parameter).
  static bool isWinter(DateTime date, {bool? forceEnableForDebug}) {
    if (forceEnableForDebug ?? WinterSeasonHelper.forceEnableForDebug) {
      return true;
    }
    final month = date.month;
    final day = date.day;
    if (month == DateTime.december) return day >= 21;
    if (month == DateTime.january || month == DateTime.february) return true;
    if (month == DateTime.march) return day <= 20;
    return false;
  }

  /// Shorthand for [isWinter] with the current local date.
  static bool isWinterNow() => isWinter(DateTime.now());
}
