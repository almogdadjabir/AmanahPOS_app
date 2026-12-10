import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/stock_finder_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Add stock: a product finder. Opens the Update stock screen on Add and
/// stays here afterwards so a whole delivery is entered without re-opening
/// anything. Only products that track stock are listed.
class StockFinderScreen extends StatefulWidget {
  const StockFinderScreen({
    super.key,
    required this.shopId,
    this.store,
    this.service,
    this.openUpdate,
  });

  final String shopId;
  final StockListStore? store;
  final StockService? service;

  /// Tests replace the Update stock screen.
  final Future<void> Function(BuildContext, StockRow)? openUpdate;

  @override
  State<StockFinderScreen> createState() => _StockFinderScreenState();
}

class _StockFinderScreenState extends State<StockFinderScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  late final StockFinderCubit _cubit;
  Timer? _debounce;
  static const Duration _searchDebounce = Duration(milliseconds: 250);

  StockListStore get _store => widget.store ?? getIt<StockListStore>();

  @override
  void initState() {
    super.initState();
    _cubit = StockFinderCubit(
      store: _store,
      service: () => widget.service ?? getIt<StockService>(),
      shopId: widget.shopId,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cubit.close();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await Navigator.of(
      context,
    ).pushNamed<String>(RouteStrings.barcodeScannerScreen);
    if (!mounted || code == null || code.trim().isEmpty) return;
    _search.text = code.trim();
    final hit = await _cubit.byCode(code);
    if (!mounted) return;
    if (hit != null) {
      await _open(hit);
    } else {
      await _cubit.onQuery(code);
    }
  }

  Future<void> _open(StockRow row) async {
    final before = await _cubit.unitsOf(row.id);
    if (!mounted) return;
    final open = widget.openUpdate;
    if (open != null) {
      await open(context, row);
    } else {
      await openUpdateStock(context, product: row.product);
    }
    if (!mounted) return;
    await _cubit.afterOpen(
      row,
      before,
      productDisplayName(context, row.product),
    );
  }

  void _onQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(_searchDebounce, () => _cubit.onQuery(value));
  }

  void _submitQuery(String value) {
    _debounce?.cancel();
    _cubit.onQuery(value);
  }

  Widget _section(BuildContext context, String title) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.xs2,
        ds.space.lg,
        ds.space.xs2,
        ds.space.xs,
      ),
      child: DsText.footnote(title, color: ds.color.globalForegroundTertiary),
    );
  }

  Widget _tile(StockRow r, {String? sub}) {
    final sku = (r.product.sku ?? '').trim();
    return StockRowTile(
      key: ValueKey('finder-${r.id}'),
      row: r,
      subtitle: sub ?? (sku.isEmpty ? '' : 'SKU $sku'),
      onTap: () => _open(r),
    );
  }

  /// One rounded card per section, like every other list.
  Widget _card(List<Widget> rows) => DsList(
    hasBackground: true,
    hasDivider: true,
    spacing: DsSpace.zero,
    children: rows,
  );

  List<Widget> _children(BuildContext context, StockFinderState s) {
    final tr = context.tr;
    final children = <Widget>[];
    if (s.failed) {
      children.add(DsErrorView.inline(title: tr.somethingWentWrong));
    } else if (s.query.isNotEmpty) {
      if (s.results.isEmpty && !s.loading) {
        children.add(
          DsEmptyView(
            icon: PhosphorIconsRegular.magnifyingGlass,
            title: tr.skNoMatch,
          ),
        );
      }
      if (s.results.isNotEmpty) {
        children.add(_card([for (final r in s.results) _tile(r)]));
      }
    } else {
      if (s.added.isNotEmpty) {
        children.add(_section(context, tr.skAddedVisit));
        children.add(
          _card([
            for (final a in s.added)
              StockRowTile(
                key: ValueKey('added-${a.row.id}'),
                row: a.row,
                subtitle: '',
                qty: '+${Decimal3.format(a.units)}',
                caption: '',
                onTap: () => _open(a.row),
              ),
          ]),
        );
      }
      if (s.recent.isNotEmpty) {
        children.add(_section(context, tr.skRecent));
        children.add(
          _card([
            for (final r in s.recent)
              _tile(r, sub: (r.at ?? '').split('T').first),
          ]),
        );
      }
      if (s.low.isNotEmpty) {
        children.add(_section(context, tr.skLowOrOut));
        children.add(_card([for (final r in s.low) _tile(r)]));
      }
    }
    return children;
  }

  Widget _banner(BuildContext context, StockFinderState s) {
    final tr = context.tr;
    final ds = context.ds;
    final banner = s.banner;
    if (banner == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.xs),
      child: DsInlineAlert.positive(
        key: const ValueKey('finder-banner'),
        message: tr.skAddedBanner(
          Decimal3.format(s.bannerUnits ?? BigInt.zero),
          banner,
        ),
        actionLabel: tr.skUndo,
        onAction: _cubit.undo,
      ),
    );
  }

  Widget _tray(BuildContext context, StockFinderState s) {
    final tr = context.tr;
    final ds = context.ds;
    return DsDock(
      key: const ValueKey('finder-tray'),
      child: Row(
        spacing: ds.space.md,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsText.headline(
                  s.added.length == 1
                      ? tr.skProductAdded
                      : tr.skProductsAdded('${s.added.length}'),
                ),
                DsText.subheadline(
                  tr.skUnitsTotal(Decimal3.format(s.totalUnits)),
                  color: ds.color.globalForegroundSecondary,
                ),
              ],
            ),
          ),
          DsButton.primary(
            label: tr.skDone,
            size: DsButtonSize.md,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return BlocProvider.value(
      value: _cubit,
      child: BlocBuilder<StockFinderCubit, StockFinderState>(
        buildWhen: (p, c) => p.added.isEmpty != c.added.isEmpty,
        builder: (context, dockState) => DsPage.pushed(
          title: tr.stAddStock,
          dock: dockState.added.isEmpty
              ? null
              : BlocBuilder<StockFinderCubit, StockFinderState>(
                  buildWhen: (p, c) => p.added != c.added,
                  builder: _tray,
                ),
          child: CustomScrollView(
            clipBehavior: Clip.none,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  ds.space.md,
                  DsPage.contentTop(context) + ds.space.sm,
                  ds.space.md,
                  ds.space.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: DsSearchField(
                    controller: _search,
                    focusNode: _focus,
                    placeholder: tr.pcSearchHint,
                    onChanged: _onQuery,
                    onSubmitted: _submitQuery,
                    trailing: DsPressable(
                      onPressed: _scan,
                      child: DsIcon(
                        PhosphorIconsRegular.scan,
                        size: ds.space(22),
                        color: ds.color.globalForegroundSecondary,
                        semanticLabel: tr.pcSearchHint,
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                sliver: SliverToBoxAdapter(
                  child: BlocBuilder<StockFinderCubit, StockFinderState>(
                    buildWhen: (p, c) =>
                        p.banner != c.banner || p.bannerUnits != c.bannerUnits,
                    builder: (context, s) => _banner(context, s),
                  ),
                ),
              ),
              BlocBuilder<StockFinderCubit, StockFinderState>(
                buildWhen: (p, c) =>
                    p.recent != c.recent ||
                    p.low != c.low ||
                    p.results != c.results ||
                    p.loading != c.loading ||
                    p.failed != c.failed ||
                    p.query != c.query ||
                    p.added != c.added,
                builder: (context, s) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    ds.space.md,
                    0,
                    ds.space.md,
                    MediaQuery.paddingOf(context).bottom + ds.space.md,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(_children(context, s)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
