import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/config/enum.dart';
import 'package:amana_pos/features/settings/data/language_option.dart';
import 'package:amana_pos/features/settings/data/languages_repository.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/features/settings/presentation/widgets/option_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openLanguageSheet(BuildContext context) {
  final bloc = context.read<LocaleBloc>();
  showDsSheet<void>(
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

    return BlocBuilder<LocaleBloc, LocaleState>(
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
            return OptionSheet<String>(
              title: tr.mrLanguage,
              actionLabel: tr.done,
              onAction: () => Navigator.of(context).pop(),
              selected: code,
              onSelect: pick,
              options: [
                for (final o in options) OptionSheetOption(o.code, o.name),
              ],
            );
          },
        );
      },
    );
  }
}

void openAnimationSheet(BuildContext context) {
  final bloc = context.read<ThemeBloc>();
  showDsSheet<void>(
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

    return BlocSelector<ThemeBloc, ThemeState, AnimationPreference>(
      selector: (s) => s.animationPreference,
      builder: (context, pref) {
        return OptionSheet<AnimationPreference>(
          title: tr.mrAnimations,
          actionLabel: tr.done,
          onAction: () => Navigator.of(context).pop(),
          selected: pref,
          onSelect: (p) {
            if (p == pref) return;
            context.read<ThemeBloc>().add(OnAnimationsPreferenceChanged(p));
          },
          options: [
            OptionSheetOption(
              AnimationPreference.auto,
              tr.mrAnimAuto,
              tr.mrAnimAutoHint,
            ),
            OptionSheetOption(AnimationPreference.alwaysOn, tr.mrAnimOn),
            OptionSheetOption(AnimationPreference.alwaysOff, tr.mrAnimOff),
          ],
        );
      },
    );
  }
}
