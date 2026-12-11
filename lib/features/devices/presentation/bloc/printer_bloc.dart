import 'dart:async';

import 'package:amana_pos/features/devices/domain/entities/printer_device.dart';
import 'package:amana_pos/features/devices/domain/entities/receipt_data.dart';
import 'package:amana_pos/features/devices/domain/printer_error.dart';
import 'package:amana_pos/features/devices/domain/usecases/printer_usecase.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'printer_event.dart';
part 'printer_state.dart';

class PrinterBloc extends Bloc<PrinterEvent, PrinterState>
    with WidgetsBindingObserver {
  /// How often the saved printer's link is re-checked while the app is open.
  /// A reconnect attempt only happens when the link is actually down.
  static const Duration linkCheckInterval = Duration(seconds: 30);

  final PrinterUseCase useCase;
  final bool _observeLifecycle;
  Timer? _linkTimer;
  bool _linkBusy = false;

  /// True after the user disconnects on purpose: no silent reconnects then.
  bool _manuallyDisconnected = false;

  PrinterBloc({required this.useCase, bool observeLifecycle = true})
    : _observeLifecycle = observeLifecycle,
      super(const PrinterState()) {
    on<PrinterAutoPrintToggled>(_onAutoPrintToggled);
    on<PrinterLinkChecked>(_onLinkChecked);
    on<PrinterPaperChanged>(_onPaperChanged);
    on<PrinterInitialized>(_onInitialized);
    on<PrinterScanRequested>(_onScanRequested);
    on<PrinterDeviceSelected>(_onDeviceSelected);
    on<PrinterConnectRequested>(_onConnectRequested);
    on<PrinterDisconnectRequested>(_onDisconnectRequested);
    on<PrinterForgotten>(_onForgotten);
    on<PrinterTestPrintRequested>(_onTestPrintRequested);
    on<PrinterReceiptPrintRequested>(_onReceiptPrintRequested);
    on<PrinterRawPrintRequested>(
      (event, emit) => _print(emit, () => useCase.printRaw(event.bytes)),
    );
  }

  Future<void> _onInitialized(
    PrinterInitialized event,
    Emitter<PrinterState> emit,
  ) async {
    final autoPrint = await useCase.getAutoPrint();
    if (autoPrint != state.autoPrint) {
      emit(state.copyWith(autoPrint: autoPrint));
    }

    final saved = await useCase.getSavedPrinter();
    if (saved == null) return;
    _startLinkWatch();

    emit(
      state.copyWith(
        savedPrinter: saved,
        status: PrinterStatus.connecting,
        clearError: true,
      ),
    );

    // Best-effort silent reconnect: a missing/off printer at app start is
    // expected, so failures land on notConnected, not connectionFailed.
    try {
      final connected =
          await useCase.isConnected() || await useCase.connect(saved);
      emit(
        state.copyWith(
          status: connected
              ? PrinterStatus.connected
              : PrinterStatus.notConnected,
        ),
      );
    } on PrinterException {
      emit(state.copyWith(status: PrinterStatus.notConnected));
    } catch (_) {
      emit(state.copyWith(status: PrinterStatus.notConnected));
    }
  }

  Future<void> _onScanRequested(
    PrinterScanRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isScanning: true, clearError: true));

    try {
      final devices = await useCase.scanForDevices();
      emit(state.copyWith(isScanning: false, availableDevices: devices));

      // First-time setup: a single printer-looking device is almost surely
      // the one the user wants, so save and connect it without another tap.
      if (!state.hasSavedPrinter) {
        final likely = devices.where((d) => d.isLikelyPrinter).toList();
        if (likely.length == 1) add(PrinterDeviceSelected(likely.single));
      }
    } on PrinterException catch (e) {
      emit(
        state.copyWith(
          isScanning: false,
          availableDevices: const [],
          error: e.error,
        ),
      );
    } catch (_) {
      // Never leave the scan spinner up on an unexpected failure.
      emit(
        state.copyWith(
          isScanning: false,
          availableDevices: const [],
          error: PrinterError.scanFailed,
        ),
      );
    }
  }

  Future<void> _onDeviceSelected(
    PrinterDeviceSelected event,
    Emitter<PrinterState> emit,
  ) async {
    await useCase.savePrinter(event.device);
    _manuallyDisconnected = false;
    emit(state.copyWith(savedPrinter: event.device, clearError: true));
    _startLinkWatch();
    await _connect(emit);
  }

  Future<void> _onConnectRequested(
    PrinterConnectRequested event,
    Emitter<PrinterState> emit,
  ) async {
    _manuallyDisconnected = false;
    await _connect(emit);
  }

  Future<void> _onDisconnectRequested(
    PrinterDisconnectRequested event,
    Emitter<PrinterState> emit,
  ) async {
    _manuallyDisconnected = true;
    await useCase.disconnect();
    emit(state.copyWith(status: PrinterStatus.notConnected, clearError: true));
  }

  Future<void> _onForgotten(
    PrinterForgotten event,
    Emitter<PrinterState> emit,
  ) async {
    _stopLinkWatch();
    await useCase.disconnect();
    await useCase.removeSavedPrinter();
    emit(
      state.copyWith(
        status: PrinterStatus.notConnected,
        clearSavedPrinter: true,
        clearError: true,
      ),
    );
  }

  Future<void> _onTestPrintRequested(
    PrinterTestPrintRequested event,
    Emitter<PrinterState> emit,
  ) async {
    await _print(
      emit,
      () => useCase.printTestTicket(
        businessName: event.businessName,
        dateLabel: AppFormat.receiptDate(DateTime.now()),
      ),
    );
  }

  Future<void> _onReceiptPrintRequested(
    PrinterReceiptPrintRequested event,
    Emitter<PrinterState> emit,
  ) async {
    await _print(emit, () => useCase.printReceipt(event.receipt));
  }

  Future<void> _connect(Emitter<PrinterState> emit) async {
    final printer = state.savedPrinter;
    if (printer == null) {
      emit(
        state.copyWith(
          status: PrinterStatus.notConnected,
          error: PrinterError.noPrinterSaved,
        ),
      );
      return;
    }

    emit(state.copyWith(status: PrinterStatus.connecting, clearError: true));

    try {
      final connected = await useCase.connect(printer);
      if (connected) {
        emit(state.copyWith(status: PrinterStatus.connected));
      } else {
        emit(
          state.copyWith(
            status: PrinterStatus.connectionFailed,
            error: PrinterError.connectionFailed,
          ),
        );
      }
    } on PrinterException catch (e) {
      emit(
        state.copyWith(status: PrinterStatus.connectionFailed, error: e.error),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: PrinterStatus.connectionFailed,
          error: PrinterError.connectionFailed,
        ),
      );
    }
  }

  Future<void> _print(
    Emitter<PrinterState> emit,
    Future<void> Function() job,
  ) async {
    emit(state.copyWith(status: PrinterStatus.printing, clearError: true));

    try {
      await job();
      emit(state.copyWith(status: PrinterStatus.printSuccess));
      emit(state.copyWith(status: PrinterStatus.connected));
    } on PrinterException catch (e) {
      await _printFailed(emit, e.error);
    } catch (_) {
      await _printFailed(emit, PrinterError.printFailed);
    }
  }

  Future<void> _printFailed(
    Emitter<PrinterState> emit,
    PrinterError error,
  ) async {
    emit(state.copyWith(status: PrinterStatus.printFailed, error: error));
    final stillConnected = await useCase.isConnected();
    emit(
      state.copyWith(
        status: stillConnected
            ? PrinterStatus.connected
            : PrinterStatus.notConnected,
      ),
    );
  }

  Future<void> _onPaperChanged(
    PrinterPaperChanged event,
    Emitter<PrinterState> emit,
  ) async {
    final saved = state.savedPrinter;
    if (saved == null) return;
    final updated = saved.withPaper(event.paperMm);
    await useCase.savePrinter(updated);
    emit(state.copyWith(savedPrinter: updated));
  }

  Future<void> _onAutoPrintToggled(
    PrinterAutoPrintToggled event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(autoPrint: event.enabled));
    await useCase.setAutoPrint(event.enabled);
  }

  /// Keeps the saved printer reachable: notices a dropped link and, when the
  /// printer is back (switched on, in range), reconnects without any tap.
  Future<void> _onLinkChecked(
    PrinterLinkChecked event,
    Emitter<PrinterState> emit,
  ) async {
    final saved = state.savedPrinter;
    if (saved == null || _linkBusy || _manuallyDisconnected) return;
    // Never interrupt a connect or a print in progress; LAN printers have
    // no link to watch (each print opens its own socket).
    if (state.status.isBusy || saved.isNetwork) return;

    _linkBusy = true;
    try {
      final alive = await useCase.isConnected();
      if (alive) {
        if (!state.status.isConnected) {
          emit(
            state.copyWith(status: PrinterStatus.connected, clearError: true),
          );
        }
        return;
      }
      final connected = await useCase.connect(saved).catchError((_) => false);
      if (state.status.isBusy) return; // the user started something meanwhile
      emit(
        state.copyWith(
          status: connected
              ? PrinterStatus.connected
              : PrinterStatus.notConnected,
          clearError: connected,
        ),
      );
    } catch (_) {
      if (!state.status.isBusy && state.status.isConnected) {
        emit(state.copyWith(status: PrinterStatus.notConnected));
      }
    } finally {
      _linkBusy = false;
    }
  }

  void _startLinkWatch() {
    if (_linkTimer != null) return;
    _linkTimer = Timer.periodic(
      linkCheckInterval,
      (_) => add(const PrinterLinkChecked()),
    );
    if (_observeLifecycle) WidgetsBinding.instance.addObserver(this);
  }

  void _stopLinkWatch() {
    _linkTimer?.cancel();
    _linkTimer = null;
    if (_observeLifecycle) WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      add(const PrinterLinkChecked());
    }
  }

  @override
  Future<void> close() {
    _stopLinkWatch();
    return super.close();
  }
}
