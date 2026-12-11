import 'package:amana_pos/features/devices/domain/entities/printer_device.dart';
import 'package:amana_pos/features/devices/domain/entities/receipt_data.dart';
import 'package:amana_pos/features/devices/domain/printer_error.dart';
import 'package:amana_pos/features/devices/domain/usecases/printer_usecase.dart';
import 'package:amana_pos/features/devices/presentation/bloc/printer_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPrinterUseCase extends Mock implements PrinterUseCase {}

const printer = PrinterDevice(name: 'SAM4s Compact 3"', address: 'AA:BB:CC');
const otherPrinter = PrinterDevice(name: 'Generic 58mm', address: '11:22:33');

const receipt = ReceiptData(
  businessName: 'Amana Store',
  reference: 'Ref: RCP-001',
  dateLabel: '12 Jun 2026 10:30',
  lines: [ReceiptLine(name: 'Sugar', quantity: 1, amount: '1,200 SDG')],
  summary: [ReceiptRow(label: 'TOTAL', value: '1,200 SDG', emphasized: true)],
  paymentLabel: 'Cash',
);

void main() {
  late _MockPrinterUseCase useCase;

  setUp(() {
    useCase = _MockPrinterUseCase();
    when(() => useCase.getAutoPrint()).thenAnswer((_) async => true);
  });

  PrinterBloc build() => PrinterBloc(useCase: useCase, observeLifecycle: false);

  group('PrinterInitialized', () {
    blocTest<PrinterBloc, PrinterState>(
      'stays notConnected when no printer is saved',
      build: build,
      setUp: () =>
          when(() => useCase.getSavedPrinter()).thenAnswer((_) async => null),
      act: (bloc) => bloc.add(const PrinterInitialized()),
      expect: () => const <PrinterState>[],
    );

    blocTest<PrinterBloc, PrinterState>(
      'loads saved printer and silently reconnects',
      build: build,
      setUp: () {
        when(() => useCase.getSavedPrinter()).thenAnswer((_) async => printer);
        when(() => useCase.isConnected()).thenAnswer((_) async => false);
        when(() => useCase.connect(printer)).thenAnswer((_) async => true);
      },
      act: (bloc) => bloc.add(const PrinterInitialized()),
      expect: () => const [
        PrinterState(savedPrinter: printer, status: PrinterStatus.connecting),
        PrinterState(savedPrinter: printer, status: PrinterStatus.connected),
      ],
    );

    blocTest<PrinterBloc, PrinterState>(
      'falls back to notConnected (not connectionFailed) when silent '
      'reconnect fails',
      build: build,
      setUp: () {
        when(() => useCase.getSavedPrinter()).thenAnswer((_) async => printer);
        when(() => useCase.isConnected()).thenAnswer((_) async => false);
        when(
          () => useCase.connect(printer),
        ).thenThrow(const PrinterException(PrinterError.connectionFailed));
      },
      act: (bloc) => bloc.add(const PrinterInitialized()),
      expect: () => const [
        PrinterState(savedPrinter: printer, status: PrinterStatus.connecting),
        PrinterState(savedPrinter: printer, status: PrinterStatus.notConnected),
      ],
    );
  });

  group('PrinterScanRequested', () {
    blocTest<PrinterBloc, PrinterState>(
      'emits scanning then discovered devices',
      build: build,
      setUp: () => when(
        () => useCase.scanForDevices(),
      ).thenAnswer((_) async => [printer, otherPrinter]),
      // A saved printer already exists, so a lone likely printer in the
      // results must not be auto-selected over it.
      seed: () => const PrinterState(savedPrinter: otherPrinter),
      act: (bloc) => bloc.add(const PrinterScanRequested()),
      expect: () => const [
        PrinterState(savedPrinter: otherPrinter, isScanning: true),
        PrinterState(
          savedPrinter: otherPrinter,
          availableDevices: [printer, otherPrinter],
        ),
      ],
    );

    blocTest<PrinterBloc, PrinterState>(
      'surfaces typed error when Bluetooth is off',
      build: build,
      setUp: () => when(
        () => useCase.scanForDevices(),
      ).thenThrow(const PrinterException(PrinterError.bluetoothOff)),
      act: (bloc) => bloc.add(const PrinterScanRequested()),
      expect: () => const [
        PrinterState(isScanning: true),
        PrinterState(error: PrinterError.bluetoothOff),
      ],
    );
  });

  group('PrinterDeviceSelected', () {
    blocTest<PrinterBloc, PrinterState>(
      'saves the printer as default and connects',
      build: build,
      setUp: () {
        when(() => useCase.savePrinter(printer)).thenAnswer((_) async {});
        when(() => useCase.connect(printer)).thenAnswer((_) async => true);
      },
      act: (bloc) => bloc.add(const PrinterDeviceSelected(printer)),
      expect: () => const [
        PrinterState(savedPrinter: printer),
        PrinterState(savedPrinter: printer, status: PrinterStatus.connecting),
        PrinterState(savedPrinter: printer, status: PrinterStatus.connected),
      ],
      verify: (_) => verify(() => useCase.savePrinter(printer)).called(1),
    );

    blocTest<PrinterBloc, PrinterState>(
      'reports connectionFailed when the printer refuses',
      build: build,
      setUp: () {
        when(() => useCase.savePrinter(printer)).thenAnswer((_) async {});
        when(() => useCase.connect(printer)).thenAnswer((_) async => false);
      },
      act: (bloc) => bloc.add(const PrinterDeviceSelected(printer)),
      expect: () => const [
        PrinterState(savedPrinter: printer),
        PrinterState(savedPrinter: printer, status: PrinterStatus.connecting),
        PrinterState(
          savedPrinter: printer,
          status: PrinterStatus.connectionFailed,
          error: PrinterError.connectionFailed,
        ),
      ],
    );
  });

  group('PrinterConnectRequested', () {
    blocTest<PrinterBloc, PrinterState>(
      'errors with noPrinterSaved when nothing is saved',
      build: build,
      act: (bloc) => bloc.add(const PrinterConnectRequested()),
      expect: () => const [PrinterState(error: PrinterError.noPrinterSaved)],
    );
  });

  group('PrinterDisconnectRequested', () {
    blocTest<PrinterBloc, PrinterState>(
      'disconnects and returns to notConnected',
      build: build,
      seed: () => const PrinterState(
        savedPrinter: printer,
        status: PrinterStatus.connected,
      ),
      setUp: () => when(() => useCase.disconnect()).thenAnswer((_) async {}),
      act: (bloc) => bloc.add(const PrinterDisconnectRequested()),
      expect: () => const [
        PrinterState(savedPrinter: printer, status: PrinterStatus.notConnected),
      ],
    );
  });

  group('PrinterForgotten', () {
    blocTest<PrinterBloc, PrinterState>(
      'removes the saved printer',
      build: build,
      seed: () => const PrinterState(
        savedPrinter: printer,
        status: PrinterStatus.connected,
      ),
      setUp: () {
        when(() => useCase.disconnect()).thenAnswer((_) async {});
        when(() => useCase.removeSavedPrinter()).thenAnswer((_) async {});
      },
      act: (bloc) => bloc.add(const PrinterForgotten()),
      expect: () => const [PrinterState(status: PrinterStatus.notConnected)],
      verify: (_) => verify(() => useCase.removeSavedPrinter()).called(1),
    );
  });

  group('PrinterReceiptPrintRequested', () {
    blocTest<PrinterBloc, PrinterState>(
      'walks printing -> printSuccess -> connected on success',
      build: build,
      seed: () => const PrinterState(
        savedPrinter: printer,
        status: PrinterStatus.connected,
      ),
      setUp: () =>
          when(() => useCase.printReceipt(receipt)).thenAnswer((_) async {}),
      act: (bloc) => bloc.add(const PrinterReceiptPrintRequested(receipt)),
      expect: () => const [
        PrinterState(savedPrinter: printer, status: PrinterStatus.printing),
        PrinterState(savedPrinter: printer, status: PrinterStatus.printSuccess),
        PrinterState(savedPrinter: printer, status: PrinterStatus.connected),
      ],
    );

    blocTest<PrinterBloc, PrinterState>(
      'walks printing -> printFailed -> notConnected when the link died',
      build: build,
      seed: () => const PrinterState(
        savedPrinter: printer,
        status: PrinterStatus.connected,
      ),
      setUp: () {
        when(
          () => useCase.printReceipt(receipt),
        ).thenThrow(const PrinterException(PrinterError.printFailed));
        when(() => useCase.isConnected()).thenAnswer((_) async => false);
      },
      act: (bloc) => bloc.add(const PrinterReceiptPrintRequested(receipt)),
      expect: () => const [
        PrinterState(savedPrinter: printer, status: PrinterStatus.printing),
        PrinterState(
          savedPrinter: printer,
          status: PrinterStatus.printFailed,
          error: PrinterError.printFailed,
        ),
        PrinterState(
          savedPrinter: printer,
          status: PrinterStatus.notConnected,
          error: PrinterError.printFailed,
        ),
      ],
    );
  });

  group('unexpected (non-printer) failures', () {
    blocTest<PrinterBloc, PrinterState>(
      'a scan that throws something else still stops the spinner',
      build: build,
      setUp: () => when(
        () => useCase.scanForDevices(),
      ).thenThrow(StateError('platform exploded')),
      act: (bloc) => bloc.add(const PrinterScanRequested()),
      verify: (bloc) {
        expect(bloc.state.isScanning, isFalse);
        expect(bloc.state.error, PrinterError.scanFailed);
      },
    );

    blocTest<PrinterBloc, PrinterState>(
      'a connect that throws something else ends as connectionFailed',
      build: build,
      seed: () => const PrinterState(savedPrinter: printer),
      setUp: () => when(
        () => useCase.connect(printer),
      ).thenThrow(StateError('platform exploded')),
      act: (bloc) => bloc.add(const PrinterConnectRequested()),
      verify: (bloc) {
        expect(bloc.state.status, PrinterStatus.connectionFailed);
        expect(bloc.state.error, PrinterError.connectionFailed);
      },
    );

    blocTest<PrinterBloc, PrinterState>(
      'a print that throws something else is printFailed, then settles',
      build: build,
      seed: () => const PrinterState(savedPrinter: printer),
      setUp: () {
        when(
          () => useCase.printReceipt(receipt),
        ).thenThrow(StateError('encoder exploded'));
        when(() => useCase.isConnected()).thenAnswer((_) async => true);
      },
      act: (bloc) => bloc.add(const PrinterReceiptPrintRequested(receipt)),
      verify: (bloc) {
        expect(bloc.state.status, PrinterStatus.connected);
        expect(bloc.state.error, PrinterError.printFailed);
      },
    );
  });

  group('auto behaviours', () {
    const pt210 = PrinterDevice(name: 'PT-210', address: 'AA:11');
    const phone = PrinterDevice(name: 'Galaxy Buds', address: 'BB:22');

    blocTest<PrinterBloc, PrinterState>(
      'auto-saves and connects a lone printer-looking device',
      build: build,
      setUp: () {
        when(
          () => useCase.scanForDevices(),
        ).thenAnswer((_) async => [pt210, phone]);
        when(() => useCase.savePrinter(pt210)).thenAnswer((_) async {});
        when(() => useCase.connect(pt210)).thenAnswer((_) async => true);
      },
      act: (bloc) => bloc.add(const PrinterScanRequested()),
      verify: (bloc) {
        verify(() => useCase.savePrinter(pt210)).called(1);
        expect(bloc.state.savedPrinter, pt210);
        expect(bloc.state.status, PrinterStatus.connected);
      },
    );

    blocTest<PrinterBloc, PrinterState>(
      'does not auto-pick when nothing looks like a printer',
      build: build,
      setUp: () =>
          when(() => useCase.scanForDevices()).thenAnswer((_) async => [phone]),
      act: (bloc) => bloc.add(const PrinterScanRequested()),
      verify: (bloc) => expect(bloc.state.savedPrinter, isNull),
    );

    blocTest<PrinterBloc, PrinterState>(
      'link check reconnects a dropped printer',
      build: build,
      seed: () => const PrinterState(savedPrinter: pt210),
      setUp: () {
        when(() => useCase.isConnected()).thenAnswer((_) async => false);
        when(() => useCase.connect(pt210)).thenAnswer((_) async => true);
      },
      act: (bloc) => bloc.add(const PrinterLinkChecked()),
      expect: () => const [
        PrinterState(savedPrinter: pt210, status: PrinterStatus.connected),
      ],
    );

    blocTest<PrinterBloc, PrinterState>(
      'link check stays quiet when the printer is still off',
      build: build,
      seed: () => const PrinterState(savedPrinter: pt210),
      setUp: () {
        when(() => useCase.isConnected()).thenAnswer((_) async => false);
        when(() => useCase.connect(pt210)).thenAnswer((_) async => false);
      },
      act: (bloc) => bloc.add(const PrinterLinkChecked()),
      expect: () => const <PrinterState>[],
    );

    blocTest<PrinterBloc, PrinterState>(
      'link check does nothing after a manual disconnect',
      build: build,
      seed: () => const PrinterState(
        savedPrinter: pt210,
        status: PrinterStatus.connected,
      ),
      setUp: () => when(() => useCase.disconnect()).thenAnswer((_) async {}),
      act: (bloc) async {
        bloc.add(const PrinterDisconnectRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const PrinterLinkChecked());
      },
      verify: (_) => verifyNever(() => useCase.connect(pt210)),
    );

    blocTest<PrinterBloc, PrinterState>(
      'toggling auto-print persists the choice',
      build: build,
      setUp: () =>
          when(() => useCase.setAutoPrint(false)).thenAnswer((_) async {}),
      act: (bloc) => bloc.add(const PrinterAutoPrintToggled(false)),
      expect: () => const [PrinterState(autoPrint: false)],
      verify: (_) => verify(() => useCase.setAutoPrint(false)).called(1),
    );
  });
}
