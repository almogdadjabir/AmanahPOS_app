import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/data/customer_profile_reader.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_style.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/sale_detail_screen.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

/// "Today" / "Yesterday" / "2 Nov", with the year once it is not this one.
String customerDay(BuildContext context, DateTime date) {
  final clock = getIt<BusinessClock>();
  final days = clock.daysAgo(date);
  if (days == 0) return context.tr.shDateToday;
  if (days == 1) return context.tr.shDateYesterday;
  final wall = clock.toBusinessWallTime(date);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final thisYear = clock.toBusinessWallTime(DateTime.now().toUtc()).year;
  return DateFormat(
    wall.year == thisYear ? 'd MMM' : 'd MMM yyyy',
    locale,
  ).format(wall);
}

/// [customerDay], and today's entries also say the time.
String customerWhen(BuildContext context, DateTime date) {
  final day = customerDay(context, date);
  return getIt<BusinessClock>().daysAgo(date) == 0
      ? '$day ${saleTime(date)}'
      : day;
}

/// Rows of receipts; a tap opens the receipt.
class CustomerPurchaseList extends StatelessWidget {
  const CustomerPurchaseList({
    super.key,
    required this.sales,
    required this.reader,
  });

  final List<SaleHistoryItem> sales;
  final CustomerProfileReader reader;

  Future<void> _open(BuildContext context, SaleHistoryItem row) async {
    final full = await reader.sale(row.id ?? '');
    if (!context.mounted) return;
    await SaleDetailScreen.open(context, full ?? row);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    return CustomerCard(
      children: [
        for (final s in sales)
          CustomerRowTile(
            onTap: () => _open(context, s),
            title: s.receiptNumber ?? '',
            subtitle: [
              customerWhen(context, s.createdAt),
              tr.itemCount(s.itemCount),
              salePaymentName(context, s.paymentMethod),
            ].join(' · '),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: ds.space(12),
              children: [
                CustomerText(saleNumber(s.total), size: 16),
                const CustomerCaret(),
              ],
            ),
          ),
      ],
    );
  }
}

/// "See all": every receipt of one customer.
void openCustomerPurchases(
  BuildContext context, {
  required CustomerProfileReader reader,
  required String customerId,
}) {
  Navigator.of(context).push(
    motionPageRoute(
      _CustomerPurchasesScreen(reader: reader, customerId: customerId),
    ),
  );
}

class _CustomerPurchasesScreen extends StatefulWidget {
  const _CustomerPurchasesScreen({
    required this.reader,
    required this.customerId,
  });

  final CustomerProfileReader reader;
  final String customerId;

  @override
  State<_CustomerPurchasesScreen> createState() =>
      _CustomerPurchasesScreenState();
}

class _CustomerPurchasesScreenState extends State<_CustomerPurchasesScreen> {
  late final Stream<CustomerPurchases> _purchases = widget.reader
      .watchPurchases(widget.customerId);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPage.pushed(
      title: context.tr.cuPurchases,
      child: StreamBuilder<CustomerPurchases>(
        stream: _purchases,
        builder: (context, snap) {
          final sales = snap.data?.sales ?? const <SaleHistoryItem>[];
          if (sales.isEmpty) return const SizedBox.shrink();
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              DsPage.contentTop(context) + ds.space.sm,
              ds.space.md,
              MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
            ),
            child: CustomerPurchaseList(sales: sales, reader: widget.reader),
          );
        },
      ),
    );
  }
}
