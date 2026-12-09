import 'dart:async';

import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/stock_finder_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/widgets/app_button.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/app_nav_bar_overlay.dart';
import 'package:amana_pos/widgets/app_search_field.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';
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

  Widget _section(BuildContext context, String title) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 18, 4, 6),
    child: Text(
      title,
      style: TextStyle(fontSize: 13, color: context.appColors.textHint),
    ),
  );

  Widget _tile(StockRow r, {String? sub}) {
    final sku = (r.product.sku ?? '').trim();
    return StockRowTile(
      key: ValueKey('finder-${r.id}'),
      row: r,
      subtitle: sub ?? (sku.isEmpty ? '' : 'SKU $sku'),
      onTap: () => _open(r),
    );
  }

  List<Widget> _children(BuildContext context, StockFinderState s) {
    final tr = context.tr;
    final children = <Widget>[];
    if (s.failed) {
      children.add(
        Padding(
          padding: const EdgeInsets.all(AppDims.s4),
          child: Text(tr.somethingWentWrong),
        ),
      );
    } else if (s.query.isNotEmpty) {
      if (s.results.isEmpty && !s.loading) {
        children.add(
          Padding(
            padding: const EdgeInsets.all(AppDims.s6),
            child: Center(child: Text(tr.skNoMatch)),
          ),
        );
      }
      for (final r in s.results) {
        children.add(_tile(r));
      }
    } else {
      if (s.added.isNotEmpty) {
        children.add(_section(context, tr.skAddedVisit));
        for (final a in s.added) {
          children.add(
            StockRowTile(
              key: ValueKey('added-${a.row.id}'),
              row: a.row,
              subtitle: '',
              qty: '+${Decimal3.format(a.units)}',
              caption: '',
              onTap: () => _open(a.row),
            ),
          );
        }
      }
      if (s.recent.isNotEmpty) {
        children.add(_section(context, tr.skRecent));
        for (final r in s.recent) {
          children.add(_tile(r, sub: (r.at ?? '').split('T').first));
        }
      }
      if (s.low.isNotEmpty) {
        children.add(_section(context, tr.skLowOrOut));
        for (final r in s.low) {
          children.add(_tile(r));
        }
      }
    }
    return children;
  }

  Widget _banner(BuildContext context, StockFinderState s) {
    final tr = context.tr;
    final colors = context.appColors;
    final banner = s.banner;
    if (banner == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppDims.s4, 0, AppDims.s4, AppDims.s2),
      child: Container(
        key: const ValueKey('finder-banner'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDims.s3,
          vertical: AppDims.s2,
        ),
        decoration: BoxDecoration(
          color: colors.successContainer,
          borderRadius: BorderRadius.circular(AppDims.s3),
        ),
        child: Row(
          children: [
            Icon(
              PhosphorIconsRegular.checkCircle,
              color: colors.success,
              size: 20,
            ),
            const SizedBox(width: AppDims.s2),
            Expanded(
              child: Text(
                tr.skAddedBanner(
                  Decimal3.format(s.bannerUnits ?? BigInt.zero),
                  banner,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.success),
              ),
            ),
            Pressable(
              onTap: _cubit.undo,
              child: Text(
                tr.skUndo,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: colors.background,
        body: Column(
          children: [
            Expanded(
              child: AppNavBarOverlay(
                navBar: SettingsNavBar(
                  backLabel: tr.cancel,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                child: NavBarScrollInset(
                  child: CustomScrollView(
                    clipBehavior: Clip.none,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDims.s4,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: AppLargeTitle(title: tr.stAddStock),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: BlocBuilder<StockFinderCubit, StockFinderState>(
                          buildWhen: (p, c) =>
                              p.banner != c.banner ||
                              p.bannerUnits != c.bannerUnits,
                          builder: (context, s) => _banner(context, s),
                        ),
                      ),
                      // Slides away on scroll down, returns on any scroll up.
                      SliverPersistentHeader(
                        pinned: false,
                        floating: true,
                        delegate: _SearchHeaderDelegate(
                          background: colors.background,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppDims.s4,
                              0,
                              AppDims.s4,
                              8,
                            ),
                            child: AppSearchField(
                              controller: _search,
                              focusNode: _focus,
                              hint: tr.pcSearchHint,
                              debounce: const Duration(milliseconds: 250),
                              onChanged: _cubit.onQuery,
                              onSubmitted: _cubit.onQuery,
                              actionIcon: PhosphorIconsRegular.scan,
                              onAction: _scan,
                            ),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDims.s4,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate(
                              _children(context, s),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            BlocBuilder<StockFinderCubit, StockFinderState>(
              buildWhen: (p, c) => p.added != c.added,
              builder: (context, s) {
                if (s.added.isEmpty) return const SizedBox.shrink();
                return Container(
                  key: const ValueKey('finder-tray'),
                  padding: EdgeInsets.fromLTRB(
                    AppDims.s4,
                    AppDims.s3,
                    AppDims.s4,
                    bottom + AppDims.s3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.added.length == 1
                                  ? tr.skProductAdded
                                  : tr.skProductsAdded('${s.added.length}'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              tr.skUnitsTotal(Decimal3.format(s.totalUnits)),
                              style: TextStyle(color: colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: AppButton.wide(
                          label: tr.skDone,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Fixed-height host for the search row so it can float.
class _SearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Color background;
  final Widget child;

  const _SearchHeaderDelegate({required this.background, required this.child});

  static const double _height = 46;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(color: background, child: child);

  @override
  bool shouldRebuild(covariant _SearchHeaderDelegate old) =>
      old.background != background || old.child != child;
}
