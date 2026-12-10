import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/pairing/domain/pairing_service.dart';
import 'package:amana_pos/features/pairing/presentation/link_pos_screen.dart';
import 'package:amana_pos/features/pairing/presentation/till_detail_screen.dart';
import 'package:amana_pos/features/pairing/presentation/till_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';

/// The desktop tills linked to this business, and the way to link one.
/// Owner and manager. Online only.
class TillsScreen extends StatefulWidget {
  const TillsScreen({
    super.key,
    this.service,
    this.businessId,
    this.now = DateTime.now,
  });

  final PairingService? service;
  final String? businessId;
  final DateTime Function() now;

  @override
  State<TillsScreen> createState() => _TillsScreenState();
}

class _TillsScreenState extends State<TillsScreen> {
  late final PairingService _service =
      widget.service ?? getIt<PairingService>();
  List<Till>? _tills;
  PairingFailure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tills = await _service.tills();
      if (!mounted) return;
      setState(() {
        _tills = tills;
        _failure = null;
      });
    } on PairingException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } catch (_) {
      if (mounted) setState(() => _failure = PairingFailure.other);
    }
  }

  Future<void> _link() async {
    await Navigator.of(context).push(
      motionPageRoute<void>(
        LinkPosScreen(service: _service, businessId: widget.businessId),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _open(Till till) async {
    await Navigator.of(context).push(
      motionPageRoute<void>(
        TillDetailScreen(till: till, service: _service, now: widget.now),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final tills = _tills;

    return DsPage.pushed(
      title: tr.tlTitle,
      showTitle: false,
      dock: KitDock(
        icon: PhosphorIconsBold.plus,
        label: tr.tlLink,
        onPressed: _link,
      ),
      child: Builder(
        builder: (context) => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: _load),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                DsPage.contentTop(context),
                ds.space.md,
                MediaQuery.paddingOf(context).bottom + ds.space.xl,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: ds.space(10),
                  children: [
                    DsLargeTitle(
                      title: tr.tlTitle,
                      subtitle: tills == null || tills.isEmpty
                          ? null
                          : tr.tlCount(tills.length),
                    ),
                    ..._content(context, tills),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, List<Till>? tills) {
    final tr = context.tr;
    final ds = context.ds;
    final failure = _failure;

    // A failed refresh keeps the list that is already on screen.
    if (tills == null && failure != null) {
      return [
        DsErrorView(
          icon: failure == PairingFailure.offline
              ? PhosphorIconsRegular.wifiSlash
              : PhosphorIconsRegular.warning,
          title: tr.tlLoadError,
          message: switch (failure) {
            PairingFailure.offline => tr.tlOffline,
            PairingFailure.forbidden => tr.plForbidden,
            _ => tr.somethingWentWrong,
          },
          retryLabel: tr.retry,
          onRetry: () {
            setState(() => _failure = null);
            _load();
          },
        ),
      ];
    }
    if (tills == null) {
      return [DsGap.v(ds.space.xl2), const Center(child: DsSpinner())];
    }
    if (tills.isEmpty) {
      return [
        KitSteps(
          steps: [
            KitStep(number: 1, title: tr.tlStep1),
            KitStep(number: 2, title: tr.tlStep2),
            KitStep(number: 3, title: tr.tlStep3),
          ],
        ),
      ];
    }
    final now = widget.now();
    return [
      KitCard(
        children: [
          for (final t in tills)
            TillRow(
              key: ValueKey(t.id),
              till: t,
              now: now,
              onTap: () => _open(t),
            ),
        ],
      ),
    ];
  }
}

/// Name (with "Shift open"), then a dot, the sync state and today's sales.
class TillRow extends StatelessWidget {
  const TillRow({
    super.key,
    required this.till,
    required this.now,
    required this.onTap,
  });

  final Till till;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final fresh = tillIsFresh(till, now);
    final sync = tillSyncText(context, till, now);
    final sales = till.sales24h > 0 ? ' · ${tr.tlSales24(till.sales24h)}' : '';

    return KitRow(
      onTap: onTap,
      leading: KitIconTile(PhosphorIconsRegular.desktop, off: !fresh),
      title: tillName(context, till),
      pill: till.shiftOpen
          ? KitPill(tr.tlShiftOpen, tone: KitPillTone.positive)
          : null,
      subtitle: '$sync$sales',
      subtitleLeading: TillDot(on: fresh),
      trailing: Padding(
        padding: EdgeInsetsDirectional.only(start: ds.space(2)),
        child: const KitCaret(),
      ),
    );
  }
}
