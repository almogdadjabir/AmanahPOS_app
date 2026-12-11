part of 'printer_bloc.dart';

enum PrinterStatus {
  notConnected,
  connecting,
  connected,
  connectionFailed,
  printing,
  printSuccess,
  printFailed,
}

extension PrinterStatusX on PrinterStatus {
  bool get isBusy =>
      this == PrinterStatus.connecting || this == PrinterStatus.printing;

  bool get isConnected =>
      this == PrinterStatus.connected ||
      this == PrinterStatus.printing ||
      this == PrinterStatus.printSuccess;
}

class PrinterState extends Equatable {
  final PrinterStatus status;
  final PrinterDevice? savedPrinter;
  final List<PrinterDevice> availableDevices;
  final bool isScanning;

  /// Print each finished sale's receipt without being asked.
  final bool autoPrint;

  /// Typed reason for the last failure; the UI maps it to a localized
  /// message. Null when the last operation succeeded.
  final PrinterError? error;

  const PrinterState({
    this.status = PrinterStatus.notConnected,
    this.savedPrinter,
    this.availableDevices = const [],
    this.isScanning = false,
    this.autoPrint = true,
    this.error,
  });

  bool get hasSavedPrinter => savedPrinter != null;

  PrinterState copyWith({
    PrinterStatus? status,
    PrinterDevice? savedPrinter,
    bool clearSavedPrinter = false,
    List<PrinterDevice>? availableDevices,
    bool? isScanning,
    bool? autoPrint,
    PrinterError? error,
    bool clearError = false,
  }) {
    return PrinterState(
      status: status ?? this.status,
      savedPrinter: clearSavedPrinter
          ? null
          : (savedPrinter ?? this.savedPrinter),
      availableDevices: availableDevices ?? this.availableDevices,
      isScanning: isScanning ?? this.isScanning,
      autoPrint: autoPrint ?? this.autoPrint,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    status,
    savedPrinter,
    availableDevices,
    isScanning,
    autoPrint,
    error,
  ];
}
