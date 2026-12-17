import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/common/widgets/image_upload_box.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/core/fx/fx_inputs.dart';
import 'package:amana_pos/core/fx/fx_pricing.dart';
import 'package:amana_pos/core/sync/catalog_support.dart'
    show CatalogValidationException;
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/fx_pricing/presentation/forms/fx_form_data.dart';
import 'package:amana_pos/features/products/presentation/widgets/pack_pricing_section.dart';
import 'package:amana_pos/features/settings/domain/loose_sales_setting.dart';
import 'package:amana_pos/features/fx_pricing/presentation/forms/fx_form_widgets.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/products/data/model/request/add_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/request/update_product_request_dto.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/utils/product_image_url.dart';
import 'package:amana_pos/features/products/presentation/widgets/category_picker_sheet.dart';
import 'package:amana_pos/features/products/presentation/widgets/option_picker_sheet.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_form_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_delete.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_form_validators.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart' show TextInputAction, TextInputType;
import 'package:flutter/widgets.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens the new / edit product screen.
/// [product] null = new product. [initialCategory] preselects a category.
Future<void> openProductForm(
  BuildContext context, {
  ProductData? product,
  CategoryData? initialCategory,
}) {
  // The search keyboard must not come back when the form closes.
  FocusManager.instance.primaryFocus?.unfocus();
  final productBloc = context.read<ProductBloc>();

  // Callers differ: only the detail route carries an InventoryBloc.
  InventoryBloc? inventoryBloc;
  try {
    inventoryBloc = context.read<InventoryBloc>();
  } catch (_) {
    inventoryBloc = null;
  }

  final form = _ProductFormScreen(
    product: product,
    initialCategory: initialCategory,
  );

  return Navigator.of(context).push(
    motionPageRoute(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: productBloc),
          if (inventoryBloc != null) BlocProvider.value(value: inventoryBloc),
        ],
        child: form,
      ),
    ),
  );
}

class _ProductFormScreen extends StatefulWidget {
  final ProductData? product;
  final CategoryData? initialCategory;

  const _ProductFormScreen({this.product, this.initialCategory});

  @override
  State<_ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<_ProductFormScreen> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _minStockCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _startStockCtrl = TextEditingController();
  final _fxCostCtrl = TextEditingController();
  final _fxMarginCtrl = TextEditingController();

  /// Dollar pricing of the business (null = off, or not loaded yet).
  FxFormData? _fx;
  bool _linked = false;

  late final bool _isRestaurant;
  late final bool _isCashier;
  late final List<String> _units;

  CategoryData? _category;
  String _unit = 'pcs';
  bool _track = true;
  bool _expanded = false;
  bool _deleting = false;
  PickedAppImage? _image;

  List<ShopData> _shops = const [];
  ShopData? _shop;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();

    final permissions = context.read<AuthBloc>().state.permissions;
    _isRestaurant = permissions.isRestaurant;
    _isCashier = permissions.isCashier;
    _units = _isRestaurant ? kUnitsRestaurant : kUnitsShop;

    final businesses = context.read<BusinessBloc>().state.businessList;
    _shops = businesses == null || businesses.isEmpty
        ? const []
        : (businesses.first.shops ?? const [])
              .where((s) => s.id?.trim().isNotEmpty ?? false)
              .toList(growable: false);
    _shop = _shops.isEmpty ? null : _shops.first;

    final product = widget.product;
    if (product != null) {
      _nameCtrl.text = product.name ?? '';
      _priceCtrl.text = product.price ?? '';
      _costCtrl.text = product.costPrice ?? '';
      _descCtrl.text = product.description ?? '';
      _skuCtrl.text = product.sku ?? '';
      _barcodeCtrl.text = product.barcode ?? '';
      _minStockCtrl.text = product.minStockLevel == null
          ? ''
          : formatQty(product.minStockLevel!);
      _expiryCtrl.text = product.expiryAlertDays?.toString() ?? '';
      final saved = product.unit?.trim() ?? '';
      _unit = _units.contains(saved) ? saved : _units.first;
      _track = product.trackInventory ?? true;
      _expanded = true;
      _linked = product.fxLinked == true;
      _fxCostCtrl.text = product.costForeign ?? '';
      final m = FxPricing.tryParse(product.fxMarginPct);
      _fxMarginCtrl.text = m == null ? '' : fxPlain(m);
    } else {
      _unit = _units.first;
    }

    for (final c in [_nameCtrl, _priceCtrl, _fxCostCtrl, _fxMarginCtrl]) {
      c.addListener(_refresh);
    }
    _loadFx();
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

  bool _categoryResolved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Needs localizations (the General lookup), so it cannot run in initState.
    if (_categoryResolved) return;
    _categoryResolved = true;
    _category = widget.product != null
        ? _currentCategoryOf(widget.product!)
        : _resolveInitialCategory();
    _initialSnapshot = _snapshot();
  }

  /// What the form held when it opened: the unsaved-change check compares
  /// against it, so only a real edit asks before leaving.
  String _initialSnapshot = '';

  String _snapshot() => [
    for (final c in [
      _nameCtrl,
      _priceCtrl,
      _costCtrl,
      _descCtrl,
      _skuCtrl,
      _barcodeCtrl,
      _minStockCtrl,
      _expiryCtrl,
      _startStockCtrl,
      _fxCostCtrl,
      _fxMarginCtrl,
    ])
      c.text.trim(),
    _category?.id ?? '',
    _unit,
    '$_track',
    '$_linked',
    '${_image != null}',
  ].join('\u0001');

  bool get _isDirty => _snapshot() != _initialSnapshot;

  /// The category an existing product is in (resolved against the loaded
  /// list for its latest name; falls back to what the product carries).
  CategoryData? _currentCategoryOf(ProductData product) {
    final id = product.category?.trim() ?? '';
    if (id.isEmpty) return null;
    for (final c in context.read<ProductBloc>().state.categories) {
      if (c.id == id) return c;
    }
    return CategoryData(id: id, name: product.categoryName);
  }

  CategoryData? _resolveInitialCategory() {
    final categories = context.read<ProductBloc>().state.categories;
    final initial = widget.initialCategory;
    if (initial != null) {
      for (final c in categories) {
        if (c.id == initial.id) return c;
      }
      return initial;
    }
    return _existingGeneral(categories);
  }

  CategoryData? _existingGeneral(List<CategoryData> categories) {
    final general = context.tr.generalCategory.trim().toLowerCase();
    for (final c in categories) {
      final name = c.name?.trim().toLowerCase();
      if (name == 'general' || name == general) return c;
    }
    return null;
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _priceCtrl,
      _costCtrl,
      _descCtrl,
      _skuCtrl,
      _barcodeCtrl,
      _minStockCtrl,
      _expiryCtrl,
      _startStockCtrl,
      _fxCostCtrl,
      _fxMarginCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _fxLinked => _fx != null && _linked;

  /// The dollar fields of a linked product: a valid cost, a valid optional
  /// profit, and (for a new product) a rate to price it with.
  bool get _fxValid {
    try {
      if (FxInputs.cost(_fxCostCtrl.text) == null) return false;
      FxInputs.margin(_fxMarginCtrl.text);
    } on CatalogValidationException {
      return false;
    }
    if (_isEdit) return true;
    return _fx!.compute(
          costText: _fxCostCtrl.text,
          marginText: _fxMarginCtrl.text,
          categoryId: _category?.id,
        ) !=
        null;
  }

  bool get _valid =>
      ProductFormValidators.name(context, _nameCtrl.text) == null &&
      (_fxLinked
          ? _fxValid
          : ProductFormValidators.price(context, _priceCtrl.text) == null);

  bool get _tracking => !_isRestaurant && _track;

  // ---------------------------------------------------------------- actions

  Future<void> _pickCategory() async {
    final choice = await showProductCategoryPicker(
      context,
      bloc: context.read<ProductBloc>(),
      selectedId: _category?.id,
      // An existing product must keep a category: no "General" fallback.
      allowGeneral: !_isEdit,
    );
    if (choice == null || !mounted) return;
    setState(() => _category = choice.category);
  }

  Future<void> _pickUnit() async {
    final picked = await showOptionPicker<String>(
      context,
      title: context.tr.pfUnit,
      options: [for (final u in _units) PickerOption(value: u, label: u)],
      selected: _unit,
    );
    if (picked == null || !mounted) return;
    setState(() => _unit = picked);
  }

  Future<void> _pickShop() async {
    final picked = await showOptionPicker<String>(
      context,
      title: context.tr.shop,
      options: [
        for (final s in _shops)
          PickerOption(
            value: s.id!,
            label: s.name?.trim().isNotEmpty == true ? s.name!.trim() : s.id!,
          ),
      ],
      selected: _shop?.id,
    );
    if (picked == null || !mounted) return;
    setState(() => _shop = _shops.firstWhere((s) => s.id == picked));
  }

  Future<void> _scan() async {
    final code = await Navigator.of(
      context,
    ).pushNamed<String>(RouteStrings.barcodeScannerScreen);
    final clean = code?.trim();
    if (!mounted || clean == null || clean.isEmpty) return;
    setState(() => _barcodeCtrl.text = clean);
  }

  /// Returns a message when an optional numeric field is invalid.
  String? _extraError() {
    final tr = context.tr;

    if (!_isCashier && !_fxLinked) {
      final cost = ProductFormValidators.optionalPrice(context, _costCtrl.text);
      if (cost != null) return cost;
    }

    final start = _startStockCtrl.text.trim();
    if (!_isEdit &&
        _tracking &&
        start.isNotEmpty &&
        ProductFormValidators.parseQuantity(start) == null) {
      return tr.fbInvalidNumber;
    }

    final min = _minStockCtrl.text.trim();
    if (_tracking &&
        min.isNotEmpty &&
        ProductFormValidators.parseQuantity(min) == null) {
      return tr.fbInvalidNumber;
    }

    final days = _expiryCtrl.text.trim();
    if (_tracking && days.isNotEmpty) {
      final v = int.tryParse(ProductFormValidators.parseWhole(days) ?? '');
      if (v == null || v <= 0) return tr.fbInvalidDays;
    }
    return null;
  }

  void _submit() {
    if (!_valid) return;
    final tr = context.tr;

    final error = _extraError();
    if (error != null) {
      setState(() => _expanded = true);
      GlobalSnackBar.show(message: error, isError: true);
      return;
    }

    FocusScope.of(context).unfocus();

    final name = _nameCtrl.text.trim();
    final fxPriced = _fxLinked ? _fxComputed() : null;
    // A linked product's price is the phone's own calculation (the server
    // computes it again); an unlinked one is what was typed.
    final price = _fxLinked
        ? (fxPriced?.price.toStringAsFixed(2) ?? '')
        : (ProductFormValidators.parseMoney(_priceCtrl.text) ?? '');
    final cost = _isCashier || _fxLinked
        ? ''
        : (ProductFormValidators.parseMoney(_costCtrl.text) ?? '');
    final fxInput = _fx == null
        ? null
        : FxProductInput(
            linked: _linked,
            costForeign: _fxCostCtrl.text.trim(),
            marginPct: _fxMarginCtrl.text.trim(),
          );
    final description = _descCtrl.text.trim();
    final sku = _skuCtrl.text.trim();
    final barcode = _barcodeCtrl.text.trim();
    final minStock =
        ProductFormValidators.parseQuantity(_minStockCtrl.text) ?? '';
    final expiryDays = ProductFormValidators.parseWhole(_expiryCtrl.text) ?? '';
    final tracking = _tracking;
    final bloc = context.read<ProductBloc>();

    final existing = widget.product;
    if (existing != null) {
      final productId = existing.id;
      if (productId == null || productId.isEmpty) {
        GlobalSnackBar.show(message: tr.invalidProduct, isError: true);
        return;
      }
      final categoryId = _category?.id?.trim() ?? '';
      if (categoryId.isEmpty) {
        GlobalSnackBar.show(message: tr.categoryMissing, isError: true);
        return;
      }

      bloc.add(
        OnUpdateProduct(
          productId: productId,
          dto: UpdateProductRequestDto(
            name: name,
            price: price.isEmpty ? null : price,
            costPrice: cost.isEmpty ? null : cost,
            category: categoryId,
            unit: _unit,
            trackInventory: tracking,
            minStockLevel: tracking && minStock.isNotEmpty ? minStock : null,
            description: description.isEmpty ? null : description,
            barcode: barcode.isEmpty ? null : barcode,
            expiryAlertDays: tracking && expiryDays.isNotEmpty
                ? expiryDays
                : null,
            imageUpload: _image,
          ),
          fx: fxInput,
        ),
      );
      return;
    }

    final dto = AddProductRequestDto(
      name: name,
      price: price.isEmpty ? '0' : price,
      costPrice: cost.isEmpty ? null : cost,
      category: _category?.id ?? '',
      unit: _unit,
      trackInventory: tracking,
      minStockLevel: tracking && minStock.isNotEmpty ? minStock : null,
      description: description.isEmpty ? null : description,
      sku: sku.isEmpty ? null : sku,
      barcode: barcode.isEmpty ? null : barcode,
      expiryAlertDays: tracking && expiryDays.isNotEmpty ? expiryDays : null,
      imageUpload: _image,
    );

    final startRaw =
        ProductFormValidators.parseQuantity(_startStockCtrl.text) ?? '';
    final hasOpening =
        tracking &&
        startRaw.isNotEmpty &&
        (double.tryParse(startRaw) ?? 0) > 0 &&
        _shop != null;
    final openingStock = hasOpening ? startRaw : null;
    final openingShopId = hasOpening ? _shop!.id : null;

    if (_category == null) {
      bloc.add(
        OnAddProductWithAutoCategory(
          dto: dto,
          openingStock: openingStock,
          openingShopId: openingShopId,
          fx: fxInput,
        ),
      );
      return;
    }

    bloc.add(
      OnAddProduct(
        dto: dto,
        openingStock: openingStock,
        openingShopId: openingShopId,
        fx: fxInput,
      ),
    );
  }

  Future<void> _delete() async {
    final product = widget.product;
    final productId = product?.id;
    final tr = context.tr;

    if (product == null || productId == null || productId.isEmpty) {
      GlobalSnackBar.show(message: tr.invalidProduct, isError: true);
      return;
    }

    final confirmed = await showDsConfirmSheet(
      context,
      title: tr.pcDeleteTitle(productDisplayName(context, product)),
      message: productDeleteConsequence(tr, product),
      confirmLabel: tr.delete,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    context.read<ProductBloc>().add(OnDeleteProduct(productId: productId));
  }

  void _onSubmitState(BuildContext context, ProductState state) {
    final tr = context.tr;

    if (state.submitStatus == ProductSubmitStatus.success) {
      final navigator = Navigator.of(context);

      if (_deleting) {
        navigator.pop();
        navigator.maybePop();
        GlobalSnackBar.show(message: tr.pcDeleted, isInfo: true);
        return;
      }

      navigator.pop();
      // The opening stock is written in the same local write as the
      // product (Phase 3): there is no partial-save warning any more.
      GlobalSnackBar.show(
        message: _isEdit
            ? tr.productUpdatedSuccessfully
            : tr.productAddedSuccessfully,
        isInfo: true,
      );
      return;
    }

    if (state.submitStatus == ProductSubmitStatus.failure) {
      if (_deleting) setState(() => _deleting = false);
      GlobalSnackBar.show(
        message: state.submitError ?? tr.somethingWentWrong,
        isError: true,
        isAutoDismiss: false,
      );
    }
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final currency = context.select<DashboardSummaryBloc, String>(
      (b) => b.state.summary?.currency ?? 'SDG',
    );
    final saving = context.select<ProductBloc, bool>(
      (b) => b.state.submitStatus == ProductSubmitStatus.loading,
    );

    final existing = widget.product;
    final showStockGroup = !_isRestaurant;
    final showAlerts = _tracking;

    return BlocListener<ProductBloc, ProductState>(
      listenWhen: (prev, curr) => prev.submitStatus != curr.submitStatus,
      listener: _onSubmitState,
      child: DsDiscardGuard(
        isDirty: _isDirty && !_deleting,
        title: tr.p3DiscardTitle,
        message: tr.p3DiscardBody,
        discardLabel: tr.p3DiscardChanges,
        keepLabel: tr.p3ContinueEditing,
        child: DsPage.pushed(
          title: _isEdit ? tr.pfEditProduct : tr.pfNewProduct,
          trailing: DsButton.primary(
            label: tr.save,
            size: DsButtonSize.md,
            isLoading: saving,
            onPressed: _valid && !saving ? _submit : null,
          ),
          child: SingleChildScrollView(
            clipBehavior: Clip.none,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              DsPage.contentTop(context) + ds.space.xs,
              ds.space.md,
              ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormPhotoTile(
                  picked: _image,
                  imageUrl: existing?.detailImageUrl,
                  productId: existing?.id,
                  onTap: () => ImageUploadBox.showPicker(
                    context,
                    (image) => setState(() => _image = image),
                  ),
                ),
                DsGap.v(ds.space.md),
                _identityGroup(currencyLabel(context.tr, currency)),
                if (_fx != null)
                  ..._fxSection(currencyLabel(context.tr, currency)),
                if (_fx == null &&
                    !_isCashier &&
                    _unit == 'kg' &&
                    LooseSalesSetting.enabled.value) ...[
                  DsGap.v(ds.space.md),
                  PackPricingSection(
                    onApply: (cost, price) {
                      _costCtrl.text = cost;
                      _priceCtrl.text = price;
                    },
                  ),
                ],
                if (showStockGroup) ...[DsGap.v(ds.space.md), _stockGroup()],
                DsGap.v(ds.space.md),
                _detailsGroup(currencyLabel(context.tr, currency), showAlerts),
                if (_isEdit) ...[
                  DsGap.v(ds.space.xl),
                  DsButton.secondary(
                    icon: PhosphorIconsRegular.trash,
                    label: tr.pfDeleteProduct,
                    isDestructive: true,
                    onPressed: saving ? null : _delete,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  FxPrice? _fxComputed() => _fx?.compute(
    costText: _fxCostCtrl.text,
    marginText: _fxMarginCtrl.text,
    categoryId: _category?.id,
  );

  void _setLinked(bool on) {
    if (!on && _linked) {
      // The last calculated price stays as the starting value.
      final c = _fxComputed();
      if (c != null) {
        _priceCtrl.text = c.price.toStringAsFixed(2);
        _costCtrl.text = c.costPrice.toStringAsFixed(2);
      }
    }
    setState(() => _linked = on);
  }

  /// Between the identity card and the stock fields: the switch, then either
  /// the dollar cost + profit with the calculated (locked) prices, or the
  /// plain price fields.
  List<Widget> _fxSection(String localCurrency) {
    final tr = context.tr;
    final ds = context.ds;
    final fx = _fx!;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final words = fx.words(arabic: arabic);
    final gap = DsGap.v(ds.space(10));

    final out = <Widget>[
      DsGap.v(ds.space(10)),
      DsFormGroup(
        children: [
          FxSwitchRow(
            title: tr.fxFollow(words.short),
            subtitle: tr.fxFollowHelp,
            value: _linked,
            onChanged: _setLinked,
          ),
        ],
      ),
      gap,
    ];

    if (!_linked) {
      out.addAll([
        DsFormGroup(
          children: [
            FxFieldRow(
              label: tr.fxSelling,
              unit: localCurrency,
              child: DsRowTextField(
                textAlign: TextAlign.start,
                controller: _priceCtrl,
                inputFormatters: [DsDecimalInputFormatter(maxDecimals: 2)],
                hint: '0',
                isNumeric: true,
              ),
            ),
            if (!_isCashier)
              FxFieldRow(
                label: tr.fxCostPriceLbl,
                unit: localCurrency,
                child: DsRowTextField(
                  textAlign: TextAlign.start,
                  controller: _costCtrl,
                  inputFormatters: [DsDecimalInputFormatter(maxDecimals: 2)],
                  hint: tr.optional,
                  isNumeric: true,
                ),
              ),
          ],
        ),
        gap,
        KitFooter(tr.fxManual(words.short)),
        DsGap.v(ds.space(12)),
      ]);
      return out;
    }

    final typed = FxPricing.tryParse(_fxMarginCtrl.text);
    final inherited = fx.inherited(_category?.id);
    final sourceName = fx.sourceName(inherited);
    final placeholder = sourceName != null
        ? tr.fxProfitSame(sourceName)
        : tr.fxProfitSameShop;
    final profitFoot = typed != null
        ? tr.fxProfitSetOn(fxPlain(typed))
        : sourceName != null
        ? tr.fxProfitFromCategory(fxPlain(inherited.pct), sourceName)
        : tr.fxProfitFromShop(fxPlain(inherited.pct));

    out.addAll([
      DsFormGroup(
        children: [
          FxFieldRow(
            label: tr.fxCostIn(words.longPlural),
            unit: fx.currency,
            child: DsRowTextField(
              textAlign: TextAlign.start,
              controller: _fxCostCtrl,
              inputFormatters: [DsDecimalInputFormatter(maxDecimals: 3)],
              hint: '0',
              isNumeric: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
          FxFieldRow(
            label: tr.fxProfit,
            unit: '%',
            child: DsRowTextField(
              textAlign: TextAlign.start,
              controller: _fxMarginCtrl,
              inputFormatters: [DsDecimalInputFormatter(maxDecimals: 3)],
              hint: placeholder,
              isNumeric: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        ],
      ),
      gap,
      KitFooter(profitFoot),
      DsGap.v(ds.space(12)),
    ]);

    final priced = _fxComputed();
    final existing = widget.product;
    String shown(Decimal? computed, String? current) {
      if (computed != null) return fxGrouped(computed);
      final cur = FxPricing.tryParse(current);
      if (cur != null && cur > Decimal.zero) return fxGrouped(cur);
      return '—';
    }

    out.add(
      FxLockedCard(
        children: [
          FxFieldRow(
            label: tr.fxSelling,
            flat: true,
            child: FxLockedValue(
              text: shown(priced?.price, existing?.price),
              bold: true,
            ),
          ),
          FxFieldRow(
            label: tr.fxCostPriceLbl,
            flat: true,
            child: FxLockedValue(
              text: shown(priced?.costPrice, existing?.costPrice),
            ),
          ),
        ],
      ),
    );
    out.add(gap);
    if (fx.rate == null) {
      out.add(
        FxInfoCard(
          _isEdit ? tr.fxNoRate(words.short) : tr.fxNoRateNew(words.short),
        ),
      );
      out.add(DsGap.v(ds.space(12)));
    } else {
      out.add(KitFooter(tr.fxCalc(fxGrouped(fx.rate!))));
      // The shop's rounding step moves the price off the plain product of
      // cost, profit and rate: say so.
      final step = fx.settings.roundingStep;
      if (step > Decimal.zero) {
        final grouped = fxGrouped(step);
        out.add(
          KitFooter(
            fx.settings.roundingMode == 'up'
                ? tr.p3FxRoundUp(grouped)
                : tr.p3FxRoundNearest(grouped),
          ),
        );
      }
      out.add(DsGap.v(ds.space(12)));
    }
    return out;
  }

  Widget _identityGroup(String currency) {
    final tr = context.tr;
    final categoryName = _category?.name?.trim().isNotEmpty == true
        ? _category!.name!.trim()
        : (_isEdit ? tr.category : tr.generalCategory);

    return DsFormGroup(
      children: [
        DsFormRow(
          label: tr.pfName,
          child: DsRowTextField(
            controller: _nameCtrl,
            hint: tr.productNameHint,
          ),
        ),
        // Dukan: one switch makes this a kg product (unit kg) sold by weight.
        if (LooseSalesSetting.enabled.value && !_isRestaurant && !_isCashier)
          DsSwitchRow(
            title: tr.lsSoldByWeight,
            subtitle: tr.lsSoldByWeightHint,
            value: _unit == 'kg',
            onChanged: (on) => setState(() => _unit = on ? 'kg' : _units.first),
          ),
        // With dollar pricing on, the price moves under the switch.
        if (_fx == null)
          DsFormRow(
            label: LooseSalesSetting.enabled.value && _unit == 'kg'
                ? tr.lsPriceKgLabel
                : tr.fieldPrice,
            child: DsRowTextField(
              controller: _priceCtrl,
              inputFormatters: [DsDecimalInputFormatter(maxDecimals: 2)],
              hint: '0',
              isNumeric: true,
              suffix: currency,
            ),
          ),
        DsFormRow(
          label: tr.category,
          onTap: _pickCategory,
          hasChevron: true,
          child: DsRowValue(categoryName),
        ),
      ],
    );
  }

  Widget _stockGroup() {
    final tr = context.tr;

    return DsFormGroup(
      children: [
        DsSwitchRow(
          title: tr.pfTrackStock,
          subtitle: _track ? tr.pfTrackStockHint : tr.pfTrackStockOffHint,
          value: _track,
          onChanged: (v) => setState(() => _track = v),
        ),
        if (_track) ..._isEdit ? _editStockRows() : _newStockRows(),
      ],
    );
  }

  /// Edit: the stored quantity, adjusted through the stock sheet. Hidden
  /// until the product is saved as tracked (an untracked one has no counted
  /// stock to adjust yet).
  List<Widget> _editStockRows() {
    final product = widget.product!;
    if (product.trackInventory == false) return const [];

    final qty = context.select<ProductBloc, double>((b) {
      for (final p in b.state.products) {
        if (p.id == product.id) return p.stockLevel ?? 0;
      }
      return product.stockLevel ?? 0;
    });

    return [
      DsFormRow(
        label: context.tr.stock,
        hasChevron: true,
        onTap: () => openUpdateStock(context, product: product),
        child: DsRowValue(
          context.tr.pfStockRowValue(formatQty(qty), _unit),
          isNumeric: true,
        ),
      ),
    ];
  }

  List<Widget> _newStockRows() {
    final tr = context.tr;
    return [
      DsFormRow(
        label: tr.pfStartingStock,
        child: DsRowTextField(
          controller: _startStockCtrl,
          inputFormatters: [DsDecimalInputFormatter(maxDecimals: 3)],
          hint: '0',
          isNumeric: true,
        ),
      ),
      if (_shops.length > 1)
        DsFormRow(
          label: tr.shop,
          onTap: _pickShop,
          hasChevron: true,
          child: DsRowValue(
            _shop?.name?.trim().isNotEmpty == true ? _shop!.name!.trim() : '',
          ),
        ),
    ];
  }

  Widget _detailsGroup(String currency, bool showAlerts) {
    final tr = context.tr;

    final disclosure = FormDisclosureRow(
      expanded: _expanded,
      onTap: () => setState(() => _expanded = !_expanded),
    );

    if (!_expanded) {
      return DsFormGroup(children: [disclosure]);
    }

    return DsFormGroup(
      children: [
        if (!_isRestaurant)
          DsFormRow(
            label: tr.pfUnit,
            onTap: _pickUnit,
            hasChevron: true,
            child: DsRowValue(_unit),
          ),
        if (!_isRestaurant)
          DsFormRow(
            label: tr.pfBarcode,
            child: Row(
              children: [
                Expanded(
                  child: DsRowTextField(
                    controller: _barcodeCtrl,
                    hint: tr.optional,
                    isNumeric: true,
                    keyboardType: TextInputType.number,
                  ),
                ),
                DsButton.ghost(
                  icon: PhosphorIconsRegular.scan,
                  semanticLabel: tr.pfBarcode,
                  onPressed: _scan,
                ),
              ],
            ),
          ),
        if (!_isRestaurant)
          DsFormRow(
            label: tr.fieldSku,
            child: _isEdit
                ? DsRowValue(
                    _skuCtrl.text.isEmpty ? tr.optional : _skuCtrl.text,
                    isNumeric: true,
                    isPlaceholder: _skuCtrl.text.isEmpty,
                  )
                : DsRowTextField(
                    controller: _skuCtrl,
                    hint: tr.optional,
                    isNumeric: true,
                    keyboardType: TextInputType.text,
                  ),
          ),
        if (!_isCashier && _fx == null)
          DsFormRow(
            label: tr.pfCostPrice,
            child: DsRowTextField(
              controller: _costCtrl,
              inputFormatters: [DsDecimalInputFormatter(maxDecimals: 2)],
              hint: tr.optional,
              isNumeric: true,
              suffix: currency,
            ),
          ),
        DsFormRow(
          label: tr.fieldDescription,
          crossAxisAlignment: CrossAxisAlignment.start,
          minHeight: 96,
          child: DsRowTextField(
            controller: _descCtrl,
            hint: tr.productDescriptionHint,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
          ),
        ),
        if (showAlerts)
          DsFormRow(
            label: tr.pfLowStockAlert,
            child: DsRowTextField(
              controller: _minStockCtrl,
              inputFormatters: [DsDecimalInputFormatter(maxDecimals: 3)],
              hint: tr.optional,
              isNumeric: true,
            ),
          ),
        if (showAlerts)
          DsFormRow(
            label: tr.pfExpiryAlert,
            child: DsRowTextField(
              controller: _expiryCtrl,
              inputFormatters: [DsDecimalInputFormatter.integer()],
              hint: tr.optional,
              isNumeric: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
            ),
          ),
        FormDisclosureRow(
          expanded: true,
          onTap: () => setState(() => _expanded = false),
        ),
      ],
    );
  }
}
