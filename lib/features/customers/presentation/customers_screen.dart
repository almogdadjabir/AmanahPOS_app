import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/customers/domain/repositories/customer_repository.dart';
import 'package:amana_pos/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:amana_pos/features/customers/presentation/customer_form_screen.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_row.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_states.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/nav_shell.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomersScreen extends StatefulWidget {
  /// True when pushed from More: shows Back and no tab bar underneath.
  final bool isWithAppbar;

  const CustomersScreen({super.key, this.isWithAppbar = false});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _ownCtrl = ScrollController();
  ScrollController? _bound;
  final _searchCtrl = TextEditingController();

  bool _initialized = false;
  bool _isRequestingMore = false;
  Timer? _loadMoreTimer;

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
    // The chips only make sense once there is something to filter, or when
    // the Inactive chip is on (so the user can leave it).
    final showChips =
        canManage && !(plainActive && (loading || failed || visible.isEmpty));

    final Widget body;
    if (loading) {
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
          ),
          if (state.status == CustomersStatus.loadingMore)
            Padding(
              padding: EdgeInsets.symmetric(vertical: ds.space.xl),
              child: const Center(child: DsSpinner()),
            ),
        ],
      );
    }

    final showCount = !loading && !failed && visible.isNotEmpty;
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
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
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
              onChanged: (q) =>
                  context.read<CustomersBloc>().add(OnCustomerSearchChanged(q)),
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
                    tr.cuChipActive,
                    selected: state.filter == CustomerActiveFilter.active,
                    onTap: () => _setFilter(CustomerActiveFilter.active),
                  ),
                  DsChip.common(
                    tr.cuChipInactive,
                    selected: state.filter == CustomerActiveFilter.inactive,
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
                    child: DsText.subheadline(
                      countText,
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
