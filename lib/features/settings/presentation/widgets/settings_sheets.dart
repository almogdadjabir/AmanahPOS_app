import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/features/settings/data/language_option.dart';
import 'package:amana_pos/features/settings/data/languages_repository.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/widgets/app_sheet.dart';
import 'package:amana_pos/widgets/app_sheet_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openLanguageSheet(BuildContext context) {
  final bloc = context.read<LocaleBloc>();
  showAppSheet<void>(
    context,
    builder: (_) =>
        BlocProvider.value(value: bloc, child: const _LanguageSheet()),
  );
}

class _LanguageSheet extends StatefulWidget {
  const _LanguageSheet();

  @override
  State<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<_LanguageSheet> {
  late final Future<List<LanguageOption>> _languages =
      getIt<LanguagesRepository>().load();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return AppSheet(
      title: tr.mrLanguage,
      trailingAction: AppSheetAction(
        label: tr.done,
        emphasized: true,
        onTap: () => Navigator.of(context).pop(),
      ),
      child: BlocBuilder<LocaleBloc, LocaleState>(
        builder: (context, state) {
          final code = state.locale.languageCode;

          void pick(String c) {
            if (c == code) return;
            context.read<LocaleBloc>().add(OnLocaleChanged(languageCode: c));
          }

          return FutureBuilder<List<LanguageOption>>(
            future: _languages,
            initialData: LanguagesRepository.builtIn,
            builder: (context, snap) {
              final options = snap.data ?? LanguagesRepository.builtIn;
              return AppSheetList(
                children: [
                  for (final o in options)
                    AppSheetRow(
                      title: o.name,
                      selected: code == o.code,
                      haptic: true,
                      onTap: () => pick(o.code),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

void openAnimationSheet(BuildContext context) {
  final bloc = context.read<ThemeBloc>();
  showAppSheet<void>(
    context,
    builder: (_) =>
        BlocProvider.value(value: bloc, child: const _AnimationSheet()),
  );
}

String animationLabel(BuildContext context, AnimationPreference p) {
  final tr = context.tr;
  return switch (p) {
    AnimationPreference.auto => tr.mrAnimAuto,
    AnimationPreference.alwaysOn => tr.mrAnimOn,
    AnimationPreference.alwaysOff => tr.mrAnimOff,
  };
}

class _AnimationSheet extends StatelessWidget {
  const _AnimationSheet();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return AppSheet(
      title: tr.mrAnimations,
      trailingAction: AppSheetAction(
        label: tr.done,
        emphasized: true,
        onTap: () => Navigator.of(context).pop(),
      ),
      child: BlocSelector<ThemeBloc, ThemeState, AnimationPreference>(
        selector: (s) => s.animationPreference,
        builder: (context, pref) {
          void pick(AnimationPreference p) {
            if (p == pref) return;
            context.read<ThemeBloc>().add(OnAnimationsPreferenceChanged(p));
          }

          return AppSheetList(
            children: [
              AppSheetRow(
                title: tr.mrAnimAuto,
                subtitle: tr.mrAnimAutoHint,
                selected: pref == AnimationPreference.auto,
                haptic: true,
                onTap: () => pick(AnimationPreference.auto),
              ),
              AppSheetRow(
                title: tr.mrAnimOn,
                selected: pref == AnimationPreference.alwaysOn,
                haptic: true,
                onTap: () => pick(AnimationPreference.alwaysOn),
              ),
              AppSheetRow(
                title: tr.mrAnimOff,
                selected: pref == AnimationPreference.alwaysOff,
                haptic: true,
                onTap: () => pick(AnimationPreference.alwaysOff),
              ),
            ],
          );
        },
      ),
    );
  }
}
