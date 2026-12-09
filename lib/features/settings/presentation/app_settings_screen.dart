import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pin/data/biometric_unlock_service.dart';
import 'package:amana_pos/features/pin/data/pin_vault_service.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_sheets.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Settings: the things you set once and forget. Business and Bankak (owner),
/// language, appearance and security. Work shortcuts and device status live
/// on the More screen.
class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  bool _pinEnrolled = false;
  BiometricKind? _kind;
  bool _bioEnabled = false;
  bool _busy = false;

  String? get _userId => context.read<AuthBloc>().state.profile?.id;

  @override
  void initState() {
    super.initState();
    _loadSecurity();
  }

  Future<void> _loadSecurity() async {
    final id = _userId;
    if (id == null || id.isEmpty) return;
    final vault = getIt<PinVaultService>();
    final service = getIt<BiometricUnlockService>();
    final enrolled = await vault.isUserEnrolled(id);
    final offered = enrolled ? await service.offeredUser() : null;
    final kind = offered != null && offered.userId == id
        ? await service.availableKind()
        : null;
    final enabled = kind != null && await service.isEnabledFor(id);
    if (!mounted) return;
    setState(() {
      _pinEnrolled = enrolled;
      _kind = kind;
      _bioEnabled = enabled;
    });
  }

  Future<void> _toggleBiometric(bool on) async {
    final id = _userId;
    if (id == null || _busy) return;
    final service = getIt<BiometricUnlockService>();
    final reason = context.tr.pinBiometricReason;
    _busy = true;
    try {
      if (on) {
        final ok = await service.enable(id, reason);
        if (!mounted) return;
        setState(() => _bioEnabled = ok);
      } else {
        await service.disable();
        if (!mounted) return;
        setState(() => _bioEnabled = false);
      }
    } finally {
      // A failed prompt must not leave the switch dead.
      _busy = false;
    }
  }

  Future<void> _turnOffPin() async {
    final id = _userId;
    if (id == null || id.isEmpty) return;
    final tr = context.tr;
    final confirmed = await showDsConfirmSheet(
      context,
      title: tr.mrPinOffTitle,
      message: tr.mrPinOffBody,
      confirmLabel: tr.mrPinOffAction,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
    if (!confirmed) return;
    await getIt<PinVaultService>().removeUser(id);
    await getIt<BiometricUnlockService>().disable();
    GlobalSnackBar.show(message: tr.mrPinOffDone, isInfo: true);
    if (!mounted) return;
    setState(() {
      _pinEnrolled = false;
      _kind = null;
      _bioEnabled = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final nav = Navigator.of(context);
    final auth = context.watch<AuthBloc>().state;
    final isOwner = auth.permissions.isOwner;
    final businessName = auth.defaultBusiness?.name?.trim() ?? '';
    final hasBankak =
        auth.profile?.bankakAccount?.accountNumber?.trim().isNotEmpty == true;

    final biometricLabel = _kind == BiometricKind.face
        ? tr.mrFaceId
        : tr.mrFingerprint;
    final showSecurity = _pinEnrolled || _kind != null;

    return DsPage.tab(
      title: tr.mrSettings,
      bodyBuilder: (context, controller) => ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top,
          ds.space.md,
          ds.space.xl + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          DsLargeTitle(title: tr.mrSettings),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space.xl,
            children: [
              if (isOwner)
                SettingsGroup(
                  header: tr.mrBusinessGroup,
                  children: [
                    SettingsRow(
                      tile: SettingsTile.teal,
                      icon: PhosphorIconsRegular.storefront,
                      title: tr.mrBusinessRow,
                      value: businessName.isEmpty ? null : businessName,
                      onTap: () =>
                          nav.pushNamed(RouteStrings.businessDetailScreen),
                    ),
                    SettingsRow(
                      tile: SettingsTile.indigo,
                      icon: PhosphorIconsRegular.bank,
                      title: tr.mrBankak,
                      value: hasBankak ? tr.active : tr.mrBankakSetUp,
                      valueTone: hasBankak
                          ? SettingsValueTone.positive
                          : SettingsValueTone.normal,
                      onTap: () => nav.pushNamed(RouteStrings.bankakScreen),
                    ),
                  ],
                ),
              SettingsGroup(
                header: tr.mrPreferences,
                children: [
                  BlocSelector<LocaleBloc, LocaleState, Locale>(
                    selector: (s) => s.locale,
                    builder: (context, locale) => SettingsRow(
                      tile: SettingsTile.blue,
                      icon: PhosphorIconsRegular.translate,
                      title: tr.mrLanguage,
                      value: tr.currentLanguageName,
                      onTap: () => openLanguageSheet(context),
                    ),
                  ),
                ],
              ),
              SettingsGroup(
                header: tr.mrAppearance,
                children: [
                  Padding(
                    padding: EdgeInsets.all(ds.space.sm),
                    child: BlocSelector<ThemeBloc, ThemeState, ScreenMode?>(
                      selector: (s) => s.mode,
                      builder: (context, mode) {
                        const modes = [
                          ScreenMode.device,
                          ScreenMode.light,
                          ScreenMode.dark,
                        ];
                        return DsSegmentedControl(
                          selectedIndex: modes.indexOf(
                            mode ?? ScreenMode.device,
                          ),
                          segments: [
                            DsSegment(tr.mrThemeSystem),
                            DsSegment(tr.mrThemeLight),
                            DsSegment(tr.mrThemeDark),
                          ],
                          onChanged: (i) => context.read<ThemeBloc>().add(
                            OnThemeChangeEvent(mode: modes[i]),
                          ),
                        );
                      },
                    ),
                  ),
                  BlocSelector<ThemeBloc, ThemeState, AnimationPreference>(
                    selector: (s) => s.animationPreference,
                    builder: (context, pref) => SettingsRow(
                      tile: SettingsTile.amber,
                      icon: PhosphorIconsRegular.lightning,
                      title: tr.mrAnimations,
                      value: animationLabel(context, pref),
                      onTap: () => openAnimationSheet(context),
                    ),
                  ),
                ],
              ),
              if (showSecurity)
                SettingsGroup(
                  header: tr.mrSecurity,
                  footer: _kind != null
                      ? tr.mrBiometricFoot(biometricLabel)
                      : null,
                  children: [
                    if (_kind != null)
                      SettingsRow(
                        tile: SettingsTile.green,
                        icon: _kind == BiometricKind.face
                            ? PhosphorIconsRegular.scanSmiley
                            : PhosphorIconsRegular.fingerprintSimple,
                        title: biometricLabel,
                        trailing: SettingsSwitch(
                          value: _bioEnabled,
                          onChanged: _toggleBiometric,
                          semanticLabel: biometricLabel,
                        ),
                      ),
                    if (_pinEnrolled)
                      SettingsRow(
                        tile: SettingsTile.slate,
                        icon: PhosphorIconsRegular.password,
                        title: tr.mrChangePin,
                        onTap: () {
                          final id = _userId;
                          if (id == null || id.isEmpty) return;
                          nav.pushNamed(
                            RouteStrings.pinChangeScreen,
                            arguments: {'userId': id},
                          );
                        },
                      ),
                  ],
                ),
              if (_pinEnrolled)
                DsButton.ghost(
                  label: tr.mrPinOff,
                  isDestructive: true,
                  onPressed: _turnOffPin,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
