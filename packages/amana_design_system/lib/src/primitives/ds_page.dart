import 'package:flutter/material.dart';

import '../theme/ds_context.dart';
import 'ds_nav_bar.dart';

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
       showTitle = true,
       isTab = true;

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? dock;
  final VoidCallback? onBack;
  final bool showTitle;
  final bool resizeToAvoidBottomInset;
  final Widget? child;
  final DsPageBodyBuilder? bodyBuilder;
  final bool isTab;

  @override
  State<DsPage> createState() => _DsPageState();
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

    final body = widget.isTab ? widget.bodyBuilder!(context, _controller) : widget.child!;
    final dock = widget.dock;

    return Scaffold(
      backgroundColor: ds.color.globalBackgroundBase,
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      body: DsNavBarOverlay(
        navBar: navBar,
        child: dock == null
            ? body
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: body,
                    ),
                  ),
                  dock,
                ],
              ),
      ),
    );
  }
}
