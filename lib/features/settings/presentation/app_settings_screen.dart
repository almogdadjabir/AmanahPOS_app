import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pin/data/biometric_unlock_service.dart';
import 'package:amana_pos/features/pin/data/pin_vault_service.dart';
import 'package:amana_pos/features/settings/data/language_option.dart';
import 'package:amana_pos/features/settings/data/languages_repository.dart';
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
  late final Future<List<LanguageOption>> _languages =
      getIt<LanguagesRepository>().load();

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
    final confirmed = await showDsActionSheet(
      context,
      message: tr.mrPinOffBody,
      actionLabel: tr.mrPinOffAction,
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

    final biometricLabel = _kind == BiometricKind.face
        ? tr.mrFaceId
        : tr.mrFingerprint;
    final showSecurity = _pinEnrolled || _kind != null;

    return DsPage.pushed(
      title: tr.mrSettings,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          DsPage.contentTop(context) + ds.space.xs,
          ds.space.md,
          ds.space.xl + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space.xl,
            children: [
              if (isOwner)
                SettingsGroup(
                  header: tr.mrBusinessGroup,
                  children: [
                    SettingsRow(
                      tile: DsIconTileTone.brand,
                      icon: PhosphorIconsFill.storefront,
                      title: tr.mrBusinessRow,
                      subtitle: tr.mrShopRowHint,
                      onTap: () =>
                          nav.pushNamed(RouteStrings.businessDetailScreen),
                    ),
                    SettingsRow(
                      tile: DsIconTileTone.red,
                      icon: PhosphorIconsFill.bank,
                      title: tr.mrBankak,
                      subtitle: tr.mrBankakHint,
                      onTap: () => nav.pushNamed(RouteStrings.bankakScreen),
                    ),
                  ],
                ),
              BlocSelector<LocaleBloc, LocaleState, String>(
                selector: (s) => s.locale.languageCode,
                builder: (context, code) => FutureBuilder<List<LanguageOption>>(
                  future: _languages,
                  initialData: LanguagesRepository.builtIn,
                  builder: (context, snap) => SettingsGroup(
                    header: tr.mrLanguage,
                    children: [
                      for (final o in snap.data ?? LanguagesRepository.builtIn)
                        SettingsChoiceRow(
                          title: o.name,
                          subtitle: o.englishName == o.name
                              ? null
                              : o.englishName,
                          selected: o.code == code,
                          onTap: () {
                            if (o.code == code) return;
                            context.read<LocaleBloc>().add(
                              OnLocaleChanged(languageCode: o.code),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
              BlocSelector<ThemeBloc, ThemeState, ScreenMode?>(
                selector: (s) => s.mode,
                builder: (context, mode) => SettingsGroup(
                  header: tr.mrAppearance,
                  children: [
                    for (final (value, label, icon, tile) in [
                      (
                        ScreenMode.device,
                        tr.mrThemeSystem,
                        PhosphorIconsFill.deviceMobile,
                        DsIconTileTone.gray,
                      ),
                      (
                        ScreenMode.light,
                        tr.mrThemeLight,
                        PhosphorIconsFill.sun,
                        DsIconTileTone.orange,
                      ),
                      (
                        ScreenMode.dark,
                        tr.mrThemeDark,
                        PhosphorIconsFill.moon,
                        DsIconTileTone.indigo,
                      ),
                    ])
                      SettingsChoiceRow(
                        title: label,
                        icon: icon,
                        tile: tile,
                        selected: value == (mode ?? ScreenMode.device),
                        onTap: () => context.read<ThemeBloc>().add(
                          OnThemeChangeEvent(mode: value),
                        ),
                      ),
                  ],
                ),
              ),
              if (showSecurity)
                SettingsGroup(
                  header: tr.mrSecurity,
                  children: [
                    if (_kind != null)
                      SettingsRow(
                        tile: DsIconTileTone.green,
                        icon: _kind == BiometricKind.face
                            ? PhosphorIconsFill.scanSmiley
                            : PhosphorIconsFill.fingerprintSimple,
                        title: tr.mrOpenWith(biometricLabel),
                        subtitle: tr.mrOpenWithHint,
                        trailing: SettingsSwitch(
                          value: _bioEnabled,
                          onChanged: _toggleBiometric,
                          semanticLabel: biometricLabel,
                        ),
                      ),
                    if (_pinEnrolled)
                      SettingsRow(
                        tile: DsIconTileTone.gray,
                        icon: PhosphorIconsFill.password,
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
                SettingsDestructiveRow(label: tr.mrPinOff, onTap: _turnOffPin),
            ],
          ),
        ],
      ),
    );
  }
}
