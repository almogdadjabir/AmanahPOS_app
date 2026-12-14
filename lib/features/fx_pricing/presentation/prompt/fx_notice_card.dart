import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

import 'fx_format.dart';

/// The one-time card on Home after a rate confirmed on this phone lost to a
/// newer one, or was refused. The prices are already corrected; this only
/// says why. It goes away after a tap, or by itself after a few seconds.
class FxNoticeCard extends StatefulWidget {
  const FxNoticeCard({super.key, this.service, this.notifier});

  final FxService? service;
  final DbChangeNotifier? notifier;

  @override
  State<FxNoticeCard> createState() => _FxNoticeCardState();
}

class _FxNoticeCardState extends State<FxNoticeCard> {
  static const _readTime = Duration(seconds: 8);

  late final FxService _service = widget.service ?? getIt<FxService>();
  StreamSubscription<Set<String>>? _sub;
  Timer? _timer;
  FxRateNotice? _notice;

  @override
  void initState() {
    super.initState();
    final n =
        widget.notifier ??
        (getIt.isRegistered<DbChangeNotifier>()
            ? getIt<DbChangeNotifier>()
            : null);
    _sub = n?.changes.listen((t) {
      if (t.contains('synced_entities')) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final n = await _service.rateNotice();
    if (!mounted) return;
    setState(() => _notice = n);
    _timer?.cancel();
    if (n != null) _timer = Timer(_readTime, _dismiss);
  }

  Future<void> _dismiss() async {
    _timer?.cancel();
    await _service.dismissRateNotice();
    if (mounted) setState(() => _notice = null);
  }

  @override
  Widget build(BuildContext context) {
    final n = _notice;
    if (n == null) return const SizedBox.shrink();
    final ds = context.ds;
    final tr = context.tr;
    final rate = n.rate;
    final newer = n.superseded && rate != null;
    final title = newer ? tr.fxNewerTitle : tr.fxRejectedTitle;
    final body = newer
        ? tr.fxNewerBody(FxFormat.money(rate))
        : switch (n.reason) {
            'FX_NOT_ENABLED' => tr.fxRejNotEnabled,
            'forbidden' => tr.fxRejForbidden,
            'currency_changed' => tr.fxRejCurrency,
            _ when n.superseded => tr.fxRejNotEnabled,
            _ => tr.fxRejInvalid,
          };
    final fill = newer
        ? ds.color.systemWarningBackgroundSecondary
        : ds.color.systemNegativeBackgroundSecondary;
    final ink = newer
        ? ds.color.systemWarningForegroundSecondary
        : ds.color.systemNegativeBackgroundPrimary;

    return Padding(
      padding: EdgeInsets.only(bottom: ds.space(10)),
      child: Semantics(
        container: true,
        liveRegion: true,
        button: true,
        child: DsPressable(
          onPressed: _dismiss,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: ds.space(16),
              vertical: ds.space(14),
            ),
            decoration: ShapeDecoration(
              color: fill,
              shape: DsShape.adaptive(
                borderRadius: BorderRadius.circular(ds.space(20)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ds.space(8),
              children: [
                Padding(
                  padding: EdgeInsets.only(top: ds.space(1)),
                  child: DsIcon(
                    PhosphorIconsBold.warning,
                    size: ds.space(22),
                    color: ink,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KitText(title, size: 15, weight: 700, color: ink),
                      KitText(body, size: 15, color: ink),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
