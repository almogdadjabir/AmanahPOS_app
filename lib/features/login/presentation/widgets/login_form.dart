import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/login/domain/login_country.dart';
import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:amana_pos/features/login/presentation/bloc/login_bloc.dart';
import 'package:amana_pos/features/login/presentation/widgets/country_sheet.dart';
import 'package:amana_pos/features/login/presentation/widgets/phone_group_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sign in: large title, one inset row for the number, Continue docked above
/// the keyboard.
class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final TextEditingController _phone = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _phone.addListener(_onChanged);
  }

  void _onChanged() =>
      context.read<LoginBloc>().add(OnMobileChangedEvent(mobile: _phone.text));

  void _submit() {
    final bloc = context.read<LoginBloc>();
    if (bloc.state.isMobileValid && !bloc.state.isLoading) {
      bloc.add(OnLoginSubmitEvent());
    }
  }

  Future<void> _pickCountry(LoginCountry current) async {
    final bloc = context.read<LoginBloc>();
    _focus.unfocus();
    final picked = await showCountrySheet(context, selected: current);
    if (picked != null) bloc.add(OnCountryChangedEvent(country: picked));
    if (mounted) _focus.requestFocus();
  }

  @override
  void dispose() {
    _phone.removeListener(_onChanged);
    _phone.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return BlocListener<LoginBloc, LoginState>(
      listenWhen: (p, c) => p.mobileError == null && c.mobileError != null,
      listener: (_, _) => HapticFeedback.heavyImpact(),
      child: BlocBuilder<LoginBloc, LoginState>(
        buildWhen: (prev, curr) =>
            prev.mobileError != curr.mobileError ||
            prev.isLoading != curr.isLoading ||
            prev.isMobileValid != curr.isMobileValid ||
            prev.country != curr.country,
        builder: (context, state) {
          final hasError = state.mobileError != null;

          return DsDockLayout(
            dock: DsDock(
              child: DsButton.primary(
                label: tr.loginContinue,
                isLoading: state.isLoading,
                onPressed: state.isMobileValid ? _submit : null,
              ),
            ),
            body: Builder(
              builder: (context) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsetsDirectional.fromSTEB(
                  ds.space.xl,
                  MediaQuery.paddingOf(context).top + ds.space.xl3,
                  ds.space.xl,
                  ds.space.md + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Hero(
                      tag: dsAmanaMarkHeroTag,
                      child: DsAmanaMark(size: ds.space(44)),
                    ),
                    DsGap.v(ds.space.md),
                    DsText.largeTitle(tr.signInTitle),
                    DsGap.v(ds.space.xs),
                    DsText.body(
                      tr.signInSubtitle,
                      color: ds.color.globalForegroundSecondary,
                    ),
                    DsGap.v(ds.space.xl),
                    DsPhoneField(
                      controller: _phone,
                      focusNode: _focus,
                      flag: state.country.flag,
                      dialCode: state.country.dialCode,
                      hint: PhoneGroupFormatter.group(state.country.hint),
                      errorText: hasError
                          ? (state.mobileError == LoginErrorKey.wrongCountry
                                ? tr.signInWrongCountry
                                : tr.signInInvalidNumber)
                          : null,
                      inputFormatters: [
                        PhoneGroupFormatter(
                          () => context.read<LoginBloc>().state.country,
                        ),
                      ],
                      onCountryTap: () => _pickCountry(state.country),
                      onSubmitted: _submit,
                    ),
                    if (!hasError) ...[
                      DsGap.v(ds.space.sm),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                        child: DsRichText(
                          role: DsRichTextRole.footnote,
                          color: ds.color.globalForegroundTertiary,
                          spans: [
                            DsTextSpan(tr.loginTermsPrefix),
                            DsTextSpan(tr.loginTermsLink, isAccent: true),
                            DsTextSpan(tr.loginTermsSeparator),
                            DsTextSpan(tr.loginPrivacyLink, isAccent: true),
                            const DsTextSpan('.'),
                          ],
                        ),
                      ),
                    ],
                    DsGap.v(ds.space.xl),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                      child: DsText.callout(
                        tr.signInNeedAccess,
                        color: ds.color.globalForegroundSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
