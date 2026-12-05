import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../common/di/injector.dart';
import '../../../common/domain/entities/server_session.dart';
import '../../../common/presentation/auth/auth_widgets.dart';
import '../../../common/presentation/auth/login_style.dart';
import '../../../common/presentation/layout/breakpoints.dart';
import '../../signup/view/sign_up_view.dart';
import '../model/login_state.dart';
import '../usecase/send_code_usecase.dart';
import '../viewmodel/login_viewmodel.dart';

/// The first screen: everything else needs a signed-in nexora-backend server.
/// Sign-in is a mobile number, then the one-time code texted to it.
///
/// Narrow layouts use the mobile bottom-sheet welcome. Wide layouts (web /
/// tablet) use the Stitch split pane: navy brand rail + white form surface.
class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (_) => LoginViewModel(sl(), sl(), sl()),
        child: const _LoginBody(),
      );
}

class _LoginBody extends StatefulWidget {
  const _LoginBody();

  @override
  State<_LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<_LoginBody> {
  final _phoneForm = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  final _code = TextEditingController();
  final _url = TextEditingController(text: ServerSession.defaultUrl);

  /// After a failed Send, fields re-check as the user fixes them, so a stale
  /// error doesn't stay on a corrected number.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    for (final c in [_mobile, _code, _url]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _validateMobile(String? v) => SendCodeUseCase.problemWith(v ?? '');

  static String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _sendCode(LoginViewModel vm) async {
    if (!_phoneForm.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    if (await vm.sendCode(url: _url.text, mobile: _mobile.text)) _code.clear();
  }

  Future<void> _resend(LoginViewModel vm) async {
    if (await vm.resend()) _code.clear();
  }

  // On success the app swaps this screen for home; nothing to do here.
  Future<void> _verify(LoginViewModel vm) => vm.verify(_code.text);

  /// Opens sign-up on the same server. It comes back with the number when
  /// that number already has an account, ready to sign in.
  Future<void> _createAccount() async {
    final mobile = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => SignUpView(url: _url.text)),
    );
    if (mobile != null && mobile.isNotEmpty) _mobile.text = mobile;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final state = vm.state;
    // Auth screens follow the Stitch light system even when the OS is dark:
    // navy brand rail + white form (web) / white sheet (mobile).
    const style = LoginStyle.light;
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;

    return Scaffold(
      backgroundColor: wide ? style.page : (state.enteringCode ? style.page : style.hero),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: wide
              ? _wideBody(vm, state, style)
              : (state.enteringCode ? _codeBody(vm, state, style) : _mobileWelcome(vm, state, style)),
        ),
      ),
    );
  }

  /// Stitch web / tablet: navy left rail + white form column.
  Widget _wideBody(LoginViewModel vm, LoginState state, LoginStyle style) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _brandRail(style)),
          Expanded(
            child: Material(
              color: style.field,
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: state.enteringCode
                        ? CodeStep(
                            style: style,
                            controller: _code,
                            sentTo: state.sentTo!,
                            busy: state.busy,
                            resendIn: state.resendIn,
                            error: state.error,
                            onBack: vm.changeNumber,
                            onResend: () => _resend(vm),
                            onVerify: () => _verify(vm),
                          )
                        : _phoneStep(vm, state, style, showSecureEyebrow: true),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

  Widget _brandRail(LoginStyle style) => ColoredBox(
        color: style.hero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 40, 40, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrandLockup(style: style),
              const Spacer(),
              Text('Discover smarter stock market opportunities.', style: style.heroHeadline.copyWith(fontSize: 28, height: 34 / 28)),
              const SizedBox(height: 28),
              for (final line in const [
                'Curated F&O Options research ideas',
                'Connect your Upstox broker in 2 minutes',
                'NSE, NFO, and BSE coverage in IST',
              ]) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, color: style.onHero.withValues(alpha: 0.9), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(line, style: style.body.copyWith(color: style.onHero.withValues(alpha: 0.88))),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
      );

  Widget _mobileWelcome(LoginViewModel vm, LoginState state, LoginStyle style) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandLockup(style: style),
                  const Spacer(),
                  Text('Discover smarter stock market opportunities.', style: style.heroHeadline),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          Flexible(
            flex: 0,
            child: Material(
              color: style.page,
              borderRadius: LoginStyle.sheetRadius,
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: _phoneStep(vm, state, style),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

  Widget _codeBody(LoginViewModel vm, LoginState state, LoginStyle style) => Center(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: CodeStep(
              style: style,
              controller: _code,
              sentTo: state.sentTo!,
              busy: state.busy,
              resendIn: state.resendIn,
              error: state.error,
              onBack: vm.changeNumber,
              onResend: () => _resend(vm),
              onVerify: () => _verify(vm),
            ),
          ),
        ),
      );

  Widget _phoneStep(
    LoginViewModel vm,
    LoginState state,
    LoginStyle style, {
    bool showSecureEyebrow = false,
  }) =>
      Form(
        key: _phoneForm,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showSecureEyebrow) ...[
              Text(
                'Secure OTP Sign In',
                style: style.label.copyWith(color: style.link, fontWeight: FontWeight.w600, letterSpacing: 0.2),
              ),
              const SizedBox(height: 12),
            ],
            Text('Welcome to Srisarni Stocks', style: style.title),
            const SizedBox(height: 8),
            Text(
              'Sign in with your mobile number to view recommendations and manage your broker.',
              style: style.body,
            ),
            if (state.notice != null) ...[
              const SizedBox(height: 16),
              Text(state.notice!, style: style.body.copyWith(color: style.link, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 24),
            Text('Mobile number', style: style.label),
            const SizedBox(height: 8),
            MobileNumberField(
              controller: _mobile,
              style: style,
              onSubmitted: (_) => _sendCode(vm),
              validator: _validateMobile,
            ),
            const SizedBox(height: 8),
            Text("We'll send you a one-time password.", style: style.caption),
            ...authError(state.error, style),
            const SizedBox(height: 24),
            AuthButton('Continue', style: style, busy: state.busy, onPressed: () => _sendCode(vm)),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                style: style.caption,
                children: [
                  const TextSpan(text: 'By continuing you agree to our '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: AuthLink('Terms & Conditions', style: style, onTap: () {}),
                  ),
                  const TextSpan(text: ' and '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: AuthLink('Privacy Policy', style: style, onTap: () {}),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('New to Srisarni Stocks? ', style: style.body),
                AuthLink('Create an account', style: style, onTap: state.busy ? null : _createAccount),
              ],
            ),
            const SizedBox(height: 8),
            _serverTile(style),
            const SizedBox(height: 8),
            Text(
              'Illustrative sample data. Investments are subject to market risks. Not investment advice.',
              style: style.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

  /// Where the app signs in. Collapsed: most people never change it.
  Widget _serverTile(LoginStyle style) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          iconColor: style.muted,
          collapsedIconColor: style.muted,
          title: Text('Server', style: style.label),
          subtitle: ValueListenableBuilder(
            valueListenable: _url,
            builder: (_, value, _) => Text(
              value.text.trim(),
              overflow: TextOverflow.ellipsis,
              style: style.label.copyWith(fontSize: 12),
            ),
          ),
          children: [
            TextFormField(
              controller: _url,
              style: style.input.copyWith(fontSize: 15),
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: style.fieldDecoration().copyWith(
                    labelText: 'Server address',
                    helperText: 'Change only if you run your own nexora-backend.',
                    suffixIcon: IconButton(
                      tooltip: 'Use the default server',
                      icon: const Icon(Icons.restart_alt),
                      onPressed: () => _url.text = ServerSession.defaultUrl,
                    ),
                  ),
              validator: _required,
            ),
          ],
        ),
      );
}
