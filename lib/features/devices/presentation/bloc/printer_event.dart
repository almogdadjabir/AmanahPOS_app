part of 'printer_bloc.dart';

sealed class PrinterEvent extends Equatable {
  const PrinterEvent();

  @override
  List<Object?> get props => [];
}

/// Load the saved printer and silently try to reconnect to it.
class PrinterInitialized extends PrinterEvent {
  const PrinterInitialized();
}

class PrinterScanRequested extends PrinterEvent {
  const PrinterScanRequested();
}

/// User picked a printer from the scan list: save as default and connect.
class PrinterDeviceSelected extends PrinterEvent {
  final PrinterDevice device;

  const PrinterDeviceSelected(this.device);

  @override
  List<Object?> get props => [device];
}

class PrinterConnectRequested extends PrinterEvent {
  const PrinterConnectRequested();
}

class PrinterDisconnectRequested extends PrinterEvent {
  const PrinterDisconnectRequested();
}

/// Remove the saved default printer.
class PrinterForgotten extends PrinterEvent {
  const PrinterForgotten();
}

class PrinterTestPrintRequested extends PrinterEvent {
  final String businessName;

  const PrinterTestPrintRequested({required this.businessName});

  @override
  List<Object?> get props => [businessName];
}

class PrinterReceiptPrintRequested extends PrinterEvent {
  final ReceiptData receipt;

  const PrinterReceiptPrintRequested(this.receipt);

  @override
  List<Object?> get props => [receipt];
}

/// Prints a receipt already turned into ESC/POS raster bytes.
class PrinterRawPrintRequested extends PrinterEvent {
  final List<int> bytes;

  const PrinterRawPrintRequested(this.bytes);

  @override
  List<Object?> get props => [bytes];
}

/// Turns printing a receipt automatically after each sale on or off.
class PrinterAutoPrintToggled extends PrinterEvent {
  final bool enabled;

  const PrinterAutoPrintToggled(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Internal: quietly re-checks the link and reconnects the saved printer.
/// Sent by the bloc's timer and when the app returns to the foreground.
class PrinterLinkChecked extends PrinterEvent {
  const PrinterLinkChecked();
}

/// Sets the saved printer's roll width (58 or 80); null goes back to auto.
class PrinterPaperChanged extends PrinterEvent {
  final int? paperMm;

  const PrinterPaperChanged(this.paperMm);

  @override
  List<Object?> get props => [paperMm];
}
