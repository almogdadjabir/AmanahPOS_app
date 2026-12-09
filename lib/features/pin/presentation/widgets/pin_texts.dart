import 'package:amana_pos/features/pin/data/biometric_unlock_service.dart';
import 'package:amana_pos/features/pin/presentation/bloc/pin_bloc.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Localized text for the reason the last attempt failed, or null.
String? pinIssueText(AppLocalizations tr, PinState state) {
  final hasError =
      state.phase == PinPhase.mismatch || state.phase == PinPhase.error;
  if (!hasError) return null;
  return switch (state.issue) {
    PinIssue.mismatch => tr.pinMismatch,
    PinIssue.wrong => tr.pinWrong,
    PinIssue.taken => tr.pinTaken,
    _ => tr.pinUnavailable,
  };
}

/// After a wrong PIN has been shown for a moment, return to an empty entry.
void schedulePinReset(BuildContext context) {
  final bloc = context.read<PinBloc>();
  Future.delayed(DsDuration.hold, () {
    if (!bloc.isClosed) bloc.add(const PinCleared());
  });
}

String biometricLabel(AppLocalizations tr, BiometricKind kind) =>
    switch (kind) {
      BiometricKind.face => tr.pinBiometricFace,
      BiometricKind.fingerprint => tr.pinBiometricFingerprint,
      BiometricKind.other => tr.pinBiometricGeneric,
    };

/// Glyph for the biometric key: a Face ID style scan frame, or a fingerprint.
IconData biometricIcon(BiometricKind kind) => switch (kind) {
  BiometricKind.face => PhosphorIconsRegular.scan,
  _ => PhosphorIconsRegular.fingerprintSimple,
};
