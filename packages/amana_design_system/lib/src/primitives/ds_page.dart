import 'package:flutter/material.dart';

import '../theme/ds_context.dart';
import 'ds_bottom_nav_backdrop.dart';
import 'ds_dock.dart';
import 'ds_nav_bar.dart';
import 'ds_scope.dart';

typedef DsPageBodyBuilder = Widget Function(BuildContext context, ScrollController controller);

/// The one page scaffold. Screens never build a `Scaffold`/`AppBar` themselves.
///
/// * [DsPage.pushed]: back button + centred title over a blurred bar.
/// * [DsPage.tab]: tab root. The title is not in the bar until the content's
///   [DsLargeTitle] scrolls away; build the scroll view from the controller
///   handed to [bodyBuilder].
///
/// Either variant takes a [dock] (a [DsDock]) that stays under the content.
/// Content inside reads `MediaQuery.paddingOf(context).top` as the bar height,
/// so a scroll view with default padding already clears it.
class DsPage extends StatefulWidget {
  const DsPage.pushed({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.dock,
    this.floatingDock = false,
    this.onBack,
    this.showTitle = true,
    this.resizeToAvoidBottomInset = true,
    super.key,
  }) : bodyBuilder = null,
       isTab = false;

  const DsPage.tab({
    required this.title,
    required DsPageBodyBuilder this.bodyBuilder,
    this.subtitle,
    this.trailing,
    this.dock,
    this.resizeToAvoidBottomInset = true,
    super.key,
  }) : child = null,
       onBack = null,
       floatingDock = false,
       showTitle = true,
       isTab = true;

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? dock;
  final VoidCallback? onBack;

  /// The content scrolls under the [dock], which gets the bottom bar's blur
  /// instead of a solid fill. The content then reads the dock's height as
  /// `MediaQuery.paddingOf(context).bottom` and must leave that much room
  /// after its last row.
  final bool floatingDock;
  final bool showTitle;
  final bool resizeToAvoidBottomInset;
  final Widget? child;
  final DsPageBodyBuilder? bodyBuilder;
  final bool isTab;

  /// The top inset a page's content must clear, readable from any context:
  /// inside the page or the tab shell it is the ambient padding; from a screen
  /// that is still building its [DsPage] it is the height of the bar to come.
  static double contentTop(BuildContext context) {
    final inside =
        DsShellScope.of(context) ||
        context.dependOnInheritedWidgetOfExactType<_DsPageContent>() != null;
    return inside ? MediaQuery.paddingOf(context).top : DsNavBar.heightOf(context);
  }

  @override
  State<DsPage> createState() => _DsPageState();
}

/// Marks the subtree under a page's own bar, for [DsPage.contentTop].
class _DsPageContent extends InheritedWidget {
  const _DsPageContent({required super.child});

  @override
  bool updateShouldNotify(_DsPageContent oldWidget) => false;
}

class _DsPageState extends State<DsPage> {
  // How far the large title must scroll before the bar title takes over.
  static const double _titleThreshold = 36;

  final ScrollController _controller = ScrollController();
  bool _titleInBar = false;

  @override
  void initState() {
    super.initState();
    if (widget.isTab) _controller.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final visible = _controller.offset > context.ds.space(_titleThreshold);
    if (visible != _titleInBar) setState(() => _titleInBar = visible);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    final navBar = DsNavBar(
      title: widget.title,
      subtitle: widget.isTab ? null : widget.subtitle,
      leading: widget.isTab
          ? null
          : DsBackButton(onPressed: widget.onBack ?? () => Navigator.of(context).maybePop()),
      trailing: widget.trailing,
      showTitle: widget.isTab ? _titleInBar : widget.showTitle,
    );

    final body = widget.isTab
        ? Builder(builder: (context) => widget.bodyBuilder!(context, _controller))
        : widget.child!;
    final dock = widget.dock;
    final content = dock == null
        ? body
        : widget.floatingDock
        // A Scaffold measures the dock and hands its height to the body. The
        // outer one has already made room for the keyboard.
        ? Scaffold(
            backgroundColor: Colors.transparent,
            resizeToAvoidBottomInset: false,
            extendBody: true,
            body: body,
            bottomNavigationBar: DsBottomNavBackdrop(child: DsDockSurface(child: dock)),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                // The Builder matters: removePadding must start from the
                // MediaQuery here, which carries the bar height, not from the
                // page's own context above the bar.
                child: Builder(
                  builder: (context) =>
                      MediaQuery.removePadding(context: context, removeBottom: true, child: body),
                ),
              ),
              dock,
            ],
          );

    // Inside the tab shell there is already a bar above; see [DsShellScope].
    if (DsShellScope.of(context)) {
      return DsPageActions(trailing: widget.trailing, child: content);
    }

    return Scaffold(
      backgroundColor: ds.color.globalBackgroundBase,
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      body: DsNavBarOverlay(
        navBar: navBar,
        child: _DsPageContent(child: content),
      ),
    );
  }
}
