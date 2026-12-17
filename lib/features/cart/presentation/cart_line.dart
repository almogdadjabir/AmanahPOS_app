import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/offline/presentation/widgets/offline_cached_image.dart';
import 'package:amana_pos/core/permissions/discount_access.dart';
import 'package:amana_pos/features/approval/presentation/owner_approval_sheet.dart';
import 'package:amana_pos/features/cart/presentation/discount_sheet.dart';
import 'package:amana_pos/features/cart/presentation/qty_stepper.dart';
import 'package:amana_pos/features/pos/data/model/pos_cart_item.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/pos/domain/cart_discount.dart';
import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/pos/domain/loose_sale_math.dart';
import 'package:amana_pos/features/pos/presentation/widgets/loose_format.dart';
import 'package:amana_pos/features/pos/presentation/widgets/loose_sale_sheet.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/pos_screen.dart';
import 'package:amana_pos/utilities/content_direction.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CartLine extends StatelessWidget {
  const CartLine({super.key, required this.item});

  final PosCartItem item;

  void _remove(BuildContext context, String productId, String name) {
    final bloc = context.read<PosBloc>();
    final overlay = Overlay.of(context, rootOverlay: true);
    final tr = context.tr;
    final product = item.product;
    final quantity = item.quantity;

    bloc.add(PosRemoveItem(productId));

    _UndoToast.show(
      overlay,
      message: tr.itemRemovedUndo(name),
      actionLabel: tr.undo,
      onUndo: () {
        if (item.isLoose) {
          bloc.add(
            PosAddLoose(
              product,
              LooseSale(
                kg: item.looseKg!,
                money: Cents.format(item.grossCents),
                unitPrice: item.looseUnitPrice!,
              ),
              ignoreStockLimit: true,
            ),
          );
          return;
        }
        bloc.add(PosAddProduct(product, ignoreStockLimit: true));
        for (var i = 1; i < quantity; i++) {
          bloc.add(PosIncrementItem(productId, ignoreStockLimit: true));
        }
      },
    );
  }

  DiscountAccess _access(BuildContext context, BusinessFeatures? f) =>
      discountAccess(
        context.read<AuthBloc>().state.permissions,
        f ?? getIt<BusinessFeaturesService>().current,
      );

  /// A cashier in "owner PIN" mode needs the owner first.
  Future<bool> _allowed(BuildContext context) async {
    if (_access(context, null) != DiscountAccess.approval) return true;
    return ensureOwnerApproval(context, what: context.tr.oaWhatDiscount);
  }

  Future<void> _openDiscount(BuildContext context, String name) async {
    final tr = context.tr;
    final bloc = context.read<PosBloc>();
    final id = item.product.id;
    if (id == null) return;
    if (!await _allowed(context) || !context.mounted) return;
    final r = await showDiscountSheet(
      context,
      title: tr.dcLineTitle,
      subtitle: item.isLoose
          ? tr.dcLineSub(
              name,
              looseWeightLabel(
                item.looseKg!,
                unitG: tr.lsUnitG,
                unitKg: tr.lsUnitKg,
              ),
              money(double.tryParse(item.product.price ?? '') ?? 0),
            )
          : tr.dcLineSub(name, '${item.quantity}', money(item.price)),
      baseCents: item.grossCents,
      initial: item.discount,
    );
    if (r == null) return;
    bloc.add(PosLineDiscountSet(id, r.discount));
  }

  @override
  Widget build(BuildContext context) {
    final features = getIt<BusinessFeaturesService>();
    return StreamBuilder<BusinessFeatures>(
      stream: features.changes,
      initialData: features.current,
      builder: (context, snap) => _build(
        context,
        (snap.data?.lineDiscount ?? true) &&
            _access(context, snap.data) != DiscountAccess.none,
      ),
    );
  }

  Widget _build(BuildContext context, bool canDiscount) {
    final ds = context.ds;
    final productId = item.product.id;
    final imageUrl = item.product.thumbnailUrl ?? item.product.image;
    final productName = _safeText(item.product.name, context.tr.product);

    final discounted = item.discountCents > BigInt.zero;
    final onPlus = productId == null
        ? null
        : () {
            final isRestaurant = context
                .read<AuthBloc>()
                .state
                .permissions
                .isRestaurant;

            context.read<PosBloc>().add(
              PosIncrementItem(productId, ignoreStockLimit: isRestaurant),
            );
          };

    final line = Padding(
      padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.sm,
        children: [
          _ProductThumb(
            imageUrl: imageUrl,
            name: productName,
            isCustom: item.isCustom,
          ),
          // Name, unit price and the money all live in ONE column, so the
          // amounts get the full width instead of a fixed gutter.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ds.space.xs2,
              children: [
                Directionality(
                  textDirection: productName.contentDirection,
                  child: DsText.callout(productName),
                ),
                Wrap(
                  spacing: ds.space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DsAmount(
                      value: item.isLoose
                          ? looseWeightLabel(
                              item.looseKg!,
                              unitG: context.tr.lsUnitG,
                              unitKg: context.tr.lsUnitKg,
                            )
                          : context.tr.eachPrice(money(item.price)),
                      size: DsAmountSize.footnote,
                      align: DsAmountAlign.start,
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ],
                ),
                DsGap.v(ds.space.xs2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: ds.space.sm,
                  children: [
                    if (item.isLoose)
                      DsButton.secondary(
                        label: context.tr.lsEdit,
                        size: DsButtonSize.md,
                        onPressed: () => showLooseSaleEntry(
                          context,
                          product: item.product,
                          editing: item,
                          fromRect: looseOriginOf(context),
                          currency: currencyLabel(
                            context.tr,
                            context
                                    .read<DashboardSummaryBloc>()
                                    .state
                                    .summary
                                    ?.currency ??
                                '',
                          ),
                        ),
                      )
                    else
                      QtyStepper(
                        qty: item.quantity,
                        onMinus: productId == null
                            ? null
                            : () => context.read<PosBloc>().add(
                                PosDecrementItem(productId),
                              ),
                        onPlus: onPlus,
                      ),
                    if (canDiscount && productId != null)
                      DsPressable(
                        onPressed: () => _openDiscount(context, productName),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: ds.space.touch(),
                            minHeight: ds.space.touch(),
                          ),
                          child: Align(
                            widthFactor: 1,
                            child: DsText.footnote(
                              context.tr.dcDiscount,
                              color: ds.brand.brandForegroundPrimary,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (discounted)
                            DsAmount(
                              value: money(item.lineGross),
                              size: DsAmountSize.footnote,
                              color: ds.color.globalForegroundTertiary,
                            ),
                          DsAmount(
                            value: money(item.lineTotal),
                            size: DsAmountSize.body,
                          ),
                          if (discounted)
                            DsAmount(
                              value: item.discount!.kind == DiscountKind.percent
                                  ? '−${item.discount!.value}%'
                                  : '−${money(item.lineDiscount)}',
                              size: DsAmountSize.footnote,
                              color: ds.color.systemPositiveForegroundPrimary,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return RepaintBoundary(
      child: productId == null
          ? line
          : DsSwipeActions(
              key: ValueKey('cart-line-$productId'),
              actions: [
                DsSwipeAction(
                  label: context.tr.delete,
                  icon: PhosphorIconsRegular.trash,
                  tone: DsSwipeTone.negative,
                  onPressed: () => _remove(context, productId, productName),
                ),
              ],
              child: ColoredBox(
                color: ds.color.globalBackgroundElevated,
                child: line,
              ),
            ),
    );
  }
}

class _UndoToast extends StatefulWidget {
  const _UndoToast({
    required this.message,
    required this.actionLabel,
    required this.onUndo,
    required this.onClosed,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onUndo;
  final VoidCallback onClosed;

  static OverlayEntry? _current;

  static void show(
    OverlayState overlay, {
    required String message,
    required String actionLabel,
    required VoidCallback onUndo,
  }) {
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _UndoToast(
        message: message,
        actionLabel: actionLabel,
        onUndo: onUndo,
        onClosed: () {
          if (_current == entry) _current = null;
          entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  @override
  State<_UndoToast> createState() => _UndoToastState();
}

class _UndoToastState extends State<_UndoToast> {
  Timer? _timer;
  bool _visible = false;
  bool _closing = false;

  static const Duration _slide = Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    _timer = Timer(const Duration(seconds: 4), _close);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    setState(() => _visible = false);
    await Future<void>.delayed(_slide);
    widget.onClosed();
  }

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: 0,
      end: 0,
      top: 0,
      child: AnimatedSlide(
        duration: _slide,
        curve: DsMotion.sheet,
        offset: _visible ? Offset.zero : const Offset(0, -1),
        child: DsNotification.notification(
          message: widget.message,
          actionLabel: widget.actionLabel,
          onAction: () {
            widget.onUndo();
            _close();
          },
        ),
      ),
    );
  }
}

class _ProductThumb extends StatelessWidget {
  const _ProductThumb({
    required this.imageUrl,
    required this.name,
    this.isCustom = false,
  });

  final String? imageUrl;
  final String name;
  final bool isCustom;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final hasImage = imageUrl?.trim().isNotEmpty == true;

    return DsClip(
      borderRadius: BorderRadius.circular(ds.radius.md),
      child: SizedBox(
        width: ds.space(40),
        height: ds.space(40),
        child: hasImage
            ? OfflineCachedImage(imageUrl: imageUrl, fit: BoxFit.cover)
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: ds.color.globalBackgroundMuted,
                ),
                child: Center(
                  child: isCustom
                      ? DsIcon(
                          PhosphorIconsRegular.calculator,
                          size: 20,
                          color: ds.brand.brandForegroundPrimary,
                        )
                      : DsText.subheadline(
                          AppFormat.initials(name, max: 1),
                          color: ds.color.globalForegroundTertiary,
                        ),
                ),
              ),
      ),
    );
  }
}

String _safeText(String? value, String fallback) {
  final text = value?.trim();
  if (text == null || text.isEmpty) return fallback;
  return text;
}
