import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoPageScaffold,
        CupertinoSliverRefreshControl;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_app/common/presentation/platform/platform_widgets.dart';

void main() {
  test('apple platforms are iOS and macOS', () {
    expect(isApplePlatform(TargetPlatform.iOS), isTrue);
    expect(isApplePlatform(TargetPlatform.macOS), isTrue);
    expect(isApplePlatform(TargetPlatform.android), isFalse);
    expect(isApplePlatform(TargetPlatform.fuchsia), isFalse);
    expect(isApplePlatform(TargetPlatform.linux), isFalse);
    expect(isApplePlatform(TargetPlatform.windows), isFalse);
  });

  Future<void> pump(
    WidgetTester tester,
    TargetPlatform platform, {
    required VoidCallback onPressed,
    required Future<void> Function() onRefresh,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform),
        home: Scaffold(
          body: Column(
            children: [
              const PlatformActivity(),
              PlatformIconButton(
                tooltip: 'Refresh',
                onPressed: onPressed,
                icon: Icons.refresh,
                color: const Color(0xFF0E2A47),
                materialStyle: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFFFFFF),
                ),
              ),
              PlatformTextButton(
                onPressed: onPressed,
                child: const Text('Retry'),
              ),
              Expanded(
                child: PlatformRefreshList(
                  onRefresh: onRefresh,
                  itemCount: 1,
                  itemBuilder: (context, index) => const Text('row'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('android keeps Material controls', (tester) async {
    var taps = 0;
    await pump(
      tester,
      TargetPlatform.android,
      onPressed: () => taps++,
      onRefresh: () async => taps++,
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.byType(IconButton), findsOneWidget);
    expect(find.byType(TextButton), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.text('row'), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    await tester.tap(find.text('Retry'));
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    expect(taps, 3);
  });

  testWidgets('iOS and macOS use Cupertino controls', (tester) async {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
      var taps = 0;
      await pump(
        tester,
        platform,
        onPressed: () => taps++,
        onRefresh: () async => taps++,
      );

      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(RefreshIndicator), findsNothing);
      expect(
        find.byType(CupertinoSliverRefreshControl, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.byTooltip('Refresh'), findsOneWidget);
      expect(find.text('row'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.refresh));
      await tester.tap(find.text('Retry'));
      await tester
          .widget<CupertinoSliverRefreshControl>(
            find.byType(CupertinoSliverRefreshControl, skipOffstage: false),
          )
          .onRefresh!();
      expect(taps, 3);
    }
  });

  testWidgets('pages and routes follow the platform', (tester) async {
    Future<void> open(TargetPlatform platform) async {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(platform),
          theme: ThemeData(platform: platform),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  platformRoute(
                    context,
                    (_) => const PlatformPage(
                      title: 'Profile',
                      body: Text('body'),
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    await open(TargetPlatform.android);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
    expect(find.byType(CupertinoPageScaffold), findsNothing);

    await open(TargetPlatform.iOS);
    expect(find.byType(CupertinoPageScaffold), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('body'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });
}
