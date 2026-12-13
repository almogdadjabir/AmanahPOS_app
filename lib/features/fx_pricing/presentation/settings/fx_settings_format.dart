import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/core/sync/sync_state_store.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// Shared text helpers of the dollar-pricing settings and history screens.
class FxFormat {
  const FxFormat._();

  static final NumberFormat _rate = NumberFormat('#,##0.######', 'en');

  /// `6,600` / `6,600.5` (up to six decimals, Western digits like the app).
  static String rate(Decimal d) => _rate.format(d.toDouble());

  /// Grouped text for the step field (`1,000`).
  static String grouped(Decimal d) => rate(d);

  /// Plain text for a field: no grouping, no trailing zeros.
  static String plain(Decimal d) => d.toString();

  static String hhmm(DateTime wall) => DateFormat('H:mm', 'en').format(wall);

  /// `Today 9:12`, `Yesterday 8:40`, `9 Dec 10:05` in the business zone.
  static String when(
    DateTime instant,
    BusinessClock clock,
    AppLocalizations tr,
    String lang,
  ) {
    final wall = clock.toBusinessWallTime(instant);
    final time = hhmm(wall);
    final ago = clock.daysAgo(instant);
    if (ago == 0) return tr.fxHistToday(time);
    if (ago == 1) return tr.fxHistYesterday(time);
    return '${DateFormat('d MMM', lang).format(wall)} $time';
  }

  /// Capability present and dollar pricing on: the manager's Rate history row.
  static Future<bool> historyVisible([FxService? service]) async {
    try {
      final caps = await getIt<SyncStateStore>().capabilities();
      if (!caps.contains(kFxCapability)) return false;
      return await (service ?? getIt<FxService>()).isEnabled();
    } catch (_) {
      return false;
    }
  }

  /// Capability present (the owner's Price in dollars row).
  static Future<bool> available() async {
    try {
      return (await getIt<SyncStateStore>().capabilities()).contains(
        kFxCapability,
      );
    } catch (_) {
      return false;
    }
  }
}

extension FxEventLabel on FxRateEvent {
  String statusLabel(AppLocalizations tr) => switch (status) {
    'applied' => tr.fxStatusApplied,
    'superseded' => tr.fxStatusReplaced,
    'rejected' => tr.fxStatusNotSaved,
    _ => tr.fxStatusPending,
  };
}
