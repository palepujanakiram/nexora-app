import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'code_boxes.dart';
import 'login_style.dart';

/// Accent text that acts as a button; greyed out when [onTap] is null.
class AuthLink extends StatelessWidget {
  const AuthLink(this.text, {super.key, required this.style, required this.onTap});

  final String text;
  final LoginStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            text,
            style: style.linkText.copyWith(color: onTap == null ? style.muted.withValues(alpha: 0.6) : null),
          ),
        ),
      );
}

/// The full-width primary button; a spinner and disabled while [busy].
class AuthButton extends StatelessWidget {
  const AuthButton(this.label, {super.key, required this.style, required this.busy, required this.onPressed});

  final String label;
  final LoginStyle style;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        style: style.primaryButton,
        child: busy
            ? SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: style.onButton),
              )
            : Text(label),
      );
}

/// The error under a step, with the space above it; nothing when [error] is null.
List<Widget> authError(String? error, LoginStyle style) => [
      if (error != null) ...[
        const SizedBox(height: 14),
        Text(error, style: style.errorText),
      ],
    ];

/// Logo tile plus stacked "Srisarni" / "STOCKS" wordmark, for the hero plane.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, required this.style, this.compact = false});

  final LoginStyle style;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tile = 40.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: tile,
          height: tile,
          decoration: BoxDecoration(
            color: const Color(0xFF071227),
            borderRadius: BorderRadius.circular(compact ? 10 : 12),
            border: Border.all(color: style.onHero.withValues(alpha: 0.12)),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.bar_chart_rounded, color: style.onHero, size: 22),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Srisarni', style: style.brandWordmark),
            Text('STOCKS', style: style.brandSubmark),
          ],
        ),
      ],
    );
  }
}

/// `+91` prefix and the 10-digit number in one control (Stitch tel field).
class MobileNumberField extends StatefulWidget {
  const MobileNumberField({
    super.key,
    required this.controller,
    required this.style,
    required this.validator,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final LoginStyle style;
  final FormFieldValidator<String> validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<MobileNumberField> createState() => _MobileNumberFieldState();
}

class _MobileNumberFieldState extends State<MobileNumberField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    return FormField<String>(
      validator: (_) => widget.validator(widget.controller.text),
      builder: (state) {
        // Re-validate when digits change so errors clear as the user types.
        void onChanged(String v) {
          state.didChange(v);
          state.validate();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: style.box(focused: _focus.hasFocus, hasError: state.hasError),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Text('+91', style: style.input.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: style.border,
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('mobile'),
                      controller: widget.controller,
                      focusNode: _focus,
                      style: style.input,
                      cursorColor: style.focusedBorder,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      textInputAction: widget.textInputAction,
                      onChanged: onChanged,
                      onSubmitted: widget.onSubmitted,
                      decoration: InputDecoration(
                        hintText: '98765 43210',
                        hintStyle: style.hint,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (state.hasError) ...[
              const SizedBox(height: 8),
              Text(state.errorText!, style: style.errorText),
            ],
          ],
        );
      },
    );
  }
}

/// The step after a code is texted: six boxes, a resend countdown and Verify.
/// Shared by sign-in and sign-up.
class CodeStep extends StatelessWidget {
  const CodeStep({
    super.key,
    required this.style,
    required this.controller,
    required this.sentTo,
    required this.busy,
    required this.resendIn,
    required this.error,
    required this.onBack,
    required this.onResend,
    required this.onVerify,
    this.errorAction,
  });

  final LoginStyle style;
  final TextEditingController controller;

  /// The number the code went to, e.g. `+91 98765 43210`.
  final String sentTo;
  final bool busy;

  /// Seconds until another code can be requested.
  final int resendIn;
  final String? error;

  /// Back to the step before, e.g. to fix the number.
  final VoidCallback onBack;
  final VoidCallback onResend;
  final VoidCallback onVerify;

  /// Shown under [error], e.g. a link to sign in instead.
  final Widget? errorAction;

  /// `28` → `00:28`.
  static String clock(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Back to login',
              onPressed: busy ? null : onBack,
              icon: Icon(Icons.arrow_back, color: style.text),
            ),
          ),
          const SizedBox(height: 8),
          Text('Verify your mobile number', style: style.title),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: style.body,
              children: [
                TextSpan(text: 'We sent a 6-digit code to $sentTo. '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: AuthLink('Change', style: style, onTap: busy ? null : onBack),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text('Enter 6-digit OTP', style: style.label),
          const SizedBox(height: 10),
          CodeBoxes(
            fieldKey: const Key('code'),
            controller: controller,
            style: style,
            // A full code is checked straight away, e.g. when iOS fills it in from the SMS.
            onChanged: (v) {
              if (v.length == 6) onVerify();
            },
            onSubmitted: (_) => onVerify(),
          ),
          const SizedBox(height: 12),
          Text(
            resendIn > 0 ? 'Resend code in ${clock(resendIn)}' : "Didn't get it?",
            style: style.caption,
          ),
          ...authError(error, style),
          if (error != null && errorAction != null)
            Align(alignment: Alignment.centerLeft, child: errorAction),
          const SizedBox(height: 24),
          AuthButton('Verify & Continue', style: style, busy: busy, onPressed: onVerify),
          const SizedBox(height: 16),
          Center(
            child: AuthLink('Resend OTP', style: style, onTap: busy || resendIn > 0 ? null : onResend),
          ),
        ],
      );
}
