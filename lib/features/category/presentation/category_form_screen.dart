import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/common/widgets/image_upload_box.dart';
import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/sync/catalog_support.dart'
    show CatalogValidationException;
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:amana_pos/features/category/presentation/category_detail_screen.dart';
import 'package:amana_pos/features/category/presentation/widgets/category_moves.dart';
import 'package:amana_pos/features/category/presentation/widgets/category_sheet_widgets.dart';
import 'package:amana_pos/features/fx_pricing/presentation/forms/fx_form_data.dart';
import 'package:amana_pos/features/fx_pricing/presentation/forms/fx_form_widgets.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart'
    show ProductData;
import 'package:amana_pos/features/products/presentation/widgets/option_picker_sheet.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_form_widgets.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens the new / edit category screen. [category] null = new category.
/// [fromDetail] is true when the category detail screen sits right under the
/// form, so deleting the category also closes the detail. [bloc] defaults to
/// the one in [context] (the pending-sync screen passes its own).
Future<void> openCategoryForm(
  BuildContext context, {
  CategoryData? category,
  bool fromDetail = false,
  CategoryBloc? bloc,
}) {
  bloc ??= context.read<CategoryBloc>();

  // The list's search keyboard must not pop back when this closes.
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(
        value: bloc,
        child: _CategoryFormScreen(category: category, fromDetail: fromDetail),
      ),
    ),
  );
}

/// Waits for the next finished submit on [bloc] (success or failure).
Future<CategoryState> _nextSubmitResult(CategoryBloc bloc) {
  return bloc.stream.firstWhere(
    (s) =>
        s.submitStatus == CategorySubmitStatus.success ||
        s.submitStatus == CategorySubmitStatus.failure,
  );
}

/// Confirms, deletes and reports the result with a snackbar.
/// Resolves to true when the category was deleted.
Future<bool> confirmDeleteCategory(
  BuildContext context,
  CategoryData category, {
  Future<List<ProductData>> Function({String? categoryId}) loadProducts =
      loadMovableProducts,
}) async {
  final tr = context.tr;
  final bloc = context.read<CategoryBloc>();
  final id = category.id?.trim();
  final name = category.name?.trim();
  final displayName = name?.isNotEmpty == true ? name! : tr.category;

  if (id == null || id.isEmpty) {
    GlobalSnackBar.show(message: tr.invalidCategory, isError: true);
    return false;
  }

  // With products and somewhere to put them, ask where they go. A failed
  // lookup is NOT "no products": retry or stop, never fall through to a
  // plain delete.
  List<String> productIds;
  while (true) {
    try {
      productIds = [
        for (final p in await loadProducts(categoryId: id))
          if (p.id != null) p.id!,
      ];
      break;
    } catch (_) {
      if (!context.mounted) return false;
      final retry = await showDsConfirmSheet(
        context,
        title: tr.p3LookupFailedTitle,
        message: tr.p3LookupFailedBody(displayName),
        confirmLabel: tr.retry,
        cancelLabel: tr.cancel,
      );
      if (!retry) return false;
    }
  }
  if (!context.mounted) return false;
  final others = [
    for (final c in bloc.state.categoryList)
      if (c.id != null && c.id != id && c.isActive != false) c,
  ];

  if (productIds.isNotEmpty && others.isNotEmpty) {
    final choice = await _askWhereProductsGo(
      context,
      name: displayName,
      count: productIds.length,
      others: others,
    );
    if (choice == null) return false;
    final target = choice.target;
    if (target != null) {
      final error = await moveProducts(productIds, target);
      if (error != null) {
        GlobalSnackBar.show(
          message: error,
          isError: true,
          isAutoDismiss: false,
        );
        return false;
      }
    }
  } else {
    final confirmed = await showDsConfirmSheet(
      context,
      title: tr.deleteCategoryTitle,
      message: tr.deleteCategoryMessage(displayName),
      confirmLabel: tr.delete,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (!confirmed) return false;
  }

  final result = _nextSubmitResult(bloc);
  bloc.add(OnDeleteCategory(categoryId: id));
  final state = await result;

  if (state.submitStatus == CategorySubmitStatus.success) {
    GlobalSnackBar.show(message: tr.categoryDeletedSuccessfully, isInfo: true);
    return true;
  }

  GlobalSnackBar.show(
    message: state.submitError ?? tr.somethingWentWrong,
    isError: true,
    isAutoDismiss: false,
  );
  return false;
}

/// The delete sheet of a category with products. [target] null = delete and
/// leave them without a category; a null result = cancelled.
Future<({String? target})?> _askWhereProductsGo(
  BuildContext context, {
  required String name,
  required int count,
  required List<CategoryData> others,
}) {
  final tr = context.tr;
  var target = others.first;

  return showKitSheet<({String? target})>(
    context,
    title: tr.caDeleteAsk(name),
    message: tr.caDeleteBody(count),
    children: (sheetContext) => [
      StatefulBuilder(
        builder: (context, setState) => KitCard(
          children: [
            KitValueRow(
              label: tr.caMoveTo,
              value: target.name?.trim() ?? '',
              onTap: () async {
                final picked = await showOptionPicker<String>(
                  context,
                  title: tr.caMoveTo,
                  selected: target.id,
                  options: [
                    for (final c in others)
                      PickerOption(value: c.id!, label: c.name?.trim() ?? ''),
                  ],
                );
                if (picked == null || !context.mounted) return;
                setState(
                  () => target = others.firstWhere((c) => c.id == picked),
                );
              },
            ),
          ],
        ),
      ),
      KitSheetButton(
        label: tr.caMoveDelete,
        negative: true,
        onPressed: () => Navigator.of(sheetContext).pop((target: target.id)),
      ),
      KitSheetButton(
        label: tr.caDeleteKeep,
        white: true,
        negative: true,
        onPressed: () => Navigator.of(sheetContext).pop((target: null)),
      ),
      KitSheetButton(
        label: tr.cancel,
        white: true,
        onPressed: () => Navigator.of(sheetContext).pop(),
      ),
    ],
  );
}

class _CategoryFormScreen extends StatefulWidget {
  final CategoryData? category;
  final bool fromDetail;
  const _CategoryFormScreen({this.category, this.fromDetail = false});

  @override
  State<_CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<_CategoryFormScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _marginCtrl = TextEditingController();

  /// Dollar pricing of the business (null = off, or not loaded yet).
  FxFormData? _fx;
  bool _excluded = false;

  bool _saving = false;
  PickedAppImage? _image;

  bool get _isEdit => widget.category != null;

  String? get _existingImageUrl {
    final c = widget.category;
    for (final u in [c?.image, c?.thumbnailUrl]) {
      final t = u?.trim();
      if (t != null && t.isNotEmpty) return t;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.category?.name?.trim() ?? '';
    _descCtrl.text = widget.category?.description?.trim() ?? '';
    final m = FxPricing.tryParse(widget.category?.fxMarginPct);
    _marginCtrl.text = m == null ? '' : fxPlain(m);
    _excluded = widget.category?.fxExcluded ?? false;
    _nameCtrl.addListener(_refresh);
    _descCtrl.addListener(_refresh);
    _marginCtrl.addListener(_refresh);
    _loadFx();
    // A new category starts with typing its name.
    if (!_isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nameFocus.requestFocus();
      });
    }
  }

  Future<void> _loadFx() async {
    FxFormData? data;
    try {
      data = await fxFormDataLoader();
    } catch (_) {
      data = null;
    }
    if (!mounted) return;
    setState(() => _fx = data);
  }

  @override
  void dispose() {
    _marginCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _marginValid {
    if (_fx == null || _excluded) return true;
    try {
      FxInputs.margin(_marginCtrl.text);
      return true;
    } on CatalogValidationException {
      return false;
    }
  }

  late final String _initialSnapshot = _snapshot();

  String _snapshot() => [
    _nameCtrl.text.trim(),
    _descCtrl.text.trim(),
    _marginCtrl.text.trim(),
    '$_excluded',
    '${_image != null}',
  ].join('\u0001');

  bool get _isDirty => _snapshot() != _initialSnapshot;

  bool get _canSave =>
      CategoryFormValidators.name(context, _nameCtrl.text) == null &&
      _marginValid;

  FxCategoryInput? get _fxInput => _fx == null
      ? null
      : FxCategoryInput(
          marginPct: _marginCtrl.text.trim(),
          excluded: _excluded,
        );

  Future<void> _save() async {
    if (_saving || !_canSave) return;
    final tr = context.tr;
    final bloc = context.read<CategoryBloc>();
    final name = _nameCtrl.text.trim();
    final description = _descCtrl.text.trim();

    final existing = widget.category;
    if (existing != null) {
      final id = existing.id?.trim();
      if (id == null || id.isEmpty) {
        GlobalSnackBar.show(message: tr.invalidCategory, isError: true);
        return;
      }
      FocusScope.of(context).unfocus();
      setState(() => _saving = true);
      final result = _nextSubmitResult(bloc);
      bloc.add(
        OnEditCategory(
          categoryId: id,
          name: name,
          description: description.isEmpty ? null : description,
          image: _image,
          fx: _fxInput,
        ),
      );
      await _finish(result, tr.categoryUpdatedSuccessfully);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final result = _nextSubmitResult(bloc);
    bloc.add(
      OnAddCategory(
        name: name,
        description: description.isEmpty ? null : description,
        image: _image,
        fx: _fxInput,
      ),
    );
    await _finish(result, tr.categoryCreatedSuccessfully);
  }

  Future<void> _finish(Future<CategoryState> result, String success) async {
    final tr = context.tr;
    final state = await result;
    if (!mounted) return;

    if (state.submitStatus == CategorySubmitStatus.success) {
      final navigator = Navigator.of(context);
      final bloc = context.read<CategoryBloc>();
      CategoryData? created;
      if (!_isEdit) {
        for (final c in state.categoryList) {
          if (c.id != null && c.id == state.createdId) created = c;
        }
      }
      // A new category opens, ready for its products.
      if (created != null) {
        navigator.pushReplacement(
          motionPageRoute<void>(
            BlocProvider.value(
              value: bloc,
              child: CategoryDetailScreen(category: created),
            ),
          ),
        );
      } else {
        navigator.pop();
      }
      GlobalSnackBar.show(message: success, isInfo: true);
      return;
    }

    setState(() => _saving = false);
    GlobalSnackBar.show(
      message: state.submitError ?? tr.somethingWentWrong,
      isError: true,
      isAutoDismiss: false,
    );
  }

  Future<void> _delete() async {
    final category = widget.category;
    if (category == null) return;
    final navigator = Navigator.of(context);
    final deleted = await confirmDeleteCategory(context, category);
    if (!deleted || !mounted) return;
    // Back to the list: close this form, and the category detail under it.
    navigator.pop();
    if (widget.fromDetail) navigator.pop();
  }

  List<Widget> _fxSection() {
    final tr = context.tr;
    final ds = context.ds;
    final fx = _fx!;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final w = fx.words(arabic: arabic);
    return [
      DsGap.v(ds.space(10)),
      Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          ds.space(16),
          ds.space(6),
          ds.space(16),
          ds.space(2),
        ),
        child: KitText(
          tr.fxSectionTitle(w.title, w.short).toUpperCase(),
          size: 13,
          color: ds.color.globalForegroundSecondary,
        ),
      ),
      if (_excluded)
        FxLockedCard(
          children: [
            FxFieldRow(
              label: tr.fxProfit,
              unit: '%',
              muted: true,
              flat: true,
              child: KitText(
                tr.fxNotUsed,
                size: 16,
                color: ds.color.globalForegroundTertiary,
              ),
            ),
          ],
        )
      else
        DsFormGroup(
          children: [
            FxFieldRow(
              label: tr.fxProfit,
              unit: '%',
              child: DsRowTextField(
                textAlign: TextAlign.start,
                controller: _marginCtrl,
                hint: tr.fxCatShopDefault(
                  fxPlain(fx.settings.defaultMarginPct),
                ),
                isNumeric: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
          ],
        ),
      if (!_excluded) ...[
        DsGap.v(ds.space(10)),
        KitFooter(tr.fxCatHelp(w.short)),
        DsGap.v(ds.space(12)),
      ] else
        DsGap.v(ds.space(10)),
      DsFormGroup(
        children: [
          FxSwitchRow(
            title: tr.fxDontFollow,
            subtitle: tr.fxDontFollowHelp(w.short),
            value: _excluded,
            onChanged: (v) => setState(() => _excluded = v),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return DsDiscardGuard(
      isDirty: _isDirty && !_saving,
      title: tr.p3DiscardTitle,
      message: tr.p3DiscardBody,
      discardLabel: tr.p3DiscardChanges,
      keepLabel: tr.p3ContinueEditing,
      child: DsPage.pushed(
        title: _isEdit ? tr.pfEditCategory : tr.pfNewCategory,
        trailing: DsButton.primary(
          label: tr.save,
          size: DsButtonSize.md,
          isLoading: _saving,
          onPressed: _canSave && !_saving ? _save : null,
        ),
        child: SingleChildScrollView(
          clipBehavior: Clip.none,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.md,
            ds.space.md,
            ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Staged locally, uploaded in the background.
              FormPhotoTile(
                picked: _image,
                imageUrl: _existingImageUrl,
                productId: widget.category?.id,
                entityType: 'category',
                onTap: () => ImageUploadBox.showPicker(
                  context,
                  (image) => setState(() => _image = image),
                ),
              ),
              DsGap.v(ds.space(14)),
              KitCard(
                children: [
                  KitFormRow(
                    label: tr.pfName,
                    child: DsRowTextField(
                      controller: _nameCtrl,
                      focusNode: _nameFocus,
                      hint: tr.categoryNameHint,
                    ),
                  ),
                  KitFormRow(
                    label: tr.caAbout,
                    child: DsRowTextField(
                      controller: _descCtrl,
                      hint: tr.ctDescHint,
                      textInputAction: TextInputAction.done,
                    ),
                  ),
                ],
              ),
              if (_fx != null) ..._fxSection(),
              if (_isEdit) ...[
                DsGap.v(ds.space(10)),
                KitActionCard(
                  icon: PhosphorIconsRegular.trash,
                  label: tr.ctDelete,
                  onPressed: _saving ? null : _delete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
