import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

/// One product's batches still on the shelf of [shopId], oldest first, kept
/// current while the screen is open.
class ProductShelf extends StatefulWidget {
  const ProductShelf({
    super.key,
    required this.shopId,
    required this.productId,
    required this.builder,
  });

  final String? shopId;
  final String? productId;
  final Widget Function(BuildContext context, List<ExpiryBatchRow> batches)
  builder;

  @override
  State<ProductShelf> createState() => _ProductShelfState();
}

class _ProductShelfState extends State<ProductShelf> {
  List<ExpiryBatchRow> _rows = const [];
  StreamSubscription<Set<String>>? _sub;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    if (getIt.isRegistered<DbChangeNotifier>()) {
      _sub = getIt<DbChangeNotifier>().changes.listen((tables) {
        if (tables.contains('expiry_batches') || tables.contains('stock')) {
          _load();
        }
      });
    }
    _load();
  }

  @override
  void didUpdateWidget(ProductShelf old) {
    super.didUpdateWidget(old);
    if (old.shopId == widget.shopId && old.productId == widget.productId)
      return;
    _rows = const [];
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final shop = widget.shopId;
    final product = widget.productId;
    final seq = ++_seq;
    if (shop == null ||
        product == null ||
        !getIt.isRegistered<ExpiryReportStore>()) {
      return;
    }
    try {
      final rows = await getIt<ExpiryReportStore>().productShelf(shop, product);
      if (mounted && seq == _seq) setState(() => _rows = rows);
    } catch (_) {
      // Keep what is shown.
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _rows);
}

/// A section title with an optional note at the other end.
class BatchHeader extends StatelessWidget {
  const BatchHeader(this.title, {super.key, this.note, this.urgent = false});

  final String title;
  final String? note;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = urgent
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.globalForegroundSecondary;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ds.space.xs2,
        ds.space.lg,
        ds.space.xs2,
        ds.space.xs,
      ),
      child: Row(
        spacing: ds.space.xs,
        children: [
          Expanded(child: DsText.footnote(title, color: color)),
          if (note != null) DsText.footnote(note!, color: color),
        ],
      ),
    );
  }
}

/// One line of a batch list: its date and how long it has, then the quantity,
/// or what it will be (`6 → 0`).
class BatchLine {
  const BatchLine({required this.title, required this.qty, this.date});

  /// The batch's `yyyy-MM-dd`, or null for stock added without a date.
  final String? date;
  final String title;

  /// Already formatted.
  final String qty;
}

/// Batches in one card.
class BatchCard extends StatelessWidget {
  const BatchCard({super.key, required this.lines});

  final List<BatchLine> lines;

  /// The shelf as it is: one line per batch.
  factory BatchCard.of(
    BuildContext context,
    List<ExpiryBatchRow> batches, {
    Key? key,
  }) => BatchCard(
    key: key,
    lines: [
      for (final b in batches)
        BatchLine(
          date: b.expiryDate,
          title: expiryShortDate(context, b.expiryDate),
          qty: formatQty(b.qty),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsList(
      hasBackground: true,
      hasDivider: true,
      children: [
        for (final line in lines)
          DsListItem(
            trailing: Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.headline(line.qty),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsText.body(line.title),
                if (line.date != null)
                  _Status(line.date!)
                else
                  DsText.footnote(
                    context.tr.usNotFollowedShort,
                    color: ds.color.globalForegroundTertiary,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.date);

  final String date;

  @override
  Widget build(BuildContext context) {
    final (text, color) = expiryStatus(
      context,
      daysUntil(date, businessWallNow()),
    );
    return DsText.footnote(text, color: color);
  }
}
