import 'package:equatable/equatable.dart';

/// How the app reaches a receipt printer.
///
/// - [bluetooth]: classic (SPP) printers paired in system settings; on
///   iOS/macOS/Windows the underlying plugin speaks BLE through this type.
/// - [ble]: Bluetooth Low Energy printers driven through GATT
///   characteristics (covers BLE-only printers on Android).
/// - [network]: LAN/WiFi printers speaking ESC/POS RAW on TCP port 9100
///   (e.g. SAM4s GIANT-100, which has no Bluetooth radio).
enum PrinterConnectionType { bluetooth, ble, network }

/// A receipt printer the user can save as default.
class PrinterDevice extends Equatable {
  static const int defaultNetworkPort = 9100;

  final String name;

  /// Bluetooth MAC address / BLE remote id, or IP for network printers.
  final String address;

  final PrinterConnectionType type;

  /// TCP port for network printers; ignored for Bluetooth.
  final int port;

  /// Paper roll width in mm set by the user; null means "work it out".
  final int? paperMm;

  const PrinterDevice({
    required this.name,
    required this.address,
    this.type = PrinterConnectionType.bluetooth,
    this.port = defaultNetworkPort,
    this.paperMm,
  });

  factory PrinterDevice.fromJson(Map<String, dynamic> json) {
    return PrinterDevice(
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
      type:
          PrinterConnectionType.values.asNameMap()[json['type']] ??
          PrinterConnectionType.bluetooth,
      port: json['port'] as int? ?? defaultNetworkPort,
      paperMm: json['paperMm'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'type': type.name,
    'port': port,
    'paperMm': paperMm,
  };

  static final RegExp _wideName = RegExp(
    r'80|3"|3 inch|sam4s|compact|^tm-|giant|gp-?(l|d)\d|xp-?(n|q)?(80|\d{3})',
    caseSensitive: false,
  );

  /// The roll width to print for: the user's choice, else a guess from the
  /// name (80 mm models say so), else 58 mm, which is what handheld Bluetooth
  /// printers like the PT-210 use. LAN printers are counter printers: 80 mm.
  int get effectivePaperMm {
    final set = paperMm;
    if (set == 58 || set == 80) return set!;
    if (isNetwork) return 80;
    return _wideName.hasMatch(name) ? 80 : 58;
  }

  PrinterDevice withPaper(int? mm) => PrinterDevice(
    name: name,
    address: address,
    type: type,
    port: port,
    paperMm: mm,
  );

  bool get isNetwork => type == PrinterConnectionType.network;

  bool get isBle => type == PrinterConnectionType.ble;

  static final RegExp _printerName = RegExp(
    r'print|thermal|receipt|pos-?\d|^pt-?\d|^mpt|^mtp|^rpp|^xp-|^zj-|^gp-|'
    r'^hm-|^bt-?\d|^spp|goojprt|sunmi|rongta|hprt|bixolon|epson|sam4s|^tm-',
    caseSensitive: false,
  );

  /// Whether the name looks like a receipt printer (e.g. "PT-210"), used to
  /// rank scan results and to pick a lone printer automatically.
  bool get isLikelyPrinter => !isNetwork && _printerName.hasMatch(name);

  /// "192.168.1.50:9100" for network printers, the MAC for Bluetooth.
  String get displayAddress => isNetwork ? '$address:$port' : address;

  @override
  List<Object?> get props => [name, address, type, port, paperMm];
}
