import 'package:amana_pos/features/devices/domain/entities/printer_device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrinterDevice JSON', () {
    test('network printer round-trips with type and port', () {
      const device = PrinterDevice(
        name: 'SAM4s GIANT-100',
        address: '192.168.1.50',
        type: PrinterConnectionType.network,
        port: 9100,
      );

      expect(PrinterDevice.fromJson(device.toJson()), device);
    });

    test('bluetooth printer round-trips', () {
      const device = PrinterDevice(name: 'BT Printer', address: 'AA:BB:CC');

      expect(PrinterDevice.fromJson(device.toJson()), device);
    });

    test('BLE printer round-trips with type', () {
      const device = PrinterDevice(
        name: 'BLE Thermal',
        address: 'F0:E1:D2:C3:B4:A5',
        type: PrinterConnectionType.ble,
      );

      expect(PrinterDevice.fromJson(device.toJson()), device);
    });

    test('legacy JSON without type defaults to bluetooth', () {
      final device = PrinterDevice.fromJson(const {
        'name': 'Old printer',
        'address': 'AA:BB:CC',
      });

      expect(device.type, PrinterConnectionType.bluetooth);
      expect(device.port, PrinterDevice.defaultNetworkPort);
    });

    test('displayAddress includes port only for network printers', () {
      const network = PrinterDevice(
        name: 'LAN',
        address: '10.0.0.5',
        type: PrinterConnectionType.network,
        port: 9100,
      );
      const bluetooth = PrinterDevice(name: 'BT', address: 'AA:BB:CC');

      expect(network.displayAddress, '10.0.0.5:9100');
      expect(bluetooth.displayAddress, 'AA:BB:CC');
    });
  });

  test('isLikelyPrinter recognises common printer names only', () {
    bool likely(String n) =>
        PrinterDevice(name: n, address: 'x').isLikelyPrinter;
    for (final n in [
      'PT-210',
      'MPT-II',
      'BlueTooth Printer',
      'RPP02N',
      'XP-58',
    ]) {
      expect(likely(n), isTrue, reason: n);
    }
    for (final n in ['Galaxy Buds', 'JBL Flip', 'Mi Band 7', '']) {
      expect(likely(n), isFalse, reason: n);
    }
    expect(
      const PrinterDevice(
        name: 'Printer',
        address: '1.2.3.4',
        type: PrinterConnectionType.network,
      ).isLikelyPrinter,
      isFalse,
    );
  });

  test(
    'paper width: handheld BT is 58, 80mm names and LAN are 80, user wins',
    () {
      int mm(
        String n, {
        PrinterConnectionType t = PrinterConnectionType.bluetooth,
        int? set,
      }) => PrinterDevice(
        name: n,
        address: 'x',
        type: t,
        paperMm: set,
      ).effectivePaperMm;
      expect(mm('PT-210'), 58);
      expect(mm('BlueTooth Printer'), 58);
      expect(mm('SAM4s Compact 3"'), 80);
      expect(mm('XP-80C'), 80);
      expect(mm('GIANT-100', t: PrinterConnectionType.network), 80);
      expect(mm('PT-210', set: 80), 80);
      expect(mm('SAM4s Compact 3"', set: 58), 58);
      final p = const PrinterDevice(name: 'PT-210', address: 'x').withPaper(80);
      expect(PrinterDevice.fromJson(p.toJson()).paperMm, 80);
    },
  );
}
