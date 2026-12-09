import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/approval/presentation/owner_approval_sheet.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/config/providers/feature_bloc_providers.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/users/data/models/movement_type.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/material.dart' show showDatePicker;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

enum UpdateStockMode { add, remove, count, move }

/// The quantity exactly as typed (comma accepted as the decimal separator),
/// for the sync engine path: never rounded for display (`formatQty` keeps
/// only 2 decimals). The service validates it (<= 3 decimals).
String enteredQtyText(String raw) => raw.trim().replaceAll(',', '.');

/// Opens the one Update stock screen for [product]. Uses the caller's
/// [InventoryBloc] when there is one (so the caller refreshes), otherwise a
/// fresh inventory scope.
Future<void> openUpdateStock(
  BuildContext context, {
  required ProductData product,
  UpdateStockMode mode = UpdateStockMode.add,
}) {
  final hasInventory =
      context.findAncestorWidgetOfExactType<BlocProvider<InventoryBloc>>() !=
      null;

  if (!hasInventory) {
    return Navigator.of(context).push(
      motionPageRoute(
        FeatureBlocProviders.inventory(
          child: UpdateStockScreen(product: product, mode: mode),
        ),
      ),
    );
  }

  final inventoryBloc = context.read<InventoryBloc>();
  return Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(
        value: inventoryBloc,
        child: UpdateStockScreen(product: product, mode: mode),
      ),
    ),
  );
}

class UpdateStockScreen extends StatefulWidget {
  final ProductData product;
  final UpdateStockMode mode;

  const UpdateStockScreen({
    super.key,
    required this.product,
    this.mode = UpdateStockMode.add,
  });

  @override
  State<UpdateStockScreen> createState() => _UpdateStockScreenState();
}

class _UpdateStockScreenState extends State<UpdateStockScreen> {
  final _qtyCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _qtyFocus = FocusNode();

  late UpdateStockMode _mode;
  late final List<ShopData> _shops;
  String? _shopId;
  String? _toShopId;
  DateTime? _expiry;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();

    _shops = _loadShops();

    final inventory = context.read<InventoryBloc>();
    if (inventory.state.status == InventoryStatus.initial &&
        inventory.state.stockList.isEmpty) {
      inventory.add(const OnInventoryInitial());
    }

    _mode = widget.mode;
    if (_mode == UpdateStockMode.move && _shops.length < 2) {
      _mode = UpdateStockMode.add;
    }

    _shopId = _defaultShop(inventory.state);
    _fixToShop();
    _resetQuantity();
    _qtyCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _noteCtrl.dispose();
    _qtyFocus.dispose();
    super.dispose();
  }

  // ---- data --------------------------------------------------------------

  List<ShopData> _loadShops() {
    final businesses = context.read<BusinessBloc>().state.businessList;
    if (businesses == null || businesses.isEmpty) return const [];
    return (businesses.first.shops ?? const [])
        .where((s) => (s.id?.trim().isNotEmpty ?? false) && s.isActive != false)
        .toList(growable: false);
  }

  String? _defaultShop(InventoryState state) {
    if (_shops.isEmpty) return null;
    final productId = widget.product.id;
    for (final row in state.stockList) {
      if (row.product == productId && _shops.any((s) => s.id == row.shop)) {
        return row.shop;
      }
    }
    return _shops.first.id;
  }

  void _fixToShop() {
    if (_shops.length < 2) {
      _toShopId = null;
      return;
    }
    if (_toShopId == null || _toShopId == _shopId) {
      _toShopId = _shops.firstWhere((s) => s.id != _shopId).id;
    }
  }

  double _current(InventoryState state, String? shopId) {
    final productId = widget.product.id;
    var found = false;
    var sum = 0.0;
    for (final row in state.stockList) {
      if (row.product == productId && row.shop == shopId) {
        found = true;
        sum += row.qty;
      }
    }
    if (found) return sum;
    // No row loaded: a single-shop business holds the whole product total.
    if (_shops.length <= 1) return widget.product.stockLevel ?? 0;
    return 0;
  }

  String _shopName(String? id) {
    for (final s in _shops) {
      if (s.id == id) return s.name ?? context.tr.shop;
    }
    return context.tr.shop;
  }

  // ---- quantity ----------------------------------------------------------

  double? get _qty {
    final raw = _qtyCtrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  void _resetQuantity() {
    final state = context.read<InventoryBloc>().state;
    final value = _mode == UpdateStockMode.count
        ? _current(state, _shopId)
        : 1.0;
    _setQty(value);
  }

  void _setQty(double v) {
    final text = formatQty(v < 0 ? 0 : v);
    _qtyCtrl.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _step(int delta) {
    HapticFeedback.selectionClick();
    final current = _qty ?? 0;
    final next = (current + delta).clamp(0, 1e9).toDouble();
    _setQty(next);
  }

  // ---- validation --------------------------------------------------------

  ({double after, String? error, bool valid}) _evaluate(InventoryState state) {
    final q = _qty;
    final cur = _current(state, _shopId);
    if (q == null) return (after: cur, error: null, valid: false);

    switch (_mode) {
      case UpdateStockMode.add:
        return (after: cur + q, error: null, valid: q > 0);
      case UpdateStockMode.remove:
        final enough = q <= cur;
        return (
          after: cur - q,
          error: enough ? null : context.tr.usNotEnough,
          valid: q > 0 && enough,
        );
      case UpdateStockMode.count:
        return (after: q, error: null, valid: q >= 0);
      case UpdateStockMode.move:
        final enough = q <= cur;
        final same = _shopId == _toShopId;
        return (
          after: cur - q,
          error: same
              ? context.tr.usPickDifferentShop
              : (enough ? null : context.tr.usNotEnough),
          valid: q > 0 && enough && !same && _toShopId != null,
        );
    }
  }

  // ---- actions -----------------------------------------------------------

  Future<void> _pickShop({required bool target}) async {
    if (_shops.length < 2) return;
    final selected = target ? _toShopId : _shopId;

    final picked = await showAdaptivePanel<String>(
      context,
      builder: (sheetContext) => _ShopPicker(
        title: target ? sheetContext.tr.usTo : sheetContext.tr.shop,
        shops: _shops,
        selectedId: selected,
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (target) {
        _toShopId = picked;
      } else {
        _shopId = picked;
        _fixToShop();
        if (_mode == UpdateStockMode.count) _resetQuantity();
      }
    });
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 15),
    );
    if (picked != null && mounted) setState(() => _expiry = picked);
  }

  void _setMode(UpdateStockMode mode) {
    if (mode == _mode) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mode = mode;
      _fixToShop();
      _resetQuantity();
    });
  }

  Future<void> _submit() async {
    // Locked from the first tap: the owner-approval sheet below is awaited
    // before the bloc is busy, so a second tap would open another one.
    if (_submitting) return;
    final state = context.read<InventoryBloc>().state;
    final eval = _evaluate(state);
    final q = _qty;
    final shopId = _shopId;
    final productId = widget.product.id;
    if (!eval.valid || q == null || shopId == null || productId == null) {
      return;
    }

    if (_mode == UpdateStockMode.remove || _mode == UpdateStockMode.count) {
      setState(() => _submitting = true);
      final approved = await ensureOwnerApproval(
        context,
        what: context.tr.oaWhatStock,
      );
      if (!mounted) return;
      if (!approved) {
        setState(() => _submitting = false);
        return;
      }
    }
    HapticFeedback.mediumImpact();
    final bloc = context.read<InventoryBloc>();
    final note = _noteCtrl.text.trim();
    // Send what was typed (exact), never the display-rounded value.
    final raw = enteredQtyText(_qtyCtrl.text);
    final qtyText = raw;

    setState(() => _submitting = true);

    switch (_mode) {
      case UpdateStockMode.add:
        bloc.add(
          OnAddStock(
            productId: productId,
            shopId: shopId,
            quantity: qtyText,
            movementType: MovementType.in_,
            reference: note.isEmpty ? null : note,
            expiryDate: _expiry == null
                ? null
                : DateFormat('yyyy-MM-dd', 'en').format(_expiry!),
          ),
        );
      case UpdateStockMode.remove:
        // Remove exactly q (stock.remove), never "set to what the screen
        // showed minus q": the shown quantity may be stale (e.g. POS sales).
        bloc.add(
          OnRemoveStock(
            productId: productId,
            shopId: shopId,
            quantity: raw,
            reason: note.isEmpty ? null : note,
          ),
        );
      case UpdateStockMode.count:
        // Absolute count: the delta is taken from the local quantity inside
        // the write transaction (StockService.adjustTo).
        bloc.add(
          OnAdjustStock(
            productId: productId,
            shopId: shopId,
            newQuantity: raw,
            notes: note.isEmpty ? null : note,
          ),
        );
      case UpdateStockMode.move:
        bloc.add(
          OnTransferStock(
            productId: productId,
            fromShopId: shopId,
            toShopId: _toShopId!,
            quantity: qtyText,
          ),
        );
    }
  }

  void _onInventory(BuildContext context, InventoryState state) {
    if (!_submitting) return;

    final inventory = context.read<InventoryBloc>();

    if (state.submitStatus == InventorySubmitStatus.success ||
        state.submitStatus == InventorySubmitStatus.queued) {
      _submitting = false;
      final productBloc = context.read<ProductBloc>();
      final message = context.tr.usSaved;
      if (!inventory.isClosed) {
        inventory
          ..add(const OnAcknowledgeInventorySubmit())
          ..add(const OnInventoryInitial());
      }
      productBloc.add(const OnProductInitial(force: true));
      Navigator.of(context).pop();
      GlobalSnackBar.show(message: message, isInfo: true);
      return;
    }

    if (state.submitStatus == InventorySubmitStatus.failure) {
      setState(() => _submitting = false);
      GlobalSnackBar.show(
        message: state.expiryNeedsConnection
            ? context.tr.usExpiryNeedsConnection
            : state.submitError ?? context.tr.somethingWentWrong,
        isError: true,
        isAutoDismiss: false,
      );
      inventory.add(const OnAcknowledgeInventorySubmit());
    }
  }

  // ---- build -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return BlocListener<InventoryBloc, InventoryState>(
      listenWhen: (p, c) => p.submitStatus != c.submitStatus,
      listener: _onInventory,
      child: DsPage.pushed(
        title: tr.pcUpdateStock,
        dock: BlocBuilder<InventoryBloc, InventoryState>(
          builder: (context, state) {
            final eval = _evaluate(state);
            final qtyText = formatQty(_qty ?? 0);
            final label = switch (_mode) {
              UpdateStockMode.add => tr.usSaveAdd(qtyText),
              UpdateStockMode.remove => tr.usSaveRemove(qtyText),
              UpdateStockMode.count => tr.usSaveCount(qtyText),
              UpdateStockMode.move => tr.usSaveMove(qtyText),
            };
            final loading =
                _submitting ||
                state.submitStatus == InventorySubmitStatus.loading;

            return DsDock(
              child: DsButton.primary(
                label: label,
                isLoading: loading,
                onPressed: eval.valid && !loading ? _submit : null,
              ),
            );
          },
        ),
        child: BlocBuilder<InventoryBloc, InventoryState>(
          buildWhen: (p, c) =>
              p.stockList != c.stockList || p.status != c.status,
          builder: (context, state) => _content(context, state),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, InventoryState state) {
    final ds = context.ds;
    final tr = context.tr;
    final eval = _evaluate(state);
    final cur = _current(state, _shopId);
    final unit = (widget.product.unit?.trim().isNotEmpty ?? false)
        ? widget.product.unit!.trim()
        : tr.pcUnitsShort;

    final modes = <(UpdateStockMode, String)>[
      (UpdateStockMode.add, tr.usAdd),
      (UpdateStockMode.remove, tr.usRemove),
      (UpdateStockMode.count, tr.usCount),
      if (_shops.length > 1) (UpdateStockMode.move, tr.usMove),
    ];

    final hint = switch (_mode) {
      UpdateStockMode.add => tr.usHintAdd,
      UpdateStockMode.remove => tr.usHintRemove,
      UpdateStockMode.count => tr.usHintCount,
      UpdateStockMode.move => tr.usHintMove,
    };

    final name = productDisplayName(context, widget.product);

    return ListView(
      clipBehavior: Clip.none,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        ds.space.md,
        MediaQuery.paddingOf(context).top + ds.space.xs,
        ds.space.md,
        ds.space.xl,
      ),
      children: [
        DsSurface(
          level: DsSurfaceLevel.elevated,
          padding: EdgeInsets.symmetric(
            horizontal: ds.space.md,
            vertical: ds.space.sm,
          ),
          radius: DsRadius.lg,
          child: Row(
            spacing: ds.space.sm,
            children: [
              ProductThumb(
                product: widget.product,
                size: ds.space(40),
                radius: ds.radius.sm,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DsText.body(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    DsText.footnote(
                      '${_shopName(_shopId)} · ${formatQty(cur)} $unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        DsGap.v(ds.space.md),
        DsSegmentedControl(
          segments: [for (final m in modes) DsSegment(m.$2)],
          selectedIndex: modes.indexWhere((m) => m.$1 == _mode),
          onChanged: (i) => _setMode(modes[i].$1),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            ds.space.xs,
            ds.space.sm,
            ds.space.xs,
            0,
          ),
          child: DsText.footnote(
            hint,
            align: TextAlign.center,
            color: ds.color.globalForegroundTertiary,
          ),
        ),
        _Stepper(
          controller: _qtyCtrl,
          focusNode: _qtyFocus,
          onMinus: () => _step(-1),
          onPlus: () => _step(1),
        ),
        _AfterLine(
          label: tr.usAfter,
          value: '${formatQty(eval.after)} $unit',
          error: eval.error,
        ),
        DsGap.v(ds.space.md),
        if (_mode == UpdateStockMode.move)
          DsFormGroup(
            children: [
              DsFormRow(
                label: tr.usFrom,
                hasChevron: _shops.length > 1,
                onTap: () => _pickShop(target: false),
                child: DsRowValue(_shopName(_shopId)),
              ),
              DsFormRow(
                label: tr.usTo,
                hasChevron: _shops.length > 1,
                onTap: () => _pickShop(target: true),
                child: DsRowValue(_shopName(_toShopId)),
              ),
            ],
          )
        else
          DsFormGroup(
            children: [
              DsFormRow(
                label: tr.shop,
                hasChevron: _shops.length > 1,
                onTap: _shops.length > 1
                    ? () => _pickShop(target: false)
                    : null,
                child: DsRowValue(_shopName(_shopId)),
              ),
              if (_mode == UpdateStockMode.add)
                DsFormRow(
                  label: tr.usExpiryDate,
                  onTap: _pickExpiry,
                  child: DsRowValue(
                    _expiry == null
                        ? tr.optional
                        : DateFormat.yMMMd(
                            Localizations.localeOf(context).toString(),
                          ).format(_expiry!),
                    isPlaceholder: _expiry == null,
                    leading: DsIcon(
                      PhosphorIconsRegular.calendarBlank,
                      size: ds.space(20),
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ),
                ),
              DsFormRow(
                label: tr.usNote,
                child: DsRowTextField(
                  controller: _noteCtrl,
                  hint: tr.optional,
                  textInputAction: TextInputAction.done,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  const _Stepper({
    required this.controller,
    required this.focusNode,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: ds.space.lg,
        children: [
          DsButton.neutral(
            icon: PhosphorIconsRegular.minus,
            semanticLabel: '-',
            onPressed: onMinus,
          ),
          SizedBox(
            width: ds.space(140),
            child: EditableText(
              controller: controller,
              focusNode: focusNode,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              cursorColor: ds.brand.brandBackgroundPrimary,
              backgroundCursorColor: ds.color.globalBackgroundMuted,
              style: ds.text.largeTitle.copyWith(
                color: ds.color.globalForegroundPrimary,
              ),
              onTapOutside: (_) => focusNode.unfocus(),
            ),
          ),
          DsButton.primary(
            icon: PhosphorIconsRegular.plus,
            semanticLabel: '+',
            onPressed: onPlus,
          ),
        ],
      ),
    );
  }
}

class _AfterLine extends StatelessWidget {
  final String label;
  final String value;
  final String? error;

  const _AfterLine({
    required this.label,
    required this.value,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    if (error != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: ds.space.xs,
        children: [
          DsIcon(
            PhosphorIconsRegular.warningCircle,
            size: ds.space(16),
            color: ds.color.systemNegativeForegroundPrimary,
          ),
          Flexible(
            child: DsText.subheadline(
              error!,
              color: ds.color.systemNegativeForegroundPrimary,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: ds.space.xs,
      children: [
        DsText.subheadline(label, color: ds.color.globalForegroundSecondary),
        Directionality(
          textDirection: TextDirection.ltr,
          child: DsText.headline(value),
        ),
      ],
    );
  }
}

class _ShopPicker extends StatelessWidget {
  final String title;
  final List<ShopData> shops;
  final String? selectedId;

  const _ShopPicker({
    required this.title,
    required this.shops,
    required this.selectedId,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.md,
      children: [
        Semantics(header: true, child: DsText.title3(title)),
        DsList(
          hasBackground: true,
          hasDivider: true,
          children: [
            for (final shop in shops)
              DsListItem(
                state: shop.id == selectedId
                    ? DsListItemState.selected
                    : DsListItemState.normal,
                trailing: shop.id == selectedId
                    ? DsIcon(
                        PhosphorIconsBold.check,
                        size: ds.space(22),
                        color: ds.brand.brandForegroundPrimary,
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(shop.id),
                child: DsListText.oneLine(shop.name ?? context.tr.shop),
              ),
          ],
        ),
      ],
    );
  }
}
