import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/category_chip.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';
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

  void _select(String? id) {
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
      duration: AppDims.medium,
      curve: AppDims.ease,
      alignment: AlignmentDirectional.topStart,
      child: _expanded
          ? ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.4,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppDims.s4,
                  bottom: AppDims.s3,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        key: const ValueKey('pos_category_grid'),
                        child: Wrap(
                          spacing: AppDims.s2,
                          runSpacing: AppDims.s2,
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
              height: 44,
              child: Row(
                children: [
                  Expanded(
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppDims.s4,
                        0,
                        AppDims.s2,
                        AppDims.s3,
                      ),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppDims.s2),
                      itemBuilder: (_, i) => Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: chip(entries[i], wrap: false),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      bottom: AppDims.s3,
                    ),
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
    final colors = context.appColors;
    final tr = context.tr;

    return Pressable(
      key: const ValueKey('pos_category_expand'),
      onTap: onTap,
      haptic: true,
      semanticLabel: expanded
          ? tr.posCategoriesCollapse
          : tr.posCategoriesExpand,
      child: SizedBox(
        width: 44,
        height: 32,
        child: Icon(
          expanded
              ? PhosphorIconsRegular.caretUp
              : PhosphorIconsRegular.caretDown,
          size: 18,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}
