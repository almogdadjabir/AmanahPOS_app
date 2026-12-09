import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/devices/domain/entities/printer_device.dart';
import 'package:amana_pos/features/devices/domain/printer_error.dart';
import 'package:amana_pos/features/devices/presentation/bloc/printer_bloc.dart';
import 'package:amana_pos/features/devices/presentation/printer_l10n.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

/// Settings → Receipt printer.
///
/// iOS Settings style page: the default printer is a card with its status and
/// two actions; nearby search and add-by-IP sit below it.
class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PrinterBloc>().add(const PrinterScanRequested());
  }

  void _onStateChanged(BuildContext context, PrinterState state) {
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
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPage.pushed(
      title: context.tr.printerScreenTitle,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DsMetrics.maxContentWidth,
          ),
          child: BlocConsumer<PrinterBloc, PrinterState>(
            listenWhen: (p, c) => p.status != c.status,
            listener: _onStateChanged,
            builder: (context, state) => ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.md,
                MediaQuery.paddingOf(context).top + ds.space.md,
                ds.space.md,
                MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
              ),
              children: [_Body(state: state)],
            ),
          ),
        ),
      ),
    );
  }
}

bool _isPermissionError(PrinterError? e) =>
    e == PrinterError.bluetoothOff || e == PrinterError.permissionDenied;

// ── Body ─────────────────────────────────────────────────────────────────────

class _Body extends StatelessWidget {
  const _Body({required this.state});

  final PrinterState state;

  Future<void> _addByIp(BuildContext context) async {
    final bloc = context.read<PrinterBloc>();
    final tr = context.tr;
    final device = await showDsSheet<PrinterDevice>(
      context,
      builder: (_) => const _NetworkPrinterSheet(),
    );
    if (device != null) {
      bloc.add(PrinterDeviceSelected(device));
      GlobalSnackBar.showSuccess(message: tr.printerSavedAsDefault);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final error = state.error;
    final permError = _isPermissionError(error) && !state.isScanning;
    final otherError = error != null && !permError && !state.isScanning;
    final devices = state.availableDevices
        .where((d) => d != state.savedPrinter)
        .toList();
    final showEmpty =
        !state.hasSavedPrinter &&
        !state.isScanning &&
        devices.isEmpty &&
        !permError;

    final ipRow = _IconRow(
      icon: PhosphorIconsRegular.plus,
      tone: DsBeautifulIconTone.violet,
      title: tr.prnAddByIp,
      hasChevron: true,
      onTap: () => _addByIp(context),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.md,
      children: [
        if (permError) ...[
          DsInlineAlert.negative(
            title: tr.prnBtOffTitle,
            message: tr.prnBtOffBody,
          ),
          DsFormGroup(
            children: [
              _ActionRow(
                label: tr.prnOpenSettings,
                onTap: () => openAppSettings(),
              ),
            ],
          ),
          if (state.hasSavedPrinter) _SavedCard(state: state),
        ] else ...[
          if (otherError)
            DsInlineAlert.negative(
              message: printerErrorMessage(context, error),
            ),
          if (state.hasSavedPrinter) _SavedCard(state: state),
        ],
        if (showEmpty) ...[
          DsEmptyView(
            icon: PhosphorIconsRegular.printer,
            title: tr.prnNoPrinterTitle,
            message: tr.prnNoPrinterBody,
            actionLabel: tr.prnSearchNearby,
            onAction: () =>
                context.read<PrinterBloc>().add(const PrinterScanRequested()),
          ),
          DsFormGroup(footer: tr.prnIpFoot, children: [ipRow]),
        ] else if (permError && !state.hasSavedPrinter)
          DsFormGroup(footer: tr.prnIpFoot, children: [ipRow])
        else
          DsFormGroup(
            header: tr.prnOther,
            footer: state.isScanning ? tr.prnNearFoot : tr.prnIpFoot,
            children: [
              if (!permError)
                _IconRow(
                  icon: PhosphorIconsRegular.magnifyingGlass,
                  tone: DsBeautifulIconTone.brand,
                  isBusy: state.isScanning,
                  title: state.isScanning
                      ? tr.prnSearching
                      : tr.prnSearchNearby,
                  onTap: state.isScanning
                      ? null
                      : () => context.read<PrinterBloc>().add(
                          const PrinterScanRequested(),
                        ),
                ),
              for (final d in devices) _DeviceRow(device: d),
              ipRow,
            ],
          ),
      ],
    );
  }
}

// ── Saved printer card ───────────────────────────────────────────────────────

class _SavedCard extends StatelessWidget {
  const _SavedCard({required this.state});

  final PrinterState state;

  Future<void> _forget(BuildContext context) async {
    final tr = context.tr;
    final bloc = context.read<PrinterBloc>();
    final ok = await showDsConfirmSheet(
      context,
      title: tr.printerForgetConfirmTitle,
      message: tr.printerForgetConfirmBody,
      confirmLabel: tr.prnForget,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (ok) bloc.add(const PrinterForgotten());
  }

  void _testPrint(BuildContext context) {
    final name =
        context.read<AuthBloc>().state.defaultBusiness?.name ?? 'AmanaPOS';
    context.read<PrinterBloc>().add(
      PrinterTestPrintRequested(businessName: name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final tr = context.tr;
    final printer = state.savedPrinter!;
    final status = state.status;
    final connected = status.isConnected;
    final busy = status.isBusy;
    final statusColor = busy
        ? colors.systemWarningForegroundPrimary
        : connected
        ? colors.systemPositiveForegroundPrimary
        : colors.globalForegroundTertiary;
    final statusLabel = busy
        ? status.label(context)
        : connected
        ? tr.printerStatusConnected
        : tr.printerStatusNotConnected;

    return DsFormGroup(
      children: [
        Padding(
          padding: EdgeInsets.all(ds.space.md),
          child: Row(
            spacing: ds.space.sm,
            children: [
              DsBeautifulIcon(
                PhosphorIconsRegular.printer,
                tone: connected
                    ? DsBeautifulIconTone.brand
                    : DsBeautifulIconTone.info,
                size: DsBeautifulIconSize.lg,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: ds.space.xs2,
                  children: [
                    DsText.headline(
                      printer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: DsText.footnote(
                          printer.displayAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          color: colors.globalForegroundTertiary,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: ds.space.xs,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(dimension: ds.space(7)),
                        ),
                        DsText.footnote(statusLabel, color: statusColor),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (connected)
          _ActionRow(
            label: tr.prnTestReceipt,
            icon: PhosphorIconsRegular.receipt,
            onTap: busy ? null : () => _testPrint(context),
          )
        else
          _ActionRow(
            label: tr.printerConnect,
            isBusy: busy,
            onTap: busy
                ? null
                : () => context.read<PrinterBloc>().add(
                    const PrinterConnectRequested(),
                  ),
          ),
        _ActionRow(
          label: tr.prnForget,
          isDestructive: true,
          onTap: busy ? null : () => _forget(context),
        ),
      ],
    );
  }
}

/// Centred row button (Test receipt / Connect / Forget / Open Settings).
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.onTap,
    this.icon,
    this.isDestructive = false,
    this.isBusy = false,
  });

  final String label;
  final IconData? icon;
  final bool isDestructive;
  final bool isBusy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final color = isDestructive
        ? colors.systemNegativeForegroundPrimary
        : ds.brand.brandForegroundPrimary;

    return DsFormRow(
      onTap: onTap,
      minHeight: 50,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: ds.space.xs,
        children: [
          if (isBusy)
            DsSpinner(color: color)
          else if (icon != null)
            DsIcon(icon!, color: color),
          DsText.headline(
            label,
            color: onTap == null && !isBusy
                ? colors.globalForegroundDisabled
                : color,
          ),
        ],
      ),
    );
  }
}

// ── Rows ─────────────────────────────────────────────────────────────────────

class _IconRow extends StatelessWidget {
  const _IconRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.onTap,
    this.isBusy = false,
    this.hasChevron = false,
  });

  final IconData icon;
  final DsBeautifulIconTone tone;
  final String title;
  final bool isBusy;
  final bool hasChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsFormRow(
      onTap: onTap,
      hasChevron: hasChevron,
      minHeight: 54,
      child: Row(
        spacing: ds.space.sm,
        children: [
          // DsSpinner has no intrinsic size by design, so it needs a fixed
          // box here; matched to the icon it replaces so the row doesn't
          // jump when the state flips.
          isBusy
              ? SizedBox(
                  width: ds.space(48),
                  height: ds.space(48),
                  child: const DsSpinner(),
                )
              : DsBeautifulIcon(icon, tone: tone),
          Expanded(
            child: DsText.body(
              title,
              color: hasChevron
                  ? ds.color.globalForegroundPrimary
                  : ds.brand.brandForegroundPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.device});

  final PrinterDevice device;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final network = device.isNetwork;

    return DsFormRow(
      onTap: () {
        context.read<PrinterBloc>().add(PrinterDeviceSelected(device));
        GlobalSnackBar.showSuccess(message: tr.printerSavedAsDefault);
      },
      minHeight: 64,
      child: Row(
        spacing: ds.space.sm,
        children: [
          DsBeautifulIcon(
            network
                ? PhosphorIconsRegular.wifiHigh
                : PhosphorIconsRegular.bluetooth,
            tone: network
                ? DsBeautifulIconTone.violet
                : DsBeautifulIconTone.info,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsText.body(
                  device.name.isEmpty ? device.address : device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DsText.footnote(
                      device.displayAddress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          DsText.headline(
            tr.printerConnect,
            color: ds.brand.brandForegroundPrimary,
          ),
        ],
      ),
    );
  }
}

// ── Add by IP sheet ──────────────────────────────────────────────────────────

class _NetworkPrinterSheet extends StatefulWidget {
  const _NetworkPrinterSheet();

  @override
  State<_NetworkPrinterSheet> createState() => _NetworkPrinterSheetState();
}

class _NetworkPrinterSheetState extends State<_NetworkPrinterSheet> {
  static final _ipPattern = RegExp(
    r'^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}'
    r'(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$',
  );

  final _nameController = TextEditingController();
  final _ipController = TextEditingController();
  final _portController = TextEditingController(
    text: '${PrinterDevice.defaultNetworkPort}',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  bool get _ipValid => _ipPattern.hasMatch(_ipController.text.trim());

  bool get _portValid {
    final port = int.tryParse(_portController.text.trim());
    return port != null && port > 0 && port <= 65535;
  }

  void _submit() {
    if (!_ipValid || !_portValid) return;
    final name = _nameController.text.trim();
    Navigator.of(context).pop(
      PrinterDevice(
        name: name.isEmpty ? context.tr.printerNetworkLabel : name,
        address: _ipController.text.trim(),
        type: PrinterConnectionType.network,
        port: int.parse(_portController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return DsOverlay(
      title: tr.prnNetworkTitle,
      leading: DsButton.neutral(
        icon: PhosphorIconsRegular.x,
        semanticLabel: tr.cancel,
        size: DsButtonSize.md,
        onPressed: () => Navigator.of(context).pop(),
      ),
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        onPressed: _ipValid && _portValid ? _submit : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        child: DsFormGroup(
          footer: tr.prnIpFoot,
          children: [
            DsFormRow(
              label: tr.prnName,
              child: DsRowTextField(
                controller: _nameController,
                hint: tr.fmOptional,
                onChanged: (_) => setState(() {}),
              ),
            ),
            DsFormRow(
              label: '${tr.printerIpAddress} *',
              child: DsRowTextField(
                controller: _ipController,
                hint: '192.168.1.50',
                isNumeric: true,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
            ),
            DsFormRow(
              label: tr.printerPort,
              child: DsRowTextField(
                controller: _portController,
                isNumeric: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
