import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_backdrop.dart';

class GlassScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool extendBodyBehindAppBar;
  final bool extendBody;

  const GlassScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.extendBodyBehindAppBar = false,
    this.extendBody = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasAncestorScaffold = Scaffold.maybeOf(context) != null;
    final transparentBar = appBar != null
        ? _TransparentAppBar(appBar: appBar!)
        : null;

    if (hasAncestorScaffold &&
        bottomNavigationBar == null &&
        floatingActionButton == null) {
      final topPadding = MediaQuery.paddingOf(context).top;
      final bar = transparentBar == null
          ? null
          : SizedBox(
              height: transparentBar.preferredSize.height + topPadding,
              child: transparentBar,
            );
      final contentBody = bar != null && !extendBodyBehindAppBar
          ? MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: body,
            )
          : body;

      return GlassBackdrop(
        child: extendBodyBehindAppBar && bar != null
            ? Stack(
                children: [
                  Positioned.fill(child: contentBody),
                  Positioned(top: 0, left: 0, right: 0, child: bar),
                ],
              )
            : Column(
                children: [
                  ?bar,
                  Expanded(child: contentBody),
                ],
              ),
      );
    }

    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: extendBodyBehindAppBar,
        extendBody: extendBody,
        appBar: transparentBar,
        body: body,
        bottomNavigationBar: bottomNavigationBar,
        floatingActionButton: floatingActionButton,
        floatingActionButtonLocation: floatingActionButtonLocation,
      ),
    );
  }
}

class _TransparentAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final PreferredSizeWidget appBar;

  const _TransparentAppBar({required this.appBar});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        appBarTheme: Theme.of(context).appBarTheme.copyWith(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      child: appBar,
    );
  }

  @override
  Size get preferredSize => appBar.preferredSize;
}
