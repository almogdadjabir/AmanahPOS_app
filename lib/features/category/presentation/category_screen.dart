import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:amana_pos/features/category/presentation/category_form_screen.dart';
import 'package:amana_pos/features/category/presentation/widgets/category_row.dart';
import 'package:amana_pos/features/category/presentation/widgets/category_states.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/nav_shell.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CategoriesScreen extends StatefulWidget {
  /// True when pushed from More: Back pops, no tab bar underneath.
  final bool isWithAppbar;

  const CategoriesScreen({super.key, this.isWithAppbar = false});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  bool _initialized = false;
  final ScrollController _pushedCtrl = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<CategoryBloc>().add(const OnCategoryInitial());
  }

  @override
  void dispose() {
    _pushedCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final bloc = context.read<CategoryBloc>()
      ..add(const OnCategoryInitial(force: true))
      ..add(const OnCategoriesSyncRequested());
    try {
      // A local re-read (SQLite); an unchanged list emits nothing.
      await bloc.stream
          .firstWhere(
            (s) =>
                s.categoryStatus == CategoryStatus.failure ||
                s.categoryStatus == CategoryStatus.success,
          )
          .timeout(const Duration(seconds: 1));
    } catch (_) {
      // Timed out: let the control settle, cached data stays on screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final canEdit = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canEditCatalog,
    );
    final bottomInset =
        (widget.isWithAppbar ? 0 : NavShell.contentHeight) +
        MediaQuery.viewPaddingOf(context).bottom +
        ds.space.lg;

    // Catalog writes are owner/manager only.
    final add = canEdit
        ? DsButton.primary(
            key: const ValueKey('categories-add'),
            icon: PhosphorIconsBold.plus,
            semanticLabel: tr.pfNewCategory,
            size: DsButtonSize.md,
            onPressed: () => openCategoryForm(context),
          )
        : null;

    Widget body(BuildContext context, ScrollController controller) {
      return BlocBuilder<CategoryBloc, CategoryState>(
        buildWhen: (prev, curr) =>
            prev.categoryStatus != curr.categoryStatus ||
            prev.categoryList != curr.categoryList ||
            prev.syncMarks != curr.syncMarks ||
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
                MediaQuery.paddingOf(context).top,
                ds.space.md,
                bottomInset,
              ),
              sliver: SliverToBoxAdapter(
                child: _content(state, canEdit: canEdit),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.isWithAppbar) {
      return DsPage.pushed(
        title: tr.fbCategoriesTitle,
        showTitle: false,
        trailing: add,
        child: Builder(builder: (context) => body(context, _pushedCtrl)),
      );
    }
    return DsPage.tab(
      title: tr.fbCategoriesTitle,
      trailing: add,
      bodyBuilder: body,
    );
  }

  Widget _content(CategoryState state, {required bool canEdit}) {
    final tr = context.tr;
    final loading =
        state.categoryStatus == CategoryStatus.initial ||
        state.categoryStatus == CategoryStatus.loading;

    if (loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsLargeTitle(title: tr.fbCategoriesTitle),
          const CategorySkeleton(),
        ],
      );
    }

    if (state.categoryStatus == CategoryStatus.failure) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsLargeTitle(title: tr.fbCategoriesTitle),
          CategoryStateCard(
            icon: PhosphorIconsRegular.wifiSlash,
            tone: CategoryStateTone.danger,
            title: tr.fbCategoriesErrorTitle,
            body: state.responseError ?? tr.pcErrorBody,
            actionLabel: tr.retry,
            secondaryAction: true,
            onAction: () => context.read<CategoryBloc>().add(
              const OnCategoryInitial(force: true),
            ),
          ),
        ],
      );
    }

    if (state.categoryList.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsLargeTitle(title: tr.fbCategoriesTitle),
          CategoryStateCard(
            icon: PhosphorIconsRegular.stack,
            title: tr.noCategoriesYet,
            body: tr.ctEmptyBody,
            actionLabel: canEdit ? tr.pfNewCategory : null,
            onAction: canEdit ? () => openCategoryForm(context) : null,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsLargeTitle(
          title: tr.fbCategoriesTitle,
          subtitle: tr.ctCountTitle('${state.categoryList.length}'),
        ),
        CategoryListGroup(
          categories: state.categoryList,
          syncMarks: state.syncMarks,
          canEdit: canEdit,
        ),
      ],
    );
  }
}
