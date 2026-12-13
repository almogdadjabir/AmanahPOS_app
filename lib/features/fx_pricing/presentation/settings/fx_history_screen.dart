import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

import 'fx_settings_format.dart';

/// Rate history (owner and manager): date, rate, who, phone or dashboard,
/// products repriced, status. Read-only.
class FxHistoryScreen extends StatefulWidget {
  const FxHistoryScreen({super.key, this.service, this.notifier, this.clock});

  final FxService? service;
  final DbChangeNotifier? notifier;
  final BusinessClock? clock;

  @override
  State<FxHistoryScreen> createState() => _FxHistoryScreenState();
}

class _FxHistoryScreenState extends State<FxHistoryScreen> {
  late final FxService _service = widget.service ?? getIt<FxService>();
  late final BusinessClock _clock = widget.clock ?? getIt<BusinessClock>();
  StreamSubscription<List<FxRateEvent>>? _sub;
  List<FxRateEvent>? _events;

  @override
  void initState() {
    super.initState();
    final notifier = widget.notifier ?? getIt<DbChangeNotifier>();
    _sub = notifier
        .watch<List<FxRateEvent>>(
          tables: const {'synced_entities'},
          query: _service.history,
        )
        .listen((e) {
          if (mounted) setState(() => _events = e);
        });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  KitPillTone _tone(FxRateEvent e) => switch (e.status) {
    'applied' => KitPillTone.positive,
    'superseded' => KitPillTone.warning,
    'rejected' => KitPillTone.negative,
    _ => KitPillTone.muted,
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final lang = Localizations.localeOf(context).languageCode;
    final events = _events;

    return DsPage.pushed(
      title: tr.fxHistTitle,
      child: events == null
          ? Center(
              heightFactor: 1,
              child: DsSpinner(color: ds.brand.brandBackgroundPrimary),
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                DsPage.contentTop(context) + ds.space(6),
                ds.space.md,
                ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                if (events.isEmpty)
                  KitEmptyCard(
                    icon: PhosphorIconsRegular.clockCounterClockwise,
                    title: tr.fxHistEmpty,
                    body: tr.fxHistFoot,
                  )
                else ...[
                  KitCard(
                    children: [
                      for (final e in events)
                        KitRow(
                          key: ValueKey(e.id),
                          title: FxFormat.rate(e.rate),
                          titleWeight: 600,
                          pill: KitPill(e.statusLabel(tr), tone: _tone(e)),
                          subtitle: [
                            FxFormat.when(e.effectiveAt, _clock, tr, lang),
                            if ((e.confirmedByName ?? '').isNotEmpty)
                              e.confirmedByName!,
                            e.fromDashboard
                                ? tr.fxFromDashboard
                                : tr.fxFromPhone,
                          ].join(' · '),
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              KitText('${e.productsRepriced}', size: 16),
                              KitText(
                                tr.fxHistProducts,
                                size: 12,
                                color: ds.color.globalForegroundSecondary,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  DsGap.v(ds.space(10)),
                  KitFooter(tr.fxHistFoot),
                ],
              ],
            ),
    );
  }
}
