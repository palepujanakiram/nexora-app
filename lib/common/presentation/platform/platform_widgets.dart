import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoButton,
        CupertinoNavigationBar,
        CupertinoPageRoute,
        CupertinoPageScaffold,
        CupertinoSliverRefreshControl;
import 'package:material_ui/material_ui.dart';

/// iOS and macOS, including a browser running on those systems.
bool isApplePlatform(TargetPlatform platform) =>
    platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

bool appleOf(BuildContext context) =>
    isApplePlatform(Theme.of(context).platform);

/// A spinner: Cupertino on Apple, Material elsewhere.
class PlatformActivity extends StatelessWidget {
  const PlatformActivity({super.key, this.strokeWidth = 2});

  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    if (appleOf(context)) return const CupertinoActivityIndicator();
    return CircularProgressIndicator(strokeWidth: strokeWidth);
  }
}

/// An icon action. [tooltip] is spoken on both platforms.
class PlatformIconButton extends StatelessWidget {
  const PlatformIconButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    required this.color,
    this.materialStyle,
    this.mark,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;
  final Color color;
  final ButtonStyle? materialStyle;

  /// Drawn instead of [icon] when set, for example name initials.
  final Widget? mark;

  @override
  Widget build(BuildContext context) {
    final graphic = mark ?? Icon(icon, color: color);
    if (!appleOf(context)) {
      return IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: graphic,
        color: color,
        style: materialStyle,
      );
    }
    return Tooltip(
      message: tooltip,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        child: graphic,
      ),
    );
  }
}

/// A text action such as Retry.
class PlatformTextButton extends StatelessWidget {
  const PlatformTextButton({
    super.key,
    required this.onPressed,
    required this.child,
  });

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (appleOf(context)) {
      return CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        onPressed: onPressed,
        child: child,
      );
    }
    return TextButton(onPressed: onPressed, child: child);
  }
}

/// A full-screen page with a back bar: Cupertino on Apple, Material elsewhere.
class PlatformPage extends StatelessWidget {
  const PlatformPage({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    if (appleOf(context)) {
      return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text(title)),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(child: body),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
  }
}

/// Pushes [builder] with the platform's page transition.
Route<T> platformRoute<T>(BuildContext context, WidgetBuilder builder) {
  if (appleOf(context)) return CupertinoPageRoute<T>(builder: builder);
  return MaterialPageRoute<T>(builder: builder);
}

/// Pull to refresh over a builder list.
class PlatformRefreshList extends StatelessWidget {
  const PlatformRefreshList({
    super.key,
    required this.onRefresh,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  final Future<void> Function() onRefresh;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (!appleOf(context)) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        ),
      );
    }
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: onRefresh),
        SliverPadding(
          padding: padding,
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              itemBuilder,
              childCount: itemCount,
            ),
          ),
        ),
      ],
    );
  }
}
