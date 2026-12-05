import 'package:material_ui/material_ui.dart';

/// Auth screens' look, matching the Srisarni Stocks design system (DESIGN.md).
/// Light mode uses a navy hero and a white sheet; dark mode uses the dark tokens.
class LoginStyle {
  const LoginStyle._({
    required this.page,
    required this.hero,
    required this.field,
    required this.border,
    required this.focusedBorder,
    required this.text,
    required this.muted,
    required this.link,
    required this.button,
    required this.onButton,
    required this.error,
    required this.onHero,
  });

  factory LoginStyle.of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  /// Stitch light tokens (navy hero, white form). Auth screens use this even in OS dark mode.
  static const light = LoginStyle._(
    page: Color(0xFFF5F7FA),
    hero: Color(0xFF0E2A47),
    field: Color(0xFFFFFFFF),
    border: Color(0xFFE3E8EF),
    focusedBorder: Color(0xFF335CFF),
    text: Color(0xFF0B1220),
    muted: Color(0xFF5B6675),
    link: Color(0xFF335CFF),
    button: Color(0xFF0E2A47),
    onButton: Color(0xFFFFFFFF),
    error: Color(0xFFC23D41),
    onHero: Color(0xFFFFFFFF),
  );

  static const dark = LoginStyle._(
    page: Color(0xFF071227),
    hero: Color(0xFF071227),
    field: Color(0xFF0E1B2E),
    border: Color(0xFF1B2A41),
    focusedBorder: Color(0xFF335CFF),
    text: Color(0xFFF2F5F9),
    muted: Color(0xFF9AA6B8),
    link: Color(0xFF335CFF),
    button: Color(0xFF335CFF),
    onButton: Color(0xFFFFFFFF),
    error: Color(0xFFFF8A80),
    onHero: Color(0xFFF2F5F9),
  );

  /// Page / sheet canvas.
  final Color page;

  /// Dark branding plane behind the welcome sheet.
  final Color hero;
  final Color field;
  final Color border;
  final Color focusedBorder;
  final Color text;
  final Color muted;
  final Color link;
  final Color button;
  final Color onButton;
  final Color error;
  final Color onHero;

  /// Buttons and text inputs: 14px (control).
  static const radius = BorderRadius.all(Radius.circular(14));

  /// OTP digit boxes: 12px (md).
  static const otpRadius = BorderRadius.all(Radius.circular(12));

  /// Welcome sheet top corners: 28px (sheet).
  static const sheetRadius = BorderRadius.vertical(top: Radius.circular(28));

  TextStyle get _base => const TextStyle();

  TextStyle get brandWordmark =>
      _base.copyWith(fontSize: 24, fontWeight: FontWeight.w700, height: 28 / 24, letterSpacing: -0.5, color: onHero);
  TextStyle get brandSubmark =>
      _base.copyWith(fontSize: 11, fontWeight: FontWeight.w500, height: 14 / 11, letterSpacing: 2.5, color: onHero.withValues(alpha: 0.72));
  TextStyle get heroHeadline =>
      _base.copyWith(fontSize: 22, fontWeight: FontWeight.w700, height: 28 / 22, letterSpacing: -0.25, color: onHero);
  TextStyle get title => _base.copyWith(fontSize: 22, fontWeight: FontWeight.w700, height: 28 / 22, letterSpacing: -0.25, color: text);
  TextStyle get body => _base.copyWith(fontSize: 14, height: 20 / 14, color: muted);
  TextStyle get label => _base.copyWith(fontSize: 13, fontWeight: FontWeight.w500, height: 18 / 13, color: muted);
  TextStyle get input => _base.copyWith(fontSize: 14, height: 20 / 14, color: text, fontFeatures: const [FontFeature.tabularFigures()]);
  TextStyle get hint => _base.copyWith(fontSize: 14, height: 20 / 14, color: muted.withValues(alpha: 0.8));
  TextStyle get linkText => _base.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: link);
  TextStyle get buttonText => _base.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: onButton);
  TextStyle get errorText => _base.copyWith(fontSize: 14, height: 1.4, color: error);
  TextStyle get caption => _base.copyWith(fontSize: 12, height: 16 / 12, color: muted);
  TextStyle get otpDigit =>
      _base.copyWith(fontSize: 18, fontWeight: FontWeight.w600, height: 24 / 18, color: text, fontFeatures: const [FontFeature.tabularFigures()]);

  /// A rounded field box, highlighted when [focused].
  BoxDecoration box({bool focused = false, bool hasError = false, BorderRadius? borderRadius}) => BoxDecoration(
        color: field,
        borderRadius: borderRadius ?? radius,
        border: Border.all(
          color: hasError ? error : (focused ? focusedBorder : border),
          width: focused || hasError ? 2 : 1,
        ),
      );

  InputDecoration fieldDecoration({String? hint}) => InputDecoration(
        hintText: hint,
        hintStyle: this.hint,
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        errorStyle: errorText,
        errorMaxLines: 2,
        enabledBorder: _outline(border, 1),
        focusedBorder: _outline(focusedBorder, 2),
        errorBorder: _outline(error, 1),
        focusedErrorBorder: _outline(error, 2),
      );

  OutlineInputBorder _outline(Color color, double width) =>
      OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: color, width: width));

  ButtonStyle get primaryButton => FilledButton.styleFrom(
        backgroundColor: button,
        foregroundColor: onButton,
        disabledBackgroundColor: const Color(0xFFEEF1F6),
        disabledForegroundColor: const Color(0xFF667085),
        minimumSize: const Size.fromHeight(52),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: buttonText,
      );
}
