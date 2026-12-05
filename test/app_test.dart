import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/app.dart';
import 'package:nexora_app/common/di/injector.dart';
import 'package:nexora_app/common/domain/entities/app_settings.dart';
import 'package:nexora_app/common/domain/repositories/settings_repository.dart';
import 'package:nexora_app/common/presentation/theme/app_theme.dart';
import 'package:nexora_app/screens/home/view/home_view.dart';
import 'package:nexora_app/screens/login/view/login_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({'app_settings_v1': '{"themeColor":"purple"}'});
    FlutterSecureStorage.setMockInitialValues({});
    await configureDependencies();
  });

  tearDown(() => sl.reset());

  /// Phone-sized surface so home uses bottom tabs (wide surfaces use a rail).
  void useMobileSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  MaterialApp app(WidgetTester tester) => tester.widget<MaterialApp>(find.byType(MaterialApp));

  testWidgets('starts with the saved theme colour and, signed out, the login screen', (tester) async {
    useMobileSurface(tester);
    await tester.pumpWidget(const NexoraApp());
    await tester.pump();

    final a = app(tester);
    expect(a.title, 'Srisarani Stocks');
    expect(a.debugShowCheckedModeBanner, isFalse);
    expect(a.theme!.colorScheme, AppTheme.light(ThemeColor.purple).colorScheme);
    expect(a.darkTheme!.colorScheme, AppTheme.dark(ThemeColor.purple).colorScheme);
    expect(a.darkTheme!.brightness, Brightness.dark);
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
  });

  testWidgets('a saved session opens home; a session the server rejects goes back to login', (tester) async {
    useMobileSurface(tester);
    await sl.reset();
    FlutterSecureStorage.setMockInitialValues({
      'server_session_v3': '{"url":"https://srv.test","token":"old","refreshToken":"rt","phone":"+919876543210"}',
    });
    var accepted = true;
    final client = MockClient((_) async => accepted
        ? http.Response('{"accounts":[],"orders":[]}', 200)
        : http.Response('{"error":{"code":"unauthorized","message":"Sign in again."}}', 401));
    await tester.runAsync(() => configureDependencies(httpClient: client));

    await tester.pumpWidget(const NexoraApp());
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
    expect(find.byType(HomeView), findsOneWidget);

    accepted = false;
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Brokers')));
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Your session ended. Sign in again.'), findsOneWidget);
  });

  testWidgets('signs in with the mobile number and the texted code, then shows the tabs', (tester) async {
    useMobileSurface(tester);
    await sl.reset();
    final paths = <String>[];
    final client = MockClient((req) async {
      paths.add('${req.method} ${req.url.path}');
      return switch (req.url.path) {
        '/auth/otp/request' => http.Response('{"sent":true,"expiresInSeconds":300}', 200),
        '/auth/otp/verify' => http.Response(
            '{"accessToken":"tok","refreshToken":"rt","user":{"id":"u1","phone":"+919876543210"}}', 200),
        _ => http.Response('{"accounts":[],"orders":[]}', 200),
      };
    });
    await tester.runAsync(() => configureDependencies(httpClient: client));
    await tester.pumpWidget(const NexoraApp());
    await tester.pump();

    await tester.enterText(find.byKey(const Key('mobile')), '9876543210');
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
    expect(find.textContaining('We sent a 6-digit code to +91 98765 43210.', findRichText: true), findsOneWidget);

    await tester.enterText(find.byKey(const Key('code')), '123456');
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(paths.take(2), ['POST /auth/otp/request', 'POST /auth/otp/verify']);
  });

  testWidgets('rebuilds the theme when the colour is changed in settings', (tester) async {
    useMobileSurface(tester);
    await tester.pumpWidget(const NexoraApp());
    await tester.pump();

    final repo = sl<SettingsRepository>();
    await tester.runAsync(() => repo.save(repo.current.copyWith(themeColor: ThemeColor.orange)));
    await tester.pump();

    expect(app(tester).theme!.colorScheme, AppTheme.light(ThemeColor.orange).colorScheme);
    expect(app(tester).darkTheme!.colorScheme, AppTheme.dark(ThemeColor.orange).colorScheme);
  });
}
