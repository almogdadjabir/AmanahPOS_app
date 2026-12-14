import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/fx/fx_currency_words.dart';
import 'package:amana_pos/core/fx/fx_local.dart';
import 'package:amana_pos/core/fx/fx_models.dart';
import 'package:amana_pos/core/fx/fx_service.dart';
import 'package:amana_pos/core/network/contract/error_catalog.dart';
import 'package:amana_pos/core/sync/catalog_support.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../prompt/fx_prompt_cubit.dart';
import '../prompt/fx_rate_sheet.dart';
import 'fx_settings_format.dart';

/// "Price in dollars" (owner). The master switch, today's rate and the rules.
/// Every change saves on its own: the switch and the pickers at once, the
/// number fields after a short pause or on submit.
class FxSettingsScreen extends StatefulWidget {
  const FxSettingsScreen({
    super.key,
    this.service,
    this.notifier,
    this.clock,
    this.catalogMessage,
    this.debounce = const Duration(milliseconds: 600),
  });

  final FxService? service;
  final DbChangeNotifier? notifier;
  final BusinessClock? clock;

  /// Message for a refused-setting code; defaults to the offline error
  /// catalog.
  final String? Function(String code, String lang, Map<String, dynamic> params)?
  catalogMessage;
  final Duration debounce;

  @override
  State<FxSettingsScreen> createState() => _FxSettingsScreenState();
}

class _FxSettingsScreenState extends State<FxSettingsScreen> {
  late final FxService _service = widget.service ?? getIt<FxService>();
  late final BusinessClock _clock = widget.clock ?? getIt<BusinessClock>();
  final _marginCtrl = TextEditingController();
  final _stepCtrl = TextEditingController();
  final _marginFocus = FocusNode();
  final _stepFocus = FocusNode();
  StreamSubscription<int>? _sub;
  Timer? _timer;

  FxBusiness? _biz;
  List<FxCurrency> _currencies = const [];
  List<FxRateEvent> _events = const [];
  bool _enabled = false;
  String? _currency;
  String _mode = 'nearest';
  String? _notice;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    final notifier = widget.notifier ?? getIt<DbChangeNotifier>();
    _sub = notifier
        .watch<int>(
          tables: const {'synced_entities'},
          query: () async {
            await _reload();
            return 0;
          },
        )
        .listen((_) {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _marginCtrl.dispose();
    _stepCtrl.dispose();
    _marginFocus.dispose();
    _stepFocus.dispose();
    super.dispose();
  }

  String _lang() => Localizations.localeOf(context).languageCode;

  /// Reads the saved state. A refused setting (a server warning) is picked
  /// up here too and puts the saved values back in the fields.
  Future<void> _reload() async {
    final gen = ++_gen;
    final biz = await _service.business();
    final currencies = await _service.currencies();
    final events = await _service.history();
    final code = await _service.takeSettingsNotice();
    if (!mounted || gen != _gen || biz == null) return;
    final refused = code != null;
    setState(() {
      _biz = biz;
      _currencies = currencies;
      _events = events;
      _enabled = biz.enabled;
      _currency = biz.currency ?? _currency;
      _mode = biz.roundingMode;
      if (refused) _notice = _messageFor(code, biz);
      if (refused || !_marginFocus.hasFocus) {
        _marginCtrl.text = FxFormat.plain(biz.defaultMarginPct);
      }
      if (refused || !_stepFocus.hasFocus) {
        _stepCtrl.text = FxFormat.grouped(biz.roundingStep);
      }
    });
  }

  String _messageFor(String code, FxBusiness biz) {
    final params = {'currency': biz.currency ?? '', 'count': 0};
    final lang = _lang();
    final custom = widget.catalogMessage;
    final m = custom != null
        ? custom(code, lang, params)
        : getIt<ErrorCatalog>().render(code, lang, params);
    return m ?? context.tr.fxCouldNotSave;
  }

  FxCurrency? _currencyRow(String? code) {
    for (final c in _currencies) {
      if (c.code == code) return c;
    }
    return null;
  }

  FxCurrencyWords _words() {
    final c = _currencyRow(_currency);
    return FxCurrencyWords.of(
      code: _currency,
      nameEn: c?.nameEn,
      nameAr: c?.nameAr,
      arabic: _lang() == 'ar',
    );
  }

  Future<void> _save({bool? enabled, String? currency, String? mode}) async {
    _timer?.cancel();
    final tr = context.tr;
    final turningOn = enabled == true && !_enabled;
    var nextCurrency = currency ?? _currency;
    var step = _stepCtrl.text.replaceAll(',', '');
    var nextMode = mode ?? _mode;
    if (turningOn && (nextCurrency == null || nextCurrency.isEmpty)) {
      nextCurrency = 'USD';
      final row = _currencyRow('USD');
      if (row != null) {
        step = FxFormat.plain(row.defaultStep);
        nextMode = row.defaultMode;
      }
    }
    setState(() {
      _enabled = enabled ?? _enabled;
      _currency = nextCurrency;
      _mode = nextMode;
      _stepCtrl.text = FxFormat.grouped(Decimal.tryParse(step) ?? Decimal.zero);
      _notice = null;
    });
    try {
      await _service.saveSettings(
        FxSettingsInput(
          enabled: _enabled,
          currency: nextCurrency,
          defaultMarginPct: _marginCtrl.text,
          roundingStep: step,
          roundingMode: nextMode,
        ),
      );
    } on CatalogValidationException catch (e) {
      await _reload();
      if (mounted) setState(() => _notice = e.message);
      return;
    } catch (_) {
      if (mounted) setState(() => _notice = tr.fxCouldNotSave);
      return;
    }
    await _reload();
  }

  void _typed() {
    _timer?.cancel();
    _timer = Timer(widget.debounce, () {
      if (mounted) _save();
    });
  }

  Future<void> _pickCurrency() async {
    final arabic = _lang() == 'ar';
    final options = [
      for (final c in _currencies)
        if (c.canBePricing) c,
    ];
    // Nothing synced yet: USD is the one choice.
    final rows = options.isEmpty
        ? [(code: 'USD', label: arabic ? 'دولار أمريكي' : 'US dollar')]
        : [for (final c in options) (code: c.code, label: c.name(arabic))];
    final picked = await showKitSheet<String>(
      context,
      title: context.tr.fxPickCurrency,
      children: (sheet) => [
        for (final r in rows)
          KitSheetButton(
            label: r.label,
            white: true,
            icon: r.code == _currency ? PhosphorIconsBold.check : null,
            onPressed: () => Navigator.of(sheet).pop(r.code),
          ),
      ],
    );
    if (picked == null || picked == _currency || !mounted) return;
    final row = _currencyRow(picked);
    if (row != null) _stepCtrl.text = FxFormat.grouped(row.defaultStep);
    await _save(currency: picked, mode: row?.defaultMode);
  }

  /// Opens the rate sheet any time: Sudan's dollar moves several times an
  /// hour, so there is no once-a-day limit here.
  Future<void> _changeRate() async {
    final cubit = FxPromptCubit(service: _service, clock: _clock);
    try {
      await cubit.load(manual: true);
      if (!mounted) return;
      await showFxRateSheet(context, cubit);
    } finally {
      await cubit.close();
    }
  }

  String? _who(String? eventId) {
    for (final e in _events) {
      if (e.id == eventId) return e.confirmedByName;
    }
    return null;
  }

  String _confirmedLine(FxBusiness biz) {
    final tr = context.tr;
    final at = biz.rateConfirmedAt;
    if (biz.rate == null || at == null) return tr.fxNotConfirmed;
    if (_clock.daysAgo(at) == 0) {
      final time = FxFormat.hhmm(_clock.toBusinessWallTime(at));
      final name = _who(biz.rateEventId);
      return (name ?? '').isEmpty
          ? tr.fxConfirmedToday(time)
          : tr.fxConfirmedBy(time, name!);
    }
    return tr.fxConfirmedOn(FxFormat.when(at, _clock, tr, _lang()));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final biz = _biz;
    final words = _words();
    final title = tr.fxSettingsTitle(words.plural);

    return DsPage.pushed(
      title: title,
      child: biz == null
          ? Center(
              heightFactor: 1,
              child: DsSpinner(color: ds.brand.brandBackgroundPrimary),
            )
          : SingleChildScrollView(
              clipBehavior: Clip.none,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                DsPage.contentTop(context) + ds.space(6),
                ds.space.md,
                ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitCard(
                    children: [
                      KitRow(
                        leading: KitIconTile(
                          PhosphorIconsRegular.currencyDollar,
                        ),
                        title: title,
                        subtitle: _enabled ? tr.fxOn : tr.fxOff,
                        trailing: DsSwitch(
                          value: _enabled,
                          semanticLabel: title,
                          onChanged: (v) => _save(enabled: v),
                        ),
                      ),
                    ],
                  ),
                  if (_notice != null) ...[
                    DsGap.v(ds.space(10)),
                    _FxAlert(title: tr.fxCouldNotSave, message: _notice!),
                  ],
                  if (!_enabled) ...[
                    DsGap.v(ds.space(8)),
                    KitFooter(tr.fxOffNote),
                  ] else
                    ..._on(context, biz, words),
                ],
              ),
            ),
    );
  }

  List<Widget> _on(
    BuildContext context,
    FxBusiness biz,
    FxCurrencyWords words,
  ) {
    final ds = context.ds;
    final tr = context.tr;
    final arabic = _lang() == 'ar';
    final row = _currencyRow(_currency);
    final currencyLabel = row != null ? row.name(arabic) : words.long;
    return [
      DsGap.v(ds.space(10)),
      KitSectionHeader(_caps(tr.fxToday)),
      KitCard(
        children: [
          KitRow(
            title: tr.fxRateRow(words.title, words.short),
            subtitle: _confirmedLine(biz),
            onTap: _changeRate,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: ds.space.xs,
              children: [
                KitText(
                  biz.rate == null ? '—' : FxFormat.rate(biz.rate!),
                  size: 16,
                  weight: 600,
                ),
                const KitCaret(),
              ],
            ),
          ),
          KitRow(
            title: tr.fxHistory,
            trailing: const KitCaret(),
            onTap: () =>
                Navigator.of(context).pushNamed(RouteStrings.fxHistoryScreen),
          ),
        ],
      ),
      DsGap.v(ds.space(10)),
      KitSectionHeader(_caps(tr.fxRules)),
      KitCard(
        children: [
          _RuleRow(
            label: tr.fxMoneyYouPriceIn,
            onTap: _pickCurrency,
            trailing: const KitCaret(),
            child: KitText(currencyLabel, size: 16),
          ),
          _RuleRow(
            label: tr.fxUsualProfit,
            child: DsRowTextField(
              controller: _marginCtrl,
              focusNode: _marginFocus,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              suffix: '%',
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              onChanged: (_) => _typed(),
              onSubmitted: (_) => _save(),
            ),
          ),
          _RuleRow(
            label: tr.fxRoundTo,
            child: DsRowTextField(
              controller: _stepCtrl,
              focusNode: _stepFocus,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              suffix: biz.localCurrency ?? '',
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              onChanged: (_) => _typed(),
              onSubmitted: (_) => _save(),
            ),
          ),
          _RuleRow(
            label: tr.fxRounding,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SizedBox(
                width: ds.space(170),
                child: DsSegmentedControl(
                  segments: [DsSegment(tr.fxNearest), DsSegment(tr.fxUp)],
                  selectedIndex: _mode == 'up' ? 1 : 0,
                  onChanged: (i) => _save(mode: i == 1 ? 'up' : 'nearest'),
                ),
              ),
            ),
          ),
        ],
      ),
      DsGap.v(ds.space(10)),
      KitFooter(tr.fxChangeNote(words.short)),
    ];
  }

  /// The sample's small captions are upper case in English.
  String _caps(String s) => _lang() == 'ar' ? s : s.toUpperCase();
}

/// Label (150 wide), then the value or field, then an optional caret.
class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.label,
    required this.child,
    this.trailing,
    this.onTap,
  });

  final String label;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: ds.space(50)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space(16),
          vertical: ds.space(10),
        ),
        child: Row(
          spacing: ds.space(12),
          children: [
            SizedBox(
              width: ds.space(150),
              child: KitText(label, size: 16, maxLines: 2),
            ),
            Expanded(child: child),
            ?trailing,
          ],
        ),
      ),
    );
    return onTap == null ? row : DsPressable(onPressed: onTap, child: row);
  }
}

/// The red notice under the switch ("Could not save").
class _FxAlert extends StatelessWidget {
  const _FxAlert({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final ink = ds.color.systemNegativeBackgroundPrimary;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space(16),
          vertical: ds.space(14),
        ),
        decoration: ShapeDecoration(
          color: ds.color.systemNegativeBackgroundSecondary,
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
                  KitText(message, size: 15, color: ink),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
