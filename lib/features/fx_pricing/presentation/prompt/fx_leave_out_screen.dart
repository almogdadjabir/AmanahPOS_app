import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'fx_prompt_cubit.dart';

/// Pushes the "Leave out" picker. The choice is written to [cubit] on Done.
Future<void> openFxLeaveOut(
  BuildContext context,
  FxPromptCubit cubit, {
  FxPickerSource? picker,
}) => Navigator.of(context).push(
  motionPageRoute(
    BlocProvider.value(
      value: cubit,
      child: FxLeaveOutScreen(picker: picker ?? LocalFxPickerSource(getIt())),
    ),
  ),
);

/// Categories | Products checklists of what keeps its price this time only.
class FxLeaveOutScreen extends StatefulWidget {
  const FxLeaveOutScreen({super.key, required this.picker});

  final FxPickerSource picker;

  @override
  State<FxLeaveOutScreen> createState() => _FxLeaveOutScreenState();
}

class _FxLeaveOutScreenState extends State<FxLeaveOutScreen> {
  int _tab = 0;
  late final Set<String> _categories;
  late final Set<String> _products;
  List<FxPickCategory>? _cats;
  List<FxPickProduct>? _prods;

  @override
  void initState() {
    super.initState();
    final ex = context.read<FxPromptCubit>().state.exclusions;
    _categories = {...ex.categoryIds};
    _products = {...ex.productIds};
    widget.picker.categories().then((v) {
      if (mounted) setState(() => _cats = v);
    });
    widget.picker.products().then((v) {
      if (mounted) setState(() => _prods = v);
    });
  }

  int get _count => _categories.length + _products.length;

  void _done() {
    context.read<FxPromptCubit>().setExclusions(
      FxExclusions(productIds: {..._products}, categoryIds: {..._categories}),
    );
    Navigator.of(context).pop();
  }

  void _toggle(Set<String> set, String id) => setState(() {
    if (!set.remove(id)) set.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    return DsPage.pushed(
      title: tr.fxLeaveOutTitle,
      trailing: DsButton.ghost(label: tr.fxDone, onPressed: _done),
      dock: KitDock(
        label: _count == 0 ? tr.fxDone : tr.fxDoneLeft('$_count'),
        onPressed: _done,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          DsPage.contentTop(context),
          ds.space.md,
          ds.space(140),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                ds.space(4),
                ds.space(2),
                ds.space(4),
                ds.space(12),
              ),
              child: KitText(
                tr.fxLeaveOutIntro,
                size: 15,
                color: ds.color.globalForegroundSecondary,
              ),
            ),
            DsSegmentedControl(
              segments: [
                DsSegment(tr.fxTabCategories),
                DsSegment(tr.fxTabProducts),
              ],
              selectedIndex: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            SizedBox(height: ds.space(10)),
            if (_tab == 0) _categoriesCard(context) else _productsCard(context),
          ],
        ),
      ),
    );
  }

  Widget _categoriesCard(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final list = _cats;
    if (list == null) return const SizedBox.shrink();
    return KitCard(
      dividerStart: 52,
      children: [
        for (final c in list)
          if (c.neverFollows)
            Opacity(
              opacity: 0.55,
              child: KitRow(
                title: c.name,
                subtitle: tr.fxNeverFollows,
                leading: Container(
                  width: ds.space(24),
                  height: ds.space(24),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ds.color.globalBackgroundElevated,
                  ),
                  child: DsIcon(
                    PhosphorIconsRegular.lock,
                    size: ds.space(14),
                    color: ds.color.globalForegroundSecondary,
                  ),
                ),
              ),
            )
          else
            KitRow(
              title: c.name,
              subtitle: tr.fxProductsCount('${c.productCount}'),
              leading: KitCheck(_categories.contains(c.id)),
              onTap: () => _toggle(_categories, c.id),
            ),
      ],
    );
  }

  Widget _productsCard(BuildContext context) {
    final list = _prods;
    if (list == null) return const SizedBox.shrink();
    return KitCard(
      dividerStart: 52,
      children: [
        for (final p in list)
          KitRow(
            title: p.name,
            leading: KitCheck(_products.contains(p.id)),
            onTap: () => _toggle(_products, p.id),
          ),
      ],
    );
  }
}
