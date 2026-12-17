import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/currency_label.dart';
import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/approval/presentation/owner_approval_sheet.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/product_batches.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_batches_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Every batch, soonest first: full screen, searchable, paged by keyset over
/// the indexed expiry date. Rows are a fixed height, so layout and memory
/// stay the same for 2 thousand or 2 million batches.
class ExpiryBatchesScreen extends StatefulWidget {
  const ExpiryBatchesScreen({
    super.key,
    required this.shopId,
    required this.showCost,
    required this.currency,
    this.productId,
    this.productName,
    this.cubit,
    this.store,
    this.clock,
  });

  final String shopId;
  final bool showCost;
  final String currency;

  /// Set when opened from one product: its batches only, under its name.
  final String? productId;
  final String? productName;

  /// Tests inject a cubit; the app builds its own.
  final ExpiryBatchesCubit? cubit;
  final ExpiryReportStore? store;
  final DateTime Function()? clock;

  @override
  State<ExpiryBatchesScreen> createState() => _ExpiryBatchesScreenState();
}

class _ExpiryBatchesScreenState extends State<ExpiryBatchesScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  static const Duration _searchDebounce = Duration(milliseconds: 250);
  late final ExpiryBatchesCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    final injected = widget.cubit;
    _ownsCubit = injected == null;
    _cubit =
        injected ??
        ExpiryBatchesCubit(
          store: widget.store ?? getIt<ExpiryReportStore>(),
          shopId: widget.shopId,
          productId: widget.productId,
          changes: getIt<DbChangeNotifier>().changes,
        );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    if (_ownsCubit) _cubit.close();
    super.dispose();
  }

  void _onQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(_searchDebounce, () => _cubit.setQuery(value));
  }

  void _submitQuery(String value) {
    _debounce?.cancel();
    _cubit.setQuery(value);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocProvider.value(
      value: _cubit,
      child: DsPage.pushed(
        title: widget.productName ?? tr.xrAllBatches,
        child: _BatchList(
          showCost: widget.showCost,
          currency: widget.currency,
          clock: widget.clock ?? businessWallNow,
          headerSlivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                DsPage.contentTop(context) + ds.space.sm,
                ds.space.md,
                0,
              ),
              sliver: SliverToBoxAdapter(
                // One product's list has nothing else to search for.
                child: widget.productId != null
                    ? null
                    : DsSearchField(
                        controller: _search,
                        placeholder: tr.pcSearchHint,
                        onChanged: _onQuery,
                        onSubmitted: _submitQuery,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchList extends StatelessWidget {
  const _BatchList({
    required this.showCost,
    required this.currency,
    required this.clock,
    required this.headerSlivers,
  });

  final bool showCost;
  final String currency;
  final DateTime Function() clock;
  final List<Widget> headerSlivers;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryBatchesCubit, ExpiryBatchesState>(
      buildWhen: (p, c) =>
          p.version != c.version ||
          p.counts != c.counts ||
          p.countsLoaded != c.countsLoaded,
      builder: (context, s) {
        final cubit = context.read<ExpiryBatchesCubit>();
        final count = cubit.itemCount;
        Widget? message;
        if (cubit.windowFailed && count <= 40 && cubit.itemAt(0) == null) {
          message = DsErrorView(
            title: tr.somethingWentWrong,
            message: tr.pcErrorBody,
            retryLabel: tr.retry,
            onRetry: cubit.reload,
            icon: PhosphorIconsRegular.wifiSlash,
          );
        } else if (cubit.windowEmpty) {
          message = DsEmptyView(
            icon: s.searching
                ? PhosphorIconsRegular.magnifyingGlass
                : PhosphorIconsRegular.checkCircle,
            title: s.searching ? tr.skNoMatch : tr.skNothingExpiring,
          );
        }
        final bottom = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;
        return CustomScrollView(
          clipBehavior: Clip.none,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            ...headerSlivers,
            if (message != null)
              SliverPadding(
                padding: EdgeInsets.all(ds.space.md),
                sliver: SliverToBoxAdapter(child: message),
              )
            else ...[
              ..._sections(context, cubit, s),
              if (!s.searching && cubit.windowReady)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(ds.space.md),
                    child: DsText.footnote(
                      tr.xrWorkedOut,
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ),
                ),
            ],
            SliverToBoxAdapter(child: DsGap.v(bottom)),
          ],
        );
      },
    );
  }

  /// Search is one list. Otherwise one card per urgency, each a slice of the
  /// same window (it is ordered by date).
  List<Widget> _sections(
    BuildContext context,
    ExpiryBatchesCubit cubit,
    ExpiryBatchesState s,
  ) {
    final tr = context.tr;
    final ds = context.ds;
    Widget card(int offset, int length) => SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: ds.space.md),
      sliver: DsSliverList.builder(
        hasBackground: true,
        hasDivider: true,
        itemExtent: stockRowExtent(context),
        itemCount: length,
        itemBuilder: (context, i) => _Row(
          index: offset + i,
          showCost: showCost,
          currency: currency,
          today: clock(),
        ),
      ),
    );
    Widget header(String title, {double? units, bool urgent = false}) =>
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: ds.space.md),
          sliver: SliverToBoxAdapter(
            child: BatchHeader(
              title,
              urgent: urgent,
              note: units == null ? null : tr.skUnits(formatQty(units)),
            ),
          ),
        );

    if (s.searching || !s.countsLoaded || !cubit.windowReady) {
      return [
        SliverToBoxAdapter(child: DsGap.v(ds.space.sm)),
        card(0, cubit.windowReady ? cubit.itemCount : 6),
      ];
    }
    final c = s.counts;
    final sections = [
      (tr.xrLegendExpired, c.expired, c.expiredUnits, true),
      (tr.xrSecWeek, c.week, c.weekUnits, false),
      (tr.xrSecMonth, c.month - c.week, c.monthUnits - c.weekUnits, false),
      (
        tr.xrLegendLater,
        c.all - c.expired - c.month,
        c.allUnits - c.expiredUnits - c.monthUnits,
        false,
      ),
    ];
    final out = <Widget>[];
    var offset = 0;
    for (final (title, count, units, urgent) in sections) {
      // The window loads page after page: nothing past what it can address.
      final room = cubit.itemCount - offset;
      if (room <= 0) break;
      if (count > 0) {
        out
          ..add(header(title, units: units, urgent: urgent))
          ..add(card(offset, count < room ? count : room));
      } else if (urgent) {
        out
          ..add(header(title))
          ..add(
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                child: DsText.subheadline(
                  tr.xrNoneExpired,
                  align: TextAlign.center,
                  color: ds.color.globalForegroundSecondary,
                ),
              ),
            ),
          );
      }
      offset += count;
    }
    return out;
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.index,
    required this.showCost,
    required this.currency,
    required this.today,
  });

  final int index;
  final bool showCost;
  final String currency;
  final DateTime today;

  /// Throw an expired batch away: confirm, the owner's approval as for any
  /// remove, then the stock goes down.
  Future<void> _throwOut(
    BuildContext context,
    ExpiryBatchRow row,
    String shopId,
  ) async {
    final productId = row.product.id;
    if (productId == null) return;
    // One removal per batch at a time: the approval step below is awaited,
    // and a second tap there must not take the same quantity off again.
    if (!_removing.add(row.id)) return;
    try {
      await _confirmAndThrowOut(context, row, shopId, productId);
    } finally {
      _removing.remove(row.id);
    }
  }

  static final Set<String> _removing = {};

  Future<void> _confirmAndThrowOut(
    BuildContext context,
    ExpiryBatchRow row,
    String shopId,
    String productId,
  ) async {
    final tr = context.tr;
    final qty = formatQty(row.qty);
    final ok = await showDsConfirmSheet(
      context,
      title: tr.remove,
      message: tr.xrRemoveAsk(qty, productDisplayName(context, row.product)),
      confirmLabel: tr.remove,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (!ok || !context.mounted) return;
    if (!await ensureOwnerApproval(context, what: tr.oaWhatStock) ||
        !context.mounted) {
      return;
    }
    try {
      // The batch may have been removed (here, on another phone, by a sale)
      // while the sheets were open: take off what is really left, once.
      final left = await getIt<ExpiryReportStore>().batchOnHand(row.id);
      final take = left < row.qty ? left : row.qty;
      if (take <= 0) {
        GlobalSnackBar.showError(message: tr.xrAlreadyGone);
        return;
      }
      await getIt<StockService>().remove(
        productId: productId,
        shopId: shopId,
        delta: take.toStringAsFixed(3),
      );
      GlobalSnackBar.showSuccess(message: tr.xrRemoved(qty));
    } on StockValidationException catch (e) {
      GlobalSnackBar.showError(message: e.message);
    } catch (_) {
      GlobalSnackBar.showError(message: tr.somethingWentWrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExpiryBatchesCubit>();
    final row = cubit.itemAt(index);
    if (row == null) return const ExpirySkeletonRow();
    final tr = context.tr;
    final expired = daysUntil(row.expiryDate, today) < 0;
    return DsSwipeActions(
      actions: [
        DsSwipeAction(
          label: tr.xrDetails,
          icon: PhosphorIconsRegular.info,
          tone: DsSwipeTone.info,
          onPressed: () => openProductDetail(context, row.product),
        ),
        DsSwipeAction(
          label: tr.remove,
          icon: PhosphorIconsRegular.minus,
          tone: DsSwipeTone.negative,
          onPressed: () => openUpdateStock(
            context,
            product: row.product,
            mode: UpdateStockMode.remove,
            shopId: row.shopId,
          ),
        ),
      ],
      child: ExpiryBatchTile(
        row: row,
        today: today,
        showCost: showCost,
        currency: currency,
        onTap: () => openProductDetail(context, row.product),
        action: expired
            ? DsButton.secondary(
                label: tr.remove,
                size: DsButtonSize.md,
                isDestructive: true,
                isElevated: false,
                onPressed: () => _throwOut(context, row, row.shopId),
              )
            : null,
      ),
    );
  }
}

/// The shop being worked in: the till's, else the person's default.
String? currentShopId(BuildContext context) {
  String? shop;
  // Not every route that leads here sits under the till's bloc.
  try {
    shop = context.read<PosBloc>().state.selectedShopId;
  } catch (_) {}
  if (shop == null || shop.isEmpty) {
    try {
      shop = context.read<AuthBloc>().state.profile?.defaultShopId;
    } catch (_) {}
  }
  return (shop == null || shop.isEmpty) ? null : shop;
}

/// All batches as a destination of its own (a product's warning, an expiry
/// notification): finds the shop and what this person may see.
class ExpiryBatchesRoute extends StatelessWidget {
  const ExpiryBatchesRoute({super.key, this.arguments});

  /// `shop_id`, `product_id`, `product_name`; all optional.
  final Object? arguments;

  @override
  Widget build(BuildContext context) {
    final args = arguments;
    String? arg(String key) {
      final v = args is Map ? args[key]?.toString() : null;
      return v == null || v.isEmpty ? null : v;
    }

    final auth = context.read<AuthBloc>().state;
    final shop = arg('shop_id') ?? currentShopId(context);
    var currency = '';
    try {
      currency =
          context.read<DashboardSummaryBloc>().state.summary?.currency ?? '';
    } catch (_) {}

    return ExpiryBatchesScreen(
      shopId: shop ?? '',
      showCost: auth.permissions.canSeeCost,
      currency: currencyLabel(context.tr, currency),
      productId: arg('product_id'),
      productName: arg('product_name'),
    );
  }
}
