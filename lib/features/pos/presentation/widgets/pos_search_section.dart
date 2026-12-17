import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The sell-screen search field. [PosBloc.state.searchQuery] is the single
/// source of truth: the app-wide bloc outlives this widget, so a rebuilt
/// field (tab switch) must show the query that is still filtering the list,
/// and a query reset elsewhere (sale done, refresh) must empty the field.
class PosSearchSection extends StatefulWidget {
  final TextEditingController searchCtrl;

  const PosSearchSection({super.key, required this.searchCtrl});

  @override
  State<PosSearchSection> createState() => _PosSearchSectionState();
}

class _PosSearchSectionState extends State<PosSearchSection> {
  TextEditingController get searchCtrl => widget.searchCtrl;

  @override
  void initState() {
    super.initState();
    _syncField(context.read<PosBloc>().state.searchQuery);
  }

  void _syncField(String query) {
    if (searchCtrl.text == query) return;
    searchCtrl.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PosBloc, PosState>(
      listenWhen: (prev, curr) => prev.searchQuery != curr.searchQuery,
      listener: (_, state) => _syncField(state.searchQuery),
      child: _field(context),
    );
  }

  Widget _field(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.md,
        0,
        ds.space.md,
        ds.space.sm,
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: searchCtrl,
        builder: (context, value, _) => DsSearchField(
          controller: searchCtrl,
          placeholder: context.tr.posSearchHint,
          keyboardType: TextInputType.text,
          onChanged: (value) =>
              context.read<PosBloc>().add(PosSearchChanged(value)),
          trailing: value.text.isNotEmpty
              ? null
              : DsPressable(
                  onPressed: () => _openScanner(context),
                  child: SizedBox(
                    width: ds.space.touch(),
                    height: ds.space.touch(),
                    child: Center(
                      child: DsIcon(
                        PhosphorIconsRegular.scan,
                        size: 22,
                        color: ds.color.globalForegroundSecondary,
                        semanticLabel: context.tr.posScanBarcode,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _openScanner(BuildContext context) async {
    final barcode = await Navigator.of(
      context,
    ).pushNamed<String>(RouteStrings.barcodeScannerScreen);

    if (!context.mounted) return;
    if (barcode == null || barcode.trim().isEmpty) return;

    final cleanBarcode = barcode.trim();
    final productState = context.read<ProductBloc>().state;

    final matches = productState.products
        .where((item) => item.barcode?.trim() == cleanBarcode)
        .toList();

    // Two products on one barcode: never pick one silently. Show them both.
    if (matches.length > 1) {
      context.read<PosBloc>().add(PosSearchChanged(cleanBarcode));
      return;
    }
    final product = matches.firstOrNull;

    if (product == null) {
      GlobalSnackBar.show(
        message: context.tr.posBarcodeNotFound(cleanBarcode),
        isError: true,
      );
      return;
    }

    context.read<PosBloc>().add(PosAddProduct(product));

    GlobalSnackBar.show(
      message: context.tr.posAddedToCart(product.name ?? context.tr.product),
    );
  }
}
