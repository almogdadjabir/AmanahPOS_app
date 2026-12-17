import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';

/// Search text and product text are folded the same way so typing "٠٠١",
/// "  tea ", or an Arabic name with a different alef form still finds it.
/// Only presentation-neutral folds: names are never rewritten.
final RegExp _diacritics = RegExp('[ً-ٟـ]');

String foldSearch(String raw) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final r in raw.runes) {
    final c = String.fromCharCode(r);
    final a = arabicIndic.indexOf(c);
    final p = persian.indexOf(c);
    if (a >= 0) {
      b.write(a);
    } else if (p >= 0) {
      b.write(p);
    } else if (c == 'أ' || c == 'إ' || c == 'آ' || c == 'ٱ') {
      b.write('ا');
    } else if (c == 'ى') {
      b.write('ي');
    } else if (_diacritics.hasMatch(c)) {
      // tashkeel and tatweel carry no identity
    } else {
      b.write(c);
    }
  }
  return b.toString().toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Active products in [categoryId] matching [query] by name, SKU or barcode.
/// An exact barcode/SKU match comes first, then names that start with the
/// query, then the rest in their given order.
List<ProductData> searchProducts(
  List<ProductData> products, {
  required String query,
  String? categoryId,
}) {
  final q = foldSearch(query);
  final hits = <(int, int, ProductData)>[];
  for (final (i, p) in products.indexed) {
    if (!(p.isActive ?? true)) continue;
    if (categoryId != null && p.category != categoryId) continue;
    if (q.isEmpty) {
      hits.add((0, i, p));
      continue;
    }
    final name = foldSearch(p.name ?? '');
    final sku = foldSearch(p.sku ?? '');
    final code = foldSearch(p.barcode ?? '');
    final rank = (code == q || sku == q)
        ? 0
        : name.startsWith(q)
        ? 1
        : (name.contains(q) || sku.contains(q) || code.contains(q))
        ? 2
        : -1;
    if (rank >= 0) hits.add((rank, i, p));
  }
  if (q.isNotEmpty) {
    hits.sort(
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
    );
  }
  return [for (final h in hits) h.$3];
}
