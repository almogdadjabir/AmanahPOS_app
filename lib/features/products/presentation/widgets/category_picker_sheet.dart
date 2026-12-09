import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/domain/category_search_filter.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Result of the picker. [category] null means "General" (no explicit
/// category; created automatically when the product is saved).
class CategoryChoice {
  final CategoryData? category;
  const CategoryChoice(this.category);
}

/// Category sheet with an inline "new category" row at the top. The same field
/// type-aheads over the existing categories (see [filterCategoriesBySearch]).
/// [allowGeneral] false hides the "General" option (an existing product must
/// keep a real category). Returns null when dismissed.
Future<CategoryChoice?> showProductCategoryPicker(
  BuildContext context, {
  required ProductBloc bloc,
  required String? selectedId,
  bool allowGeneral = true,
}) {
  return showDsSheet<CategoryChoice>(
    context,
    builder: (sheetContext) => BlocProvider.value(
      value: bloc,
      child: _CategoryPickerSheet(
        selectedId: selectedId,
        allowGeneral: allowGeneral,
      ),
    ),
  );
}

class _CategoryPickerSheet extends StatefulWidget {
  final String? selectedId;
  final bool allowGeneral;
  const _CategoryPickerSheet({
    required this.selectedId,
    required this.allowGeneral,
  });

  @override
  State<_CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<_CategoryPickerSheet> {
  // Apple's two detents: opens part way, drags up to nearly full.
  static const double _medium = 0.6;
  static const double _large = 0.95;

  final _nameCtrl = TextEditingController();
  final _sheet = DraggableScrollableController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The keyboard would leave no room for the list at the medium height.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _sheet.isAttached && _sheet.size < _large) {
          _sheet.animateTo(
            _large,
            duration: const Duration(milliseconds: 350),
            curve: DsMotion.sheet,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _sheet.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  bool get _canAdd => _nameCtrl.text.trim().isNotEmpty && !_creating;

  Future<void> _create() async {
    if (!_canAdd) return;
    setState(() => _creating = true);

    final completer = Completer<CategoryData?>();
    context.read<ProductBloc>().add(
      OnCreateProductCategory(name: _nameCtrl.text, completer: completer),
    );
    final created = await completer.future;

    if (!mounted) return;

    if (created == null) {
      setState(() => _creating = false);
      GlobalSnackBar.show(
        message: context.tr.somethingWentWrong,
        isError: true,
      );
      return;
    }

    Navigator.of(context).pop(CategoryChoice(created));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final all = context.select<ProductBloc, List<CategoryData>>(
      (bloc) => bloc.state.categories,
    );
    final categories = filterCategoriesBySearch(all, _nameCtrl.text);
    final showGeneral =
        widget.allowGeneral &&
        filterCategoriesBySearch([
          CategoryData(name: tr.generalCategory),
        ], _nameCtrl.text).isNotEmpty;

    // The keyboard's room is taken outside the sheet, so its heights are
    // fractions of what is left above the keyboard and nothing overflows.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: DraggableScrollableSheet(
          controller: _sheet,
          expand: false,
          snap: true,
          // Without this only the two ends snap, and a small scroll would fall
          // back to the minimum, which closes the sheet.
          snapSizes: const [_medium],
          initialChildSize: _medium,
          minChildSize: 0.4,
          maxChildSize: _large,
          builder: (context, scroll) => DsOverlay(
            title: tr.category,
            trailing: DsButton.neutral(
              onPressed: () => Navigator.of(context).pop(),
              icon: PhosphorIconsBold.x,
              semanticLabel: tr.cancel,
              size: DsButtonSize.md,
            ),
            padBottom: 0,
            gap: ds.space.xs,
            fadeTop: true,
            search: Row(
              spacing: ds.space.xs,
              children: [
                Expanded(
                  child: DsSearchField(
                    controller: _nameCtrl,
                    placeholder: tr.pfCategoryNameHint,
                    showSearchIcon: false,
                    onSubmitted: (_) => _create(),
                  ),
                ),
                if (_canAdd || _creating)
                  DsButton.ghost(
                    label: tr.add,
                    isLoading: _creating,
                    onPressed: _canAdd ? _create : () {},
                  ),
              ],
            ),
            child: ListView(
              controller: scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                0,
                ds.space.md,
                ds.space.md,
              ),
              children: [
                DsList(
                  hasDivider: true,
                  children: [
                    if (showGeneral)
                      DsListItem(
                        onTap: () => Navigator.of(
                          context,
                        ).pop(const CategoryChoice(null)),
                        trailing: DsListTrailing(
                          variant: DsListTrailingVariant.radio,
                          selected: widget.selectedId == null,
                        ),
                        child: DsListText.twoLine(
                          tr.generalCategory,
                          twoLineType: DsListTextTwoLineType.labelText,
                          subtitle: tr.pfGeneralHint,
                        ),
                      ),
                    for (final category in categories)
                      DsListItem(
                        onTap: () =>
                            Navigator.of(context).pop(CategoryChoice(category)),
                        trailing: DsListTrailing(
                          variant: DsListTrailingVariant.radio,
                          selected: widget.selectedId == category.id,
                        ),
                        child: DsListText.oneLine(
                          category.name?.trim().isNotEmpty == true
                              ? category.name!.trim()
                              : tr.category,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
