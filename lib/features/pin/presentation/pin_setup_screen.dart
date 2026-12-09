import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pin/data/biometric_unlock_service.dart';
import 'package:amana_pos/features/pin/presentation/bloc/pin_bloc.dart';
import 'package:amana_pos/features/pin/presentation/widgets/pin_scaffold.dart';
import 'package:amana_pos/features/pin/presentation/widgets/pin_texts.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PinSetupScreen extends StatelessWidget {
  const PinSetupScreen({super.key});

  Future<void> _finish(BuildContext context) async {
    final bloc = context.read<PinBloc>();
    final navigator = Navigator.of(context);
    // Let the dots show their green moment first.
    await Future<void>.delayed(DsDuration.settle);
    if (!context.mounted) return;

    final userId = bloc.enrollUser?.id;
    final service = getIt<BiometricUnlockService>();
    final kind = userId == null ? null : await service.offerFor(userId);
    if (kind != null && context.mounted) {
      final turnOn = await _askBiometric(context, kind);
      if (turnOn == true && userId != null && context.mounted) {
        await service.enable(userId, context.tr.pinBiometricReason);
      }
    }
    navigator.pushNamedAndRemoveUntil(RouteStrings.mainScreen, (_) => false);
  }

  Future<bool?> _askBiometric(BuildContext context, BiometricKind kind) {
    final tr = context.tr;
    final method = biometricLabel(tr, kind);
    return showDsSheet<bool>(
      context,
      builder: (ctx) => DsOverlay(
        title: tr.pinBiometricEnableTitle(method),
        padBottom: ctx.ds.space.xl,
        heading: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ctx.ds.space.xs,
          children: [
            DsText.title3(tr.pinBiometricEnableTitle(method)),
            DsText.subheadline(
              tr.pinBiometricEnableBody,
              color: ctx.ds.color.globalForegroundSecondary,
            ),
          ],
        ),
        actions: [
          DsButton.primary(
            label: tr.pinBiometricEnable(method),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
          DsButton.ghost(
            label: tr.pinBiometricNotNow,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
        ],
        // heightFactor: 1 so this shrinks to the icon's own height instead
        // of greedily filling the sheet's available space (Center's default
        // behaviour when its height isn't unbounded).
        child: Center(
          heightFactor: 1,
          child: DsBeautifulIcon(
            biometricIcon(kind),
            tone: DsBeautifulIconTone.brand,
            size: DsBeautifulIconSize.lg,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocConsumer<PinBloc, PinState>(
      listenWhen: (prev, curr) => prev.phase != curr.phase,
      listener: (context, state) {
        if (state.phase == PinPhase.success) _finish(context);
        if (state.phase == PinPhase.mismatch || state.phase == PinPhase.error) {
          schedulePinReset(context);
        }
      },
      builder: (context, state) {
        final confirming =
            state.phase == PinPhase.confirming ||
            (state.firstEntry.isNotEmpty && state.phase != PinPhase.mismatch);
        final bloc = context.read<PinBloc>();

        return PinScaffold(
          title: confirming ? tr.pinConfirmTitle : tr.pinCreateTitle,
          subtitle: confirming ? tr.pinConfirmSubtitle : tr.pinCreateSubtitle,
          errorText: pinIssueText(tr, state),
          entered: state.entered,
          isSuccess: state.phase == PinPhase.success,
          deleteLabel: tr.delete,
          onDigit: (d) => bloc.add(PinDigitPressed(d)),
          onBackspace: () => bloc.add(const PinBackspace()),
        );
      },
    );
  }
}
