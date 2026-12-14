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
/// Laid out like the iOS Bluetooth screen: my printer on top with what it is
/// doing, other printers below, cable / Wi-Fi printers added by address.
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
                DsPage.contentTop(context) + ds.space.md,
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
    final isFirstTime =
        !state.hasSavedPrinter && !state.isScanning && devices.isEmpty;
    void scan() =>
        context.read<PrinterBloc>().add(const PrinterScanRequested());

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
        ] else if (otherError)
          DsInlineAlert.negative(message: printerErrorMessage(context, error)),
        if (state.hasSavedPrinter) _SavedCard(state: state),
        if (!permError)
          if (isFirstTime)
            _FirstTimeCard(onFind: scan)
          else
            _NearbyGroup(state: state, devices: devices, onSearch: scan),
        DsFormGroup(
          children: [
            _IconRow(
              icon: PhosphorIconsFill.wifiHigh,
              tone: DsIconTileTone.indigo,
              title: tr.prnAddByIp,
              subtitle: tr.prnCableHint,
              hasChevron: true,
              onTap: () => _addByIp(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// No printer yet and nothing found: one thing to do.
class _FirstTimeCard extends StatelessWidget {
  const _FirstTimeCard({required this.onFind});

  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final colors = ds.color;

    return Container(
      padding: EdgeInsets.all(ds.space.md),
      decoration: ShapeDecoration(
        color: colors.globalBackgroundElevated,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.xl3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: DsBeautifulIcon(
              PhosphorIconsFill.printer,
              tone: DsBeautifulIconTone.info,
              size: DsBeautifulIconSize.lg,
            ),
          ),
          SizedBox(height: ds.space.sm),
          DsText.title2(tr.prnNoPrinterTitle, align: TextAlign.center),
          SizedBox(height: ds.space.xs2),
          DsText.footnote(
            tr.prnNoPrinterBody,
            align: TextAlign.center,
            color: colors.globalForegroundSecondary,
          ),
          SizedBox(height: ds.space.md),
          DsButton.primary(label: tr.prnFindMine, onPressed: onFind),
        ],
      ),
    );
  }
}

/// Printers found around the phone. The spinner sits beside the header, as
/// on the iOS Bluetooth screen.
class _NearbyGroup extends StatelessWidget {
  const _NearbyGroup({
    required this.state,
    required this.devices,
    required this.onSearch,
  });

  final PrinterState state;
  final List<PrinterDevice> devices;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final header = state.hasSavedPrinter ? tr.prnOther : tr.prnNearby;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            ds.space.md,
            0,
            ds.space.md,
            ds.space.xs,
          ),
          child: Row(
            spacing: ds.space.xs,
            children: [
              DsText.footnote(
                header,
                color: ds.color.globalForegroundSecondary,
              ),
              if (state.isScanning)
                SizedBox.square(
                  dimension: ds.space(14),
                  child: DsSpinner(color: ds.color.globalForegroundSecondary),
                ),
            ],
          ),
        ),
        DsFormGroup(
          footer: devices.isEmpty ? null : tr.prnTapConnect,
          children: [
            for (final d in devices) _DeviceRow(device: d),
            if (!state.isScanning)
              _ActionRow(label: tr.prnSearchNearby, onTap: onSearch)
            else if (devices.isEmpty)
              DsFormRow(
                minHeight: 54,
                child: DsText.body(
                  tr.prnSearching,
                  color: ds.color.globalForegroundSecondary,
                ),
              ),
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
        : colors.globalForegroundSecondary;
    final statusLabel = busy
        ? status.label(context)
        : connected
        ? tr.prnReady
        : tr.printerStatusNotConnected;

    return DsFormGroup(
      header: tr.prnMine,
      footer: connected || busy ? null : tr.prnOffHint,
      children: [
        _IconRow(
          icon: PhosphorIconsFill.printer,
          tone: connected ? DsIconTileTone.green : DsIconTileTone.gray,
          title: printer.name,
          subtitle: statusLabel,
          subtitleColor: statusColor,
        ),
        if (busy)
          _ActionRow(label: tr.prnPleaseWait, isBusy: true, onTap: null)
        else if (connected)
          _ActionRow(
            label: tr.prnTestReceipt,
            icon: PhosphorIconsRegular.receipt,
            onTap: () => _testPrint(context),
          )
        else
          _ActionRow(
            label: tr.printerConnect,
            onTap: () => context.read<PrinterBloc>().add(
              const PrinterConnectRequested(),
            ),
          ),
        DsFormRow(
          onTap: () {
            // Auto -> 58 -> 80 -> auto
            final next = switch (printer.paperMm) {
              null => 58,
              58 => 80,
              _ => null,
            };
            context.read<PrinterBloc>().add(PrinterPaperChanged(next));
          },
          label: tr.prnPaperWidth,
          child: DsText.body(
            printer.paperMm == null
                ? tr.prnPaperAuto(printer.effectivePaperMm)
                : '${printer.paperMm} mm',
            color: ds.color.globalForegroundSecondary,
          ),
        ),
        DsSwitchRow(
          title: tr.prnAutoPrint,
          value: state.autoPrint,
          onChanged: (v) =>
              context.read<PrinterBloc>().add(PrinterAutoPrintToggled(v)),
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
    final color = onTap == null
        ? colors.globalForegroundDisabled
        : isDestructive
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
            SizedBox.square(
              dimension: ds.space(18),
              child: DsSpinner(color: color),
            )
          else if (icon != null)
            DsIcon(icon!, color: color),
          Flexible(child: DsText.headline(label, color: color)),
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
    this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.onTap,
    this.hasChevron = false,
  });

  final IconData icon;
  final DsIconTileTone tone;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final bool hasChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsFormRow(
      onTap: onTap,
      hasChevron: hasChevron,
      minHeight: 60,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: ds.space.xs),
        child: Row(
          spacing: ds.space.sm,
          children: [
            DsIconTile(icon, tone: tone),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsText.body(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null)
                    DsText.footnote(
                      subtitle!,
                      color:
                          subtitleColor ?? ds.color.globalForegroundSecondary,
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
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

    return _IconRow(
      icon: network ? PhosphorIconsFill.wifiHigh : PhosphorIconsFill.bluetooth,
      tone: network ? DsIconTileTone.indigo : DsIconTileTone.blue,
      title: device.name.isEmpty ? device.address : device.name,
      // The address tells two printers of the same name apart. Isolated so it
      // stays left-to-right inside an Arabic row.
      subtitle: '\u2066${device.displayAddress}\u2069',
      trailing: DsText.headline(
        tr.printerConnect,
        color: ds.brand.brandForegroundPrimary,
      ),
      onTap: () {
        context.read<PrinterBloc>().add(PrinterDeviceSelected(device));
        GlobalSnackBar.showSuccess(message: tr.printerSavedAsDefault);
      },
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
              label: '${tr.prnAddress} *',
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
