import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/utils/product_image_url.dart';
import 'package:flutter/widgets.dart';

enum ProductStockLevel { untracked, ok, low, out }

/// Stock state of a product as shown in rows, tiles and chips.
/// Restaurants and products that do not track inventory are [untracked].
ProductStockLevel productStockLevel(
  ProductData product, {
  required bool isRestaurant,
}) {
  if (isRestaurant || product.trackInventory == false) {
    return ProductStockLevel.untracked;
  }
  final stock = product.stockLevel ?? 0;
  if (stock <= 0) return ProductStockLevel.out;
  final min = product.minStockLevel ?? 0;
  final threshold = min > 0 ? min : 5;
  if (stock <= threshold) return ProductStockLevel.low;
  return ProductStockLevel.ok;
}

String formatQty(num value) {
  if (value % 1 == 0) return value.toInt().toString();
  return value.toStringAsFixed(value * 10 % 1 == 0 ? 1 : 2);
}

/// The unit a quantity is counted in, in the app language. The stored values
/// are the backend codes (`kg`, `pcs`...); an unknown or custom unit shows as
/// typed. Null when the product has none.
String? unitLabel(BuildContext context, String? unit) {
  final u = unit?.trim();
  if (u == null || u.isEmpty) return null;
  final tr = context.tr;
  return switch (u.toLowerCase()) {
    'pcs' || 'piece' || 'pieces' => tr.unitPcs,
    'kg' => tr.unitKg,
    'g' => tr.unitG,
    'l' => tr.unitL,
    'ml' => tr.unitMl,
    'm' => tr.unitM,
    'box' => tr.unitBox,
    'pack' => tr.unitPack,
    'dozen' => tr.unitDozen,
    'other' => null,
    _ => u,
  };
}

/// `0.08 kg`, `12`, `3 packs`: the quantity with the unit it is counted in.
/// Plain counts (pieces, no unit) stay a bare number, which is what a shop
/// expects; a fractional piece count still names its unit.
String formatQtyUnit(BuildContext context, num value, String? unit) {
  final q = formatQty(value);
  final u = unitLabel(context, unit);
  if (u == null) return q;
  final isCount = unit?.trim().toLowerCase() == 'pcs';
  if (isCount && value % 1 == 0) return q;
  return '$q $u';
}

String formatPrice(String? value) {
  if (value == null) return '0';
  final parsed = double.tryParse(value);
  if (parsed == null) return value;

  final amount = parsed % 1 != 0
      ? parsed.toStringAsFixed(2)
      : parsed.toStringAsFixed(0);

  return amount.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]},',
  );
}

String productDisplayName(BuildContext context, ProductData product) {
  final name = product.name?.trim();
  if (name == null || name.isEmpty) return context.tr.product;
  return name;
}

/// One-line stock text for a row or tile, or null when stock is not tracked.
String? productStockText(
  BuildContext context,
  ProductData product,
  ProductStockLevel level,
) {
  final tr = context.tr;
  final qty = formatQty(product.stockLevel ?? 0);
  return switch (level) {
    ProductStockLevel.untracked => null,
    ProductStockLevel.out => tr.pcOutOfStock,
    ProductStockLevel.low => tr.pcLeft(qty),
    ProductStockLevel.ok => tr.pcInStock(qty),
  };
}

Color productStockColor(BuildContext context, ProductStockLevel level) {
  final colors = context.ds.color;
  return switch (level) {
    ProductStockLevel.out => colors.systemNegativeForegroundPrimary,
    ProductStockLevel.low => colors.systemWarningForegroundPrimary,
    _ => colors.globalForegroundTertiary,
  };
}

/// The short code that tells similar products apart (A4 paper at two prices):
/// the SKU, else the END of the barcode (its last digits differ, its first
/// are the maker's). Null when the product has neither. Never the name.
String? productIdentity(ProductData product) {
  final sku = product.sku?.trim();
  if (sku != null && sku.isNotEmpty) return sku;
  final code = product.barcode?.trim();
  if (code == null || code.isEmpty) return null;
  return code.length <= 6 ? code : '…${code.substring(code.length - 6)}';
}

/// True when so few products have a picture that tiles should not reserve a
/// large image area for them (a grocery catalog of letters on grey boxes).
bool catalogIsMostlyImageless(List<ProductData> products) {
  if (products.isEmpty) return false;
  var withImage = 0;
  for (final p in products) {
    if (p.listImageUrl != null) withImage++;
  }
  return withImage * 10 < products.length;
}
