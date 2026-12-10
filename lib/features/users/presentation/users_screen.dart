import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/nav_shell.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/user_form_screen.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_row.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_states.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsersScreen extends StatefulWidget {
  /// True when pushed as its own route (back pops); false when it is a shell
  /// feature (back goes to More).
  final bool isWithAppbar;

  const UsersScreen({super.key, this.isWithAppbar = false});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<UserBloc>().add(const OnUserInitial());
  }

  Future<void> _refresh() async {
    final bloc = context.read<UserBloc>();
    bloc.add(const OnUserInitial(silent: true));
    try {
      await bloc.stream
          .firstWhere(
            (s) =>
                s.userStatus == UserStatus.failure ||
                s.userStatus == UserStatus.success,
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Timed out: let the control settle, current data stays on screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final bottomInset = widget.isWithAppbar
        ? MediaQuery.viewPaddingOf(context).bottom + ds.space.xl
        : NavShell.contentHeight +
              MediaQuery.viewPaddingOf(context).bottom +
              ds.space.lg;
    final addButton = DsButton.neutral(
      icon: PhosphorIconsBold.plus,
      semanticLabel: tr.tmEmptyAction,
      size: DsButtonSize.md,
      isElevated: true,
      onPressed: () => openUserForm(context),
    );

    Widget body(ScrollController? controller) =>
        BlocBuilder<UserBloc, UserState>(
          buildWhen: (prev, curr) =>
              prev.userStatus != curr.userStatus ||
              prev.userList != curr.userList ||
              prev.responseError != curr.responseError,
          builder: (context, state) => CustomScrollView(
            controller: controller,
            clipBehavior: Clip.none,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverRefreshControl(onRefresh: _refresh),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  ds.space.md,
                  DsPage.contentTop(context),
                  ds.space.md,
                  bottomInset,
                ),
                sliver: SliverToBoxAdapter(child: _content(state)),
              ),
            ],
          ),
        );

    if (widget.isWithAppbar) {
      return DsPage.pushed(
        title: tr.tmTitle,
        showTitle: false,
        trailing: addButton,
        child: Builder(builder: (context) => body(null)),
      );
    }

    return DsPage.tab(
      title: tr.tmTitle,
      trailing: addButton,
      bodyBuilder: (context, controller) => body(controller),
    );
  }

  Widget _content(UserState state) {
    final tr = context.tr;
    final ds = context.ds;
    final loading =
        state.userStatus == UserStatus.initial ||
        state.userStatus == UserStatus.loading;

    final Widget child;
    String? subtitle;

    if (loading) {
      child = const UserSkeleton();
    } else if (state.userStatus == UserStatus.failure) {
      child = UserStateCard(
        icon: PhosphorIconsRegular.wifiSlash,
        tone: UserStateTone.danger,
        title: tr.tmErrorTitle,
        body: state.responseError ?? tr.pcErrorBody,
        actionLabel: tr.retry,
        onAction: () => context.read<UserBloc>().add(const OnUserInitial()),
      );
    } else if (state.userList.isEmpty) {
      child = UserStateCard(
        icon: PhosphorIconsRegular.usersThree,
        title: tr.tmEmptyTitle,
        body: tr.tmEmptyBody,
        actionLabel: tr.tmEmptyAction,
        onAction: () => openUserForm(context),
      );
    } else {
      final active = state.userList.where((u) => u.isActiveUser).toList();
      subtitle = tr.tmCount(active.length);
      final managers = active.where((u) => u.isManager).toList();
      final cashiers = active.where((u) => !u.isManager).toList();
      final inactive = state.userList.where((u) => !u.isActiveUser).toList();
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space(10),
        children: [
          if (managers.isNotEmpty)
            UserListGroup(title: tr.tmManagers, users: managers),
          if (cashiers.isNotEmpty)
            UserListGroup(title: tr.tmCashiers, users: cashiers),
          if (inactive.isNotEmpty)
            UserListGroup(title: tr.tmInactive, users: inactive),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.xs,
      children: [
        DsLargeTitle(title: tr.tmTitle, subtitle: subtitle),
        child,
      ],
    );
  }
}
