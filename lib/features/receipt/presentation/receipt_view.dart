import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/features/devices/presentation/bloc/printer_bloc.dart';
import 'package:amana_pos/features/devices/presentation/printer_l10n.dart';
import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:amana_pos/features/receipt/data/receipt_context_loader.dart';
import 'package:amana_pos/features/receipt/domain/receipt_doc.dart';
import 'package:amana_pos/features/receipt/domain/receipt_doc_builder.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_paper.dart';
import 'package:amana_pos/features/receipt/services/receipt_export.dart';
import 'package:amana_pos/features/receipt/services/receipt_raster_encoder.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The receipt of one sale: the paper exactly as it prints, and what to do
/// with it (print, share as image, share as PDF). The same paper is used for
/// the screen, the image, the PDF and the thermal printer.
class ReceiptView extends StatefulWidget {
  const ReceiptView({
    super.key,
    required this.saleId,
    this.showPaper = true,
    this.autoPrint = false,
  });

  final String saleId;

  /// False on the sale-complete sheet: the receipt is not shown there (it
  /// would crowd the sheet); the buttons still print and share it.
  final bool showPaper;

  /// On the sale-complete sheet: print once, by itself, when the printer is
  /// connected and the user left automatic printing on.
  final bool autoPrint;

  @override
  State<ReceiptView> createState() => _ReceiptViewState();
}

class _ReceiptViewState extends State<ReceiptView> {
  late final Future<(ReceiptDoc, ReceiptSettings)?> _load = _loadDoc();
  bool _busy = false;
  ReceiptSettings _settings = ReceiptSettings.defaults;

  @override
  void initState() {
    super.initState();
    if (widget.autoPrint) {
      _load.then((data) async {
        if (data == null || !mounted) {
          debugPrint('[autoprint] skipped: receipt not loaded');
          return;
        }
        final bloc = context.read<PrinterBloc>();
        var printer = bloc.state;
        // The link may still be coming up (app just started, or a quiet
        // reconnect): give it a few seconds rather than skipping the sale.
        if (printer.status == PrinterStatus.connecting) {
          try {
            printer = await bloc.stream
                .firstWhere((s) => s.status != PrinterStatus.connecting)
                .timeout(const Duration(seconds: 8));
          } catch (_) {
            printer = bloc.state;
          }
        }
        if (!mounted) return;
        if (!printer.autoPrint ||
            !printer.hasSavedPrinter ||
            printer.status != PrinterStatus.connected) {
          debugPrint(
            '[autoprint] skipped: autoPrint=${printer.autoPrint} '
            'saved=${printer.hasSavedPrinter} status=${printer.status}',
          );
          return;
        }
        _settings = data.$2;
        await _print(data.$1);
      });
    }
  }

  Future<(ReceiptDoc, ReceiptSettings)?> _loadDoc() async {
    final db = getIt<OfflineDb>();
    final sale = await LocalSalesHistory(db: db).byId(widget.saleId);
    if (sale == null) return null;
    final ctx = await ReceiptContextLoader(
      db,
      logos: BusinessLogoStore(),
    ).load(sale);
    final doc = buildReceiptDoc(
      sale,
      business: ctx.business,
      cashierName: ctx.cashierName,
      customerName: ctx.customerName,
      customerOwes: ctx.customerOwes,
    );
    return (doc, ctx.settings);
  }

  /// The paper drawn off screen, as a picture.
  Future<RenderedReceipt> _render(ReceiptDoc doc, {int? paperMm}) async {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The off-screen paper is captured after one frame: have the logo decoded
    // first so it is not blank in the shared picture or the print.
    final logo = _settings.showLogo ? doc.logo : null;
    if (logo != null) {
      try {
        await precacheImage(MemoryImage(logo), context);
      } catch (_) {
        // An unreadable picture just leaves the header without it.
      }
    }
    if (!mounted) throw StateError('The receipt screen was closed.');
    // Printing lays the paper out for the roll in the printer, not the
    // business default, or the right edge (amounts, totals) is cut off.
    final settings = paperMm == null
        ? _settings
        : ReceiptSettings(
            paperMm: paperMm,
            showLogo: _settings.showLogo,
            footer: _settings.footer,
          );
    return renderReceiptWidgetPng(
      context,
      ReceiptPaper(doc: doc, settings: settings, l: context.tr, isRtl: rtl),
      width: ReceiptPaper.widthFor(settings.paperMm),
    );
  }

  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } catch (e, st) {
      debugPrint('Receipt action failed: $e\n$st');
      if (mounted) {
        GlobalSnackBar.showError(message: context.tr.shReceiptFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareImage(ReceiptDoc doc) => _run(() async {
    final origin = _origin();
    final r = await _render(doc);
    await shareReceiptImage(r.png, number: doc.number, origin: origin);
  });

  Future<void> _sharePdf(ReceiptDoc doc) => _run(() async {
    final origin = _origin();
    final r = await _render(doc);
    final pdf = await buildReceiptPdf(
      r.png,
      widthPx: r.width,
      heightPx: r.height,
    );
    await shareReceiptPdf(pdf, number: doc.number, origin: origin);
  });

  Future<void> _print(ReceiptDoc doc) => _run(() async {
    final saved = context.read<PrinterBloc>().state.savedPrinter;
    final paperMm = saved?.effectivePaperMm ?? _settings.paperMm;
    final r = await _render(doc, paperMm: paperMm);
    final bytes = await encodeReceiptRaster(r.png, paperMm: paperMm);
    if (!mounted) return;
    context.read<PrinterBloc>().add(PrinterRawPrintRequested(bytes));
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return FutureBuilder<(ReceiptDoc, ReceiptSettings)?>(
      future: _load,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Padding(
            padding: EdgeInsets.all(ds.space.xl),
            child: Center(
              child: SizedBox(
                width: ds.space(24),
                height: ds.space(24),
                child: const DsSpinner(),
              ),
            ),
          );
        }
        final data = snap.data;
        if (data == null) {
          return Padding(
            padding: EdgeInsets.all(ds.space.xl),
            child: Center(child: DsText.body(tr.rcLoadFailed)),
          );
        }
        final (doc, settings) = data;
        _settings = settings;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.md,
          children: [
            if (widget.showPaper)
              Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: ds.color.globalBackgroundMuted,
                      width: DsLayers.hairline(context),
                    ),
                    boxShadow: DsEffects.shadowDefault(ds.color.shadowDefault),
                  ),
                  child: ReceiptPaper(
                    doc: doc,
                    settings: settings,
                    l: tr,
                    isRtl: rtl,
                  ),
                ),
              ),
            DsList(
              hasBackground: true,
              hasDivider: true,
              children: [
                _PrintRow(onPrint: _busy ? null : () => _print(doc)),
                DsListItem(
                  leading: DsListLeading.glyph(PhosphorIconsRegular.export),
                  onTap: _busy ? null : () => _shareImage(doc),
                  child: DsListText.oneLine(tr.rcShareImage),
                ),
                DsListItem(
                  leading: DsListLeading.glyph(PhosphorIconsRegular.export),
                  onTap: _busy ? null : () => _sharePdf(doc),
                  child: DsListText.oneLine(tr.rcSharePdf),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _PrintRow extends StatelessWidget {
  const _PrintRow({required this.onPrint});

  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return BlocConsumer<PrinterBloc, PrinterState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case PrinterStatus.printSuccess:
            GlobalSnackBar.showSuccess(
              message: context.tr.printerStatusPrintSuccess,
            );
          case PrinterStatus.printFailed:
          case PrinterStatus.connectionFailed:
            final error = state.error;
            if (error != null) {
              GlobalSnackBar.showError(
                message: printerErrorMessage(context, error),
              );
            }
          default:
            break;
        }
      },
      builder: (context, state) {
        if (!state.hasSavedPrinter) {
          return DsListItem(
            leading: DsListLeading.glyph(PhosphorIconsRegular.printer),
            onTap: () => Navigator.of(
              context,
            ).pushNamed(RouteStrings.printerSettingsScreen),
            child: DsListText.oneLine(context.tr.printerSetUp),
          );
        }
        final isBusy = state.status.isBusy;
        return DsListItem(
          leading: DsListLeading.glyph(
            PhosphorIconsRegular.printer,
            color: ds.brand.brandForegroundPrimary,
          ),
          trailing: isBusy
              ? SizedBox(
                  width: ds.space(16),
                  height: ds.space(16),
                  child: const DsSpinner(),
                )
              : null,
          onTap: isBusy ? null : onPrint,
          child: DsListText.oneLine(
            isBusy ? state.status.label(context) : context.tr.rcPrint,
          ),
        );
      },
    );
  }
}

/// Opens the receipt of [saleId] in a sheet (sale detail, history).
Future<void> showReceiptSheet(BuildContext context, String saleId) {
  return showDsSheet<void>(
    context,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * 0.94,
      ),
      child: DsOverlay(
        title: ctx.tr.receipt,
        child: SingleChildScrollView(
          padding: EdgeInsetsDirectional.symmetric(horizontal: ctx.ds.space.md),
          child: ReceiptView(saleId: saleId),
        ),
      ),
    ),
  );
}
