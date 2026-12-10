import 'package:amana_pos/features/devices/domain/entities/printer_device.dart';
import 'package:amana_pos/features/devices/domain/printer_error.dart';
import 'package:amana_pos/features/devices/presentation/bloc/printer_bloc.dart';
import 'package:amana_pos/features/devices/presentation/printer_settings_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

/// Each state of the printer screen shows its one next step.
void main() {
  const saved = PrinterDevice(
    name: 'XP-58',
    address: '00:11:22:33:44:55',
    type: PrinterConnectionType.bluetooth,
  );
  const other = PrinterDevice(
    name: 'POS-80',
    address: '66:77:88:99:AA:BB',
    type: PrinterConnectionType.bluetooth,
  );

  Future<_MockBloc> pump(
    WidgetTester t,
    PrinterState state, {
    Locale locale = const Locale('en'),
  }) async {
    final bloc = _MockBloc();
    whenListen(bloc, const Stream<PrinterState>.empty(), initialState: state);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<PrinterBloc>.value(
          value: bloc,
          child: const PrinterSettingsScreen(),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 50));
    return bloc;
  }

  testWidgets('first time: one button finds the printer', (t) async {
    final bloc = await pump(t, const PrinterState());
    expect(find.text('No printer yet'), findsOneWidget);
    expect(find.text('Cable or Wi-Fi printer'), findsOneWidget);
    clearInteractions(bloc);
    await t.tap(find.text('Find my printer'));
    verify(() => bloc.add(const PrinterScanRequested())).called(1);
  });

  testWidgets('searching: header and a waiting line, no button', (t) async {
    await pump(t, const PrinterState(isScanning: true));
    expect(find.text('Printers nearby'), findsOneWidget);
    expect(find.text('Searching nearby…'), findsOneWidget);
    expect(find.text('Search for printers'), findsNothing);
  });

  testWidgets('found: tapping a printer picks it', (t) async {
    final bloc = await pump(t, const PrinterState(availableDevices: [other]));
    expect(find.text('Tap Connect next to your printer.'), findsOneWidget);
    await t.tap(find.text('POS-80'));
    verify(() => bloc.add(const PrinterDeviceSelected(other))).called(1);
  });

  testWidgets('ready: test receipt, forget, other printers', (t) async {
    await pump(
      t,
      const PrinterState(savedPrinter: saved, status: PrinterStatus.connected),
    );
    expect(find.text('My printer'), findsOneWidget);
    expect(find.text('Ready to print'), findsOneWidget);
    expect(find.text('Print a test receipt'), findsOneWidget);
    expect(find.text('Forget this printer'), findsOneWidget);
    expect(find.text('Other printers'), findsOneWidget);
  });

  testWidgets('not connected: connect, and says what to do', (t) async {
    final bloc = await pump(t, const PrinterState(savedPrinter: saved));
    expect(find.text('Turn the printer on, then tap Connect.'), findsOneWidget);
    await t.tap(find.text('Connect'));
    verify(() => bloc.add(const PrinterConnectRequested())).called(1);
  });

  testWidgets('Bluetooth off: the way out, and cable still offered', (t) async {
    await pump(t, const PrinterState(error: PrinterError.bluetoothOff));
    expect(find.text('Amana cannot use Bluetooth'), findsOneWidget);
    expect(find.text('Open phone settings'), findsOneWidget);
    expect(find.text('Cable or Wi-Fi printer'), findsOneWidget);
    expect(find.text('Find my printer'), findsNothing);
  });

  testWidgets('Arabic first time', (t) async {
    await pump(t, const PrinterState(), locale: const Locale('ar'));
    expect(find.text('ابحث عن طابعتي'), findsOneWidget);
    expect(find.text('طابعة بسلك أو واي فاي'), findsOneWidget);
  });

  testWidgets('every state fits a narrow Arabic screen', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final state in const [
      PrinterState(),
      PrinterState(isScanning: true, availableDevices: [other]),
      PrinterState(savedPrinter: saved, status: PrinterStatus.connected),
      PrinterState(savedPrinter: saved, status: PrinterStatus.connecting),
      PrinterState(savedPrinter: saved, error: PrinterError.connectionFailed),
      PrinterState(error: PrinterError.permissionDenied),
    ]) {
      await pump(t, state, locale: const Locale('ar'));
      expect(t.takeException(), isNull, reason: '$state');
      await t.pumpWidget(const SizedBox());
    }
  });
}
