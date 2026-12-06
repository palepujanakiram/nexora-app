import 'package:material_ui/material_ui.dart';

/// Recommendations screen colors from the Srisarni design system (DESIGN.md).
class RecommendationStyle {
  const RecommendationStyle._({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.border,
    required this.text,
    required this.secondary,
    required this.tertiary,
    required this.primary,
    required this.onFill,
    required this.positive,
    required this.positiveTint,
    required this.negative,
    required this.negativeTint,
    required this.warning,
    required this.warningTint,
    required this.muted,
  });

  factory RecommendationStyle.of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = RecommendationStyle._(
    isDark: false,
    canvas: Color(0xFFF5F7FA),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFE3E8EF),
    text: Color(0xFF0B1220),
    secondary: Color(0xFF5B6675),
    tertiary: Color(0xFF667085),
    primary: Color(0xFF0E2A47),
    onFill: Color(0xFFFFFFFF),
    positive: Color(0xFF0B7D57),
    positiveTint: Color(0xFFE7F5F0),
    negative: Color(0xFFC23D41),
    negativeTint: Color(0xFFFDECEC),
    warning: Color(0xFFA85C05),
    warningTint: Color(0xFFFEF3E2),
    muted: Color(0xFFEEF1F6),
  );

  static const dark = RecommendationStyle._(
    isDark: true,
    canvas: Color(0xFF071227),
    surface: Color(0xFF0E1B2E),
    border: Color(0xFF1B2A41),
    text: Color(0xFFF2F5F9),
    secondary: Color(0xFF9AA6B8),
    tertiary: Color(0xFF7C8798),
    primary: Color(0xFF335CFF),
    onFill: Color(0xFFFFFFFF),
    positive: Color(0xFF0B7D57),
    positiveTint: Color(0xFF12382C),
    negative: Color(0xFFC23D41),
    negativeTint: Color(0xFF3A1C1E),
    warning: Color(0xFFA85C05),
    warningTint: Color(0xFF3A2A12),
    muted: Color(0xFF16243A),
  );

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color border;
  final Color text;
  final Color secondary;
  final Color tertiary;
  final Color primary;
  final Color onFill;
  final Color positive;
  final Color positiveTint;
  final Color negative;
  final Color negativeTint;
  final Color warning;
  final Color warningTint;
  final Color muted;

  List<BoxShadow> get cardShadow {
    if (isDark) {
      return const [];
    }
    return const [
      BoxShadow(color: Color(0x0F0B1220), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x0F0B1220), blurRadius: 20, offset: Offset(0, 6)),
    ];
  }
}
