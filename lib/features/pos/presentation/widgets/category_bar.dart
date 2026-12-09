import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/category_chip.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Category filter for the sell screen.
///
/// Collapsed: one scrolling row of chips (full names, never truncated) with
/// a toggle pinned at the end. Expanded: every category as a wrapping grid,
/// long names wrap onto several lines. Picking a category selects it and
/// folds the grid back.
class CategoryBar extends StatefulWidget {
  const CategoryBar({super.key});

  @override
  State<CategoryBar> createState() => _CategoryBarState();
}

class _CategoryBarState extends State<CategoryBar> {
  bool _expanded = false;

  static const Duration _reveal = Duration(milliseconds: 350);

  final _scroll = ScrollController();
  final _chipKeys = <String?, GlobalKey>{};
  (String?, bool)? _revealed;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the selected chip to the middle of the row. It drives this row
  /// only: `Scrollable.ensureVisible` would also move the keypad/items pager.
  /// A finger on the row takes over mid-animation.
  void _revealSelected(String? id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _chipKeys[id]?.currentContext?.findRenderObject();
      if (!mounted || box == null || !_scroll.hasClients) return;
      _scroll.position.ensureVisible(
        box,
        alignment: 0.5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _reveal,
        curve: DsMotion.sheet,
      );
    });
  }

  void _select(String? id) {
    HapticFeedback.selectionClick();
    context.read<PosBloc>().add(PosCategoryChanged(id));
    if (_expanded) setState(() => _expanded = false);
  }

  List<_Entry> _entries(List<CategoryData> categories) => [
    _Entry(
      key: const ValueKey('pos_category_all'),
      id: null,
      label: context.tr.posAllCategory,
    ),
    for (var i = 0; i < categories.length; i++)
      _Entry(
        key: ValueKey('pos_category_${categories[i].id ?? i + 1}'),
        id: categories[i].id,
        label: categories[i].name?.trim().isNotEmpty == true
            ? categories[i].name!.trim()
            : 'Category',
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final categories = context.select<ProductBloc, List<CategoryData>>(
      (bloc) => bloc.state.categories,
    );
    final selectedId = context.select<PosBloc, String?>(
      (bloc) => bloc.state.selectedCategoryId,
    );

    if (categories.isEmpty) return const SizedBox.shrink();

    if (_revealed != (selectedId, _expanded)) {
      _revealed = (selectedId, _expanded);
      if (!_expanded) _revealSelected(selectedId);
    }

    final ds = context.ds;
    final entries = _entries(categories);
    final toggle = _ExpandToggle(
      expanded: _expanded,
      onTap: () => setState(() => _expanded = !_expanded),
    );

    Widget chip(_Entry e, {required bool wrap}) => CategoryChip(
      key: e.key,
      label: e.label,
      selected: selectedId == e.id,
      wrap: wrap,
      onTap: () => _select(e.id),
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: DsMotion.fade,
      alignment: AlignmentDirectional.topStart,
      child: _expanded
          ? ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.4,
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: ds.space.md,
                  bottom: ds.space.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        key: const ValueKey('pos_category_grid'),
                        child: Wrap(
                          spacing: ds.space.xs,
                          runSpacing: ds.space.xs,
                          children: [
                            for (final e in entries) chip(e, wrap: true),
                          ],
                        ),
                      ),
                    ),
                    toggle,
                  ],
                ),
              ),
            )
          : SizedBox(
              height: ds.space(44),
              child: Row(
                children: [
                  Expanded(
                    // Not a lazy list: every chip has to exist to be
                    // scrolled to.
                    child: SingleChildScrollView(
                      controller: _scroll,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsetsDirectional.fromSTEB(
                        ds.space.md,
                        0,
                        ds.space.xs,
                        ds.space.sm,
                      ),
                      child: Row(
                        spacing: ds.space.xs,
                        children: [
                          for (final e in entries)
                            KeyedSubtree(
                              key: _chipKeys.putIfAbsent(e.id, GlobalKey.new),
                              child: chip(e, wrap: false),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsetsDirectional.only(bottom: ds.space.sm),
                    child: toggle,
                  ),
                ],
              ),
            ),
    );
  }
}

class _Entry {
  const _Entry({required this.key, required this.id, required this.label});

  final Key key;
  final String? id;
  final String label;
}

class _ExpandToggle extends StatelessWidget {
  const _ExpandToggle({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return Semantics(
      button: true,
      label: expanded ? tr.posCategoriesCollapse : tr.posCategoriesExpand,
      child: DsPressable(
        key: const ValueKey('pos_category_expand'),
        onPressed: onTap,
        excludeFromSemantics: true,
        child: SizedBox(
          width: ds.space(44),
          height: ds.space(32),
          child: Center(
            child: DsIcon(
              expanded
                  ? PhosphorIconsRegular.caretUp
                  : PhosphorIconsRegular.caretDown,
              size: 18,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
