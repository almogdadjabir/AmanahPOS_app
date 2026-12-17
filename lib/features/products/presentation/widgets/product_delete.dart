import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Confirm sheet, then deletes the product through [ProductBloc].
/// Returns true when the product was deleted.
Future<bool> confirmDeleteProduct(
  BuildContext context,
  ProductData product,
) async {
  final productId = product.id;
  if (productId == null) return false;

  final bloc = context.read<ProductBloc>();
  final tr = context.tr;
  final name = productDisplayName(context, product);

  final confirmed = await showDsConfirmSheet(
    context,
    title: tr.pcDeleteTitle(name),
    message: productDeleteConsequence(tr, product),
    confirmLabel: tr.delete,
    cancelLabel: tr.cancel,
    isDestructive: true,
  );

  if (!confirmed) return false;

  HapticFeedback.mediumImpact();
  bloc.add(OnDeleteProduct(productId: productId));

  final result = await bloc.stream
      .firstWhere(
        (s) =>
            s.submitStatus == ProductSubmitStatus.success ||
            s.submitStatus == ProductSubmitStatus.failure,
      )
      .timeout(const Duration(seconds: 15), onTimeout: () => bloc.state);

  if (result.submitStatus == ProductSubmitStatus.success) {
    GlobalSnackBar.show(message: tr.pcDeleted, isInfo: true);
    return true;
  }

  GlobalSnackBar.show(
    message: result.submitError ?? tr.somethingWentWrong,
    isError: true,
    isAutoDismiss: false,
  );
  return false;
}

/// What deleting means for this product, in plain words.
String productDeleteConsequence(dynamic tr, ProductData p) {
  final parts = <String>[tr.p3DeleteProductBody];
  final stock = p.stockLevel;
  if (p.trackInventory != false && stock != null && stock > 0) {
    final qty = stock == stock.roundToDouble()
        ? stock.toStringAsFixed(0)
        : stock.toString();
    parts.add(tr.p3DeleteProductStock(qty));
  }
  return parts.join('\n\n');
}
