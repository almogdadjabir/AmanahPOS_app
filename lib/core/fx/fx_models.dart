import 'package:decimal/decimal.dart';

import 'fx_pricing.dart';

/// One confirmed (or pending, or refused) rate, as the history shows it.
class FxRateEvent {
  const FxRateEvent({
    required this.id,
    required this.rate,
    required this.pricingCurrency,
    required this.confirmedAt,
    required this.effectiveAt,
    required this.status,
    this.reason,
    this.confirmedById,
    this.confirmedByName,
    this.deviceId,
    this.productsRepriced = 0,
    this.local = false,
  });

  final String id;
  final Decimal rate;
  final String pricingCurrency;
  final DateTime confirmedAt;
  final DateTime effectiveAt;

  /// `pending` (not answered yet), `applied`, `superseded` or `rejected`.
  final String status;
  final String? reason;
  final String? confirmedById;
  final String? confirmedByName;

  /// Null = the dashboard.
  final String? deviceId;
  final int productsRepriced;

  /// Created on this phone and not answered by the server yet.
  final bool local;

  bool get fromDashboard => deviceId == null && !local;

  static FxRateEvent? fromJson(Map<String, dynamic> j, {String? userName}) {
    final id = j['id'];
    final rate = FxPricing.tryParse(j['rate']);
    final confirmed = DateTime.tryParse('${j['confirmed_at']}');
    if (id is! String || rate == null || confirmed == null) return null;
    final effective = DateTime.tryParse('${j['effective_at']}') ?? confirmed;
    final n = j['products_repriced'];
    return FxRateEvent(
      id: id,
      rate: rate,
      pricingCurrency: '${j['pricing_currency'] ?? ''}',
      confirmedAt: confirmed.toUtc(),
      effectiveAt: effective.toUtc(),
      status: '${j['status'] ?? 'applied'}',
      reason: j['reason'] as String?,
      confirmedById: j['confirmed_by'] as String?,
      confirmedByName: userName,
      deviceId: j['device_id'] as String?,
      productsRepriced: n is int ? n : int.tryParse('$n') ?? 0,
      local: j['local'] == true,
    );
  }
}

/// A supported currency (the server's list).
class FxCurrency {
  const FxCurrency({
    required this.code,
    required this.nameEn,
    required this.nameAr,
    required this.decimals,
    required this.defaultStep,
    required this.defaultMode,
    required this.canBePricing,
  });

  final String code;
  final String nameEn;
  final String nameAr;
  final int decimals;
  final Decimal defaultStep;
  final String defaultMode;
  final bool canBePricing;

  String name(bool arabic) => arabic && nameAr.isNotEmpty ? nameAr : nameEn;

  static FxCurrency? fromJson(Map<String, dynamic> j) {
    final code = j['code'];
    if (code is! String) return null;
    final d = j['decimals'];
    return FxCurrency(
      code: code,
      nameEn: '${j['name_en'] ?? code}',
      nameAr: '${j['name_ar'] ?? ''}',
      decimals: d is int ? d : int.tryParse('$d') ?? 2,
      defaultStep:
          FxPricing.tryParse(j['default_rounding_step']) ?? Decimal.zero,
      defaultMode: j['default_rounding_mode'] == 'up' ? 'up' : 'nearest',
      canBePricing: j['can_be_pricing'] == true,
    );
  }
}

/// What the owner edits on the settings screen.
class FxSettingsInput {
  const FxSettingsInput({
    required this.enabled,
    this.currency,
    required this.defaultMarginPct,
    required this.roundingStep,
    required this.roundingMode,
  });

  final bool enabled;
  final String? currency;
  final String defaultMarginPct;
  final String roundingStep;
  final String roundingMode;
}

class FxApplyResult {
  const FxApplyResult({required this.eventId, required this.repriced});
  final String eventId;
  final int repriced;
}

/// Whether the daily prompt shows, and the data it needs.
class FxPromptInfo {
  const FxPromptInfo({
    required this.show,
    required this.lastRate,
    required this.currency,
    required this.localCurrency,
    required this.localDecimals,
  });

  final bool show;
  final Decimal? lastRate;
  final String? currency;
  final String? localCurrency;
  final int localDecimals;
}

/// A confirm that lost to a newer rate, or was refused.
class FxRateNotice {
  const FxRateNotice({
    required this.superseded,
    required this.reason,
    required this.rate,
  });

  final bool superseded;

  /// `FX_NOT_ENABLED`, `forbidden`, `currency_changed`, `FX_RATE_INVALID`.
  final String? reason;

  /// The rate the phone now follows (null = FX turned off locally).
  final Decimal? rate;
}
