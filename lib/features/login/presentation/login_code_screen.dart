import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/login/domain/phone_normalizer.dart';
import 'package:amana_pos/features/login/presentation/bloc/login_bloc.dart';
import 'package:amana_pos/features/login/presentation/login_error_text.dart';
import 'package:amana_pos/features/login/presentation/widgets/phone_group_formatter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Enter the 6-digit code. Submits itself on the sixth digit (the bloc does
/// the verifying), so there is no Verify button. Pushed as a normal route so
/// iOS gets the native push and edge-swipe back.
class LoginCodeScreen extends StatelessWidget {
  const LoginCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Back (button or swipe) returns the bloc to the number step.
        if (didPop) {
          final bloc = context.read<LoginBloc>();
          if (bloc.state.loginStatus == LoginStatus.otp) {
            bloc.add(const OnResetEvent(isPhoneChange: true));
          }
        }
      },
      child: DsPage.pushed(
        title: '',
        showTitle: false,
        child: BlocBuilder<LoginBloc, LoginState>(
          buildWhen: (p, c) =>
              p.isLoading != c.isLoading ||
              p.otpError != c.otpError ||
              p.isPinMatched != c.isPinMatched ||
              p.otpResendSeconds != c.otpResendSeconds ||
              p.phoneNumber != c.phoneNumber ||
              p.country != c.country ||
              p.otp != c.otp,
          builder: (context, state) {
            final national = parsePhone(
              state.phoneNumber ?? '',
              state.country,
            ).national;
            final phone =
                '${state.country.dialCode} ${PhoneGroupFormatter.group(national)}';
            final hasError = state.otpError != null;
            final errorText = hasError
                ? loginErrorText(tr, state.otpError!)
                : null;
            final bloc = context.read<LoginBloc>();

            final Widget status;
            if (state.isPinMatched) {
              status = Row(
                key: const ValueKey('ok'),
                mainAxisSize: MainAxisSize.min,
                spacing: ds.space.xs,
                children: [
                  DsIcon(
                    PhosphorIconsRegular.check,
                    size: 18,
                    color: ds.color.systemPositiveForegroundPrimary,
                  ),
                  DsText.callout(
                    tr.codeVerified,
                    color: ds.color.systemPositiveForegroundPrimary,
                  ),
                ],
              );
            } else if (state.isLoading) {
              status = Row(
                key: const ValueKey('busy'),
                mainAxisSize: MainAxisSize.min,
                spacing: ds.space.xs,
                children: [
                  // DsSpinner has no intrinsic size by design (it always
                  // fills what it's given), so it needs a fixed box here.
                  SizedBox(
                    width: ds.space(16),
                    height: ds.space(16),
                    child: const DsSpinner(),
                  ),
                  DsText.callout(
                    tr.codeVerifying,
                    color: ds.color.globalForegroundSecondary,
                  ),
                ],
              );
            } else {
              status = const SizedBox.shrink(key: ValueKey('none'));
            }

            return SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(
                ds.space.xl,
                DsPage.contentTop(context) + ds.space.xs,
                ds.space.xl,
                ds.space.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsText.largeTitle(tr.codeTitle),
                  DsGap.v(ds.space.xs),
                  // The number is isolated so it keeps its left-to-right order
                  // inside Arabic text.
                  DsText.body(
                    tr.codeSentTo('\u2066$phone\u2069'),
                    color: ds.color.globalForegroundSecondary,
                  ),
                  // Its own row: inline it wrapped mid-phrase in Arabic.
                  DsGap.v(ds.space.xs),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DsButton.ghost(
                      label: tr.codeWrongNumber,
                      icon: PhosphorIconsRegular.pencilSimple,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  DsGap.v(ds.space.xl),
                  Center(
                    child: DsOtpInput.digits(
                      value: state.otp ?? '',
                      autofocus: true,
                      errorText: errorText,
                      isLoading: state.isLoading,
                      isSuccess: state.isPinMatched,
                      onChanged: (code) =>
                          bloc.add(OnChangeOtpEvent(otpCode: code)),
                      onCompleted: (_) => bloc.add(OnSubmitOtpEvent()),
                    ),
                  ),
                  DsGap.v(ds.space.md),
                  SizedBox(
                    height: ds.space(34),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: DsDuration.quick,
                        child: status,
                      ),
                    ),
                  ),
                  DsGap.v(ds.space.xs),
                  Center(
                    child: state.otpResendSeconds > 0
                        ? DsText.callout(
                            tr.codeResendIn(
                              '0:${state.otpResendSeconds.toString().padLeft(2, '0')}',
                            ),
                            color: ds.color.globalForegroundSecondary,
                          )
                        : DsButton.ghost(
                            label: tr.otpResendButton,
                            onPressed: state.isLoading
                                ? () {}
                                : () => bloc.add(const OnResendOtpEvent()),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
