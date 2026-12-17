import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/debts/data/debt_reader.dart';
import 'package:amana_pos/features/debts/domain/debt.dart';
import 'package:amana_pos/features/debts/presentation/customer_debt_section.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/features/customers/domain/repositories/customer_repository.dart';
import 'package:amana_pos/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:amana_pos/features/customers/presentation/customer_form_screen.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_row.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_states.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/nav_shell.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomersScreen extends StatefulWidget {
  /// True when pushed from More: shows Back and no tab bar underneath.
  final bool isWithAppbar;

  /// Defaults to the app's own.
  final DebtReader? debts;

  const CustomersScreen({super.key, this.isWithAppbar = false, this.debts});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _ownCtrl = ScrollController();
  ScrollController? _bound;
  final _searchCtrl = TextEditingController();

  StreamSubscription<List<Debtor>>? _debtorsSub;
  StreamSubscription<BusinessFeatures>? _featuresSub;

  /// Everyone who owes money, biggest first.
  List<Debtor> _debtors = const [];
  bool _onAccount = true;

  /// The Owes chip is on.
  bool _owesOnly = false;

  bool _initialized = false;
  bool _isRequestingMore = false;
  Timer? _loadMoreTimer;

  @override
  void initState() {
    super.initState();
    if (getIt.isRegistered<BusinessFeaturesService>()) {
      final features = getIt<BusinessFeaturesService>();
      _onAccount = features.current.onAccount;
      _featuresSub = features.changes.listen((f) {
        if (!mounted) return;
        setState(() {
          _onAccount = f.onAccount;
          if (!_onAccount) _owesOnly = false;
        });
      });
    }
    final reader =
        widget.debts ??
        (getIt.isRegistered<DebtReader>() ? getIt<DebtReader>() : null);
    _debtorsSub = reader?.watchDebtors().listen((list) {
      if (mounted) setState(() => _debtors = list);
    }, onError: (_) {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<CustomersBloc>().add(const OnCustomersInitial());
  }

  @override
  void dispose() {
    _loadMoreTimer?.cancel();
    _debtorsSub?.cancel();
    _featuresSub?.cancel();
    _bound?.removeListener(_onScroll);
    _ownCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _bind(ScrollController controller) {
    if (identical(_bound, controller)) return;
    _bound?.removeListener(_onScroll);
    _bound = controller..addListener(_onScroll);
  }

  void _onScroll() {
    final controller = _bound;
    if (controller == null || !controller.hasClients) return;

    if (_owesOnly) return;
    final state = context.read<CustomersBloc>().state;
    if (!state.hasMorePages) return;
    if (state.status == CustomersStatus.loading) return;
    if (state.status == CustomersStatus.loadingMore) return;
    if (_isRequestingMore) return;

    final position = controller.position;
    if (position.pixels < position.maxScrollExtent - 260) return;

    _isRequestingMore = true;
    context.read<CustomersBloc>().add(const OnLoadMoreCustomers());

    _loadMoreTimer?.cancel();
    _loadMoreTimer = Timer(const Duration(milliseconds: 500), () {
      _isRequestingMore = false;
    });
  }

  Future<void> _refresh() async {
    final done = Completer<void>();
    context.read<CustomersBloc>().add(
      OnCustomersInitial(silent: true, done: done),
    );
    try {
      await done.future.timeout(const Duration(seconds: 10));
    } catch (_) {
      // Timed out: the control settles, current rows stay on screen.
    }
  }

  void _setFilter(CustomerActiveFilter filter) {
    setState(() => _owesOnly = false);
    context.read<CustomersBloc>().add(OnCustomerFilterChanged(filter));
    if (_bound?.hasClients ?? false) _bound!.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final canManage = !context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isCashier,
    );
    final addButton = DsButton.neutral(
      icon: PhosphorIconsBold.plus,
      semanticLabel: tr.cuEmptyAction,
      size: DsButtonSize.md,
      isElevated: true,
      onPressed: () => openCustomerForm(context),
    );

    Widget body(ScrollController controller) {
      _bind(controller);
      final ds = context.ds;
      final bottomInset =
          (widget.isWithAppbar ? 0 : NavShell.contentHeight) +
          MediaQuery.viewPaddingOf(context).bottom +
          ds.space.xl;

      return BlocBuilder<CustomersBloc, CustomersState>(
        builder: (context, state) =>
            _list(context, state, canManage, bottomInset, controller),
      );
    }

    if (widget.isWithAppbar) {
      return DsPage.pushed(
        title: tr.cuTitle,
        trailing: addButton,
        child: body(_ownCtrl),
      );
    }

    return DsPage.tab(
      title: tr.cuTitle,
      trailing: addButton,
      bodyBuilder: (context, controller) => body(controller),
    );
  }

  Widget _list(
    BuildContext context,
    CustomersState state,
    bool canManage,
    double bottomInset,
    ScrollController controller,
  ) {
    final ds = context.ds;
    final tr = context.tr;

    final loading =
        state.status == CustomersStatus.initial ||
        state.status == CustomersStatus.loading;
    final failed = state.status == CustomersStatus.failure;
    final visible = state.visibleCustomers;
    final plainActive =
        state.filter == CustomerActiveFilter.active && !state.isSearching;
    final debtors = _onAccount ? _debtors : const <Debtor>[];
    // Stays while it is on, so the user can leave it.
    final owesChip = _onAccount && (debtors.isNotEmpty || _owesOnly);
    // The chips only make sense once there is something to filter, or when
    // another chip than the first is on (so the user can leave it).
    final showChips =
        (canManage || owesChip) &&
        !(plainActive &&
            !_owesOnly &&
            debtors.isEmpty &&
            (loading || failed || visible.isEmpty));
    final owes = {for (final d in debtors) d.customerId: d.balance};

    final Widget body;
    if (_owesOnly) {
      body = _OwesList(debtors: debtors, query: _searchCtrl.text);
    } else if (loading) {
      body = const CustomerSkeleton();
    } else if (failed && visible.isEmpty) {
      body = CustomerStateCard(
        icon: PhosphorIconsRegular.wifiSlash,
        tone: CustomerStateTone.danger,
        title: tr.cuErrorTitle,
        body: tr.cuErrorBody,
        actionLabel: tr.retry,
        onAction: () =>
            context.read<CustomersBloc>().add(const OnCustomersInitial()),
      );
    } else if (visible.isEmpty) {
      if (state.isSearching) {
        body = CustomerStateCard(
          icon: PhosphorIconsRegular.magnifyingGlass,
          title: tr.customersNoMatchTitle,
          body: tr.customersNoMatchMsg(state.searchQuery),
        );
      } else if (state.filter == CustomerActiveFilter.inactive) {
        body = CustomerStateCard(
          icon: PhosphorIconsRegular.addressBook,
          title: tr.customersEmptyInactive,
          body: tr.customersEmptyInactiveMsg,
        );
      } else {
        body = CustomerStateCard(
          icon: PhosphorIconsRegular.addressBook,
          title: tr.cuEmptyTitle,
          body: tr.cuEmptyBody,
          actionLabel: tr.cuEmptyAction,
          onAction: () => openCustomerForm(context),
        );
      }
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomerListGroups(
            customers: visible,
            canManage: canManage,
            grouped: plainActive,
            owes: owes,
          ),
          if (state.status == CustomersStatus.loadingMore)
            Padding(
              padding: EdgeInsets.symmetric(vertical: ds.space.xl),
              child: const Center(child: DsSpinner()),
            ),
        ],
      );
    }

    final showCount = !_owesOnly && !loading && !failed && visible.isNotEmpty;
    final countText = state.filter == CustomerActiveFilter.inactive
        ? tr.cuCountInactive(state.totalCount)
        : tr.cuCount(state.totalCount);
    final horizontal = EdgeInsets.symmetric(horizontal: ds.space.md);

    return CustomScrollView(
      clipBehavior: Clip.none,
      controller: controller,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _refresh),
        SliverPadding(
          padding: EdgeInsets.only(top: DsPage.contentTop(context)),
          sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
        ),
        if (!widget.isWithAppbar)
          SliverPadding(
            key: const ValueKey('title'),
            padding: horizontal,
            sliver: SliverToBoxAdapter(child: DsLargeTitle(title: tr.cuTitle)),
          ),
        SliverPadding(
          key: const ValueKey('search'),
          padding: horizontal,
          sliver: SliverToBoxAdapter(
            child: DsSearchField(
              controller: _searchCtrl,
              placeholder: tr.cuSearch,
              placeholderColor: ds.color.globalForegroundSecondary,
              onChanged: (q) {
                context.read<CustomersBloc>().add(OnCustomerSearchChanged(q));
                if (_owesOnly) setState(() {});
              },
            ),
          ),
        ),
        if (showChips)
          SliverPadding(
            key: const ValueKey('chips'),
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              ds.space.sm,
              ds.space.md,
              ds.space.xs,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                spacing: ds.space.xs,
                children: [
                  DsChip.common(
                    tr.cuChipAll,
                    outlined: true,
                    selected:
                        !_owesOnly &&
                        state.filter == CustomerActiveFilter.active,
                    onTap: () => _setFilter(CustomerActiveFilter.active),
                  ),
                  if (owesChip)
                    DsChip.common(
                      tr.cuOwesChip(debtors.length),
                      outlined: true,
                      selected: _owesOnly,
                      onTap: () {
                        setState(() => _owesOnly = true);
                        if (_bound?.hasClients ?? false) _bound!.jumpTo(0);
                      },
                    ),
                  if (canManage)
                    DsChip.common(
                      tr.cuChipInactive,
                      outlined: true,
                      selected:
                          !_owesOnly &&
                          state.filter == CustomerActiveFilter.inactive,
                      onTap: () => _setFilter(CustomerActiveFilter.inactive),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          key: const ValueKey('body'),
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            showChips ? 0 : ds.space.sm,
            ds.space.md,
            bottomInset,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs,
              children: [
                if (showCount)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: ds.space.xs2,
                      vertical: ds.space.xs,
                    ),
                    child: KitText(
                      countText,
                      size: 15,
                      color: ds.color.globalForegroundSecondary,
                    ),
                  ),
                body,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The Owes chip: the total, then everyone who owes, biggest first. Includes
/// deactivated customers, since the money is still owed.
class _OwesList extends StatefulWidget {
  final List<Debtor> debtors;
  final String query;

  const _OwesList({required this.debtors, required this.query});

  @override
  State<_OwesList> createState() => _OwesListState();
}

class _OwesListState extends State<_OwesList> {
  DebtAge? _age;
  bool _oldestFirst = false;

  List<Debtor> get debtors => widget.debtors;
  String get query => widget.query;

  int _days(Debtor d) =>
      d.since == null ? 0 : getIt<BusinessClock>().daysAgo(d.since!);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    if (debtors.isEmpty) {
      return DsEmptyView(
        icon: PhosphorIconsRegular.notebook,
        title: tr.dtNoDebts,
      );
    }

    final counts = {for (final a in DebtAge.values) a: 0};
    for (final d in debtors) {
      if (d.since != null) {
        final a = DebtAge.ofDays(_days(d));
        counts[a] = counts[a]! + 1;
      }
    }
    final shown = [
      for (final d in debtors)
        if (customerMatches(query, name: d.name, phone: d.phone) &&
            (_age == null ||
                (d.since != null && DebtAge.ofDays(_days(d)) == _age)))
          d,
    ];
    if (_oldestFirst) {
      shown.sort((a, b) {
        if (a.since == null || b.since == null) {
          return a.since == null ? (b.since == null ? 0 : 1) : -1;
        }
        return a.since!.compareTo(b.since!);
      });
    }
    String ageLabel(DebtAge a) => switch (a) {
      DebtAge.under7 => tr.dtAgeUnder7,
      DebtAge.from7to30 => tr.dtAge7to30,
      DebtAge.from31to60 => tr.dtAge31to60,
      DebtAge.over60 => tr.dtAgeOver60,
    };
    final total = debtors.fold<BigInt>(BigInt.zero, (a, d) => a + d.balance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.sm,
      children: [
        DecoratedBox(
          decoration: kitCardDecoration(context),
          child: Padding(
            padding: EdgeInsetsDirectional.all(ds.space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ds.space.xs2,
              children: [
                KitText(
                  tr.cuOwesTitle,
                  size: 15,
                  color: ds.color.globalForegroundSecondary,
                ),
                KitAmount(
                  value: debtNumber(total),
                  unit: tr.shUnit,
                  size: 28,
                  unitSize: 14,
                  unitColor: ds.color.globalForegroundSecondary,
                ),
                KitText(
                  tr.cuOwesCount(debtors.length),
                  size: 13,
                  color: ds.color.globalForegroundSecondary,
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: ds.space.xs,
          runSpacing: ds.space.xs,
          children: [
            DsChip.common(
              tr.dtAgeAll,
              selected: _age == null,
              onTap: () => setState(() => _age = null),
            ),
            for (final a in DebtAge.values)
              if (counts[a]! > 0)
                DsChip.common(
                  '${ageLabel(a)} (${counts[a]})',
                  selected: _age == a,
                  onTap: () => setState(() => _age = _age == a ? null : a),
                ),
            DsChip.common(
              tr.dtOldestFirst,
              selected: _oldestFirst,
              onTap: () => setState(() => _oldestFirst = !_oldestFirst),
            ),
          ],
        ),
        if (shown.isEmpty)
          DsEmptyView(
            icon: PhosphorIconsRegular.magnifyingGlass,
            title: tr.customersNoMatchTitle,
            message: tr.customersNoMatchMsg(query),
          )
        else
          KitCard(children: [for (final d in shown) _debtorRow(context, d)]),
      ],
    );
  }

  Widget _debtorRow(BuildContext context, Debtor d) {
    final tr = context.tr;
    final customer = CustomerData(
      id: d.customerId,
      name: d.name,
      phone: d.phone,
      isActive: !d.inactive,
    );
    final since = d.since;

    return KitRow(
      onTap: () => openCustomerDetail(context, customer),
      leading: CustomerAvatar(customer: customer, inactive: d.inactive),
      title: d.name,
      subtitle: since == null
          ? null
          : tr.cuOwesDays(getIt<BusinessClock>().daysAgo(since)),
      pill: d.inactive ? KitPill(tr.cuInactiveTag) : null,
      trailing: CustomerOwesTrailing(owes: d.balance),
    );
  }
}
