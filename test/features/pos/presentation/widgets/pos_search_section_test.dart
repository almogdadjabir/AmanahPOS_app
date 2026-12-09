import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/pos_search_section.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _UseCase extends Mock implements PosUseCase {}

void main() {
  setUpAll(() {
    if (!getIt.isRegistered<AppProgressCubit>()) {
      getIt.registerLazySingleton<AppProgressCubit>(() => AppProgressCubit());
    }
  });

  Future<TextEditingController> pump(WidgetTester t, PosBloc bloc) async {
    // A brand-new controller, like the one a rebuilt PosScreen creates.
    final ctrl = TextEditingController();
    addTearDown(ctrl.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<PosBloc>.value(
          value: bloc,
          child: Scaffold(body: PosSearchSection(searchCtrl: ctrl)),
        ),
      ),
    );
    return ctrl;
  }

  testWidgets('a query kept by the bloc shows in a fresh field, with clear', (
    t,
  ) async {
    final bloc = PosBloc(useCase: _UseCase())
      ..add(const PosSearchChanged('cola'));
    addTearDown(bloc.close);
    await t.pump();

    final ctrl = await pump(t, bloc);
    await t.pump();

    expect(ctrl.text, 'cola');
    expect(find.byIcon(PhosphorIconsFill.xCircle), findsOneWidget);
  });

  testWidgets('clearing the query in the bloc empties the field', (t) async {
    final bloc = PosBloc(useCase: _UseCase());
    addTearDown(bloc.close);
    final ctrl = await pump(t, bloc);

    await t.enterText(find.byType(TextField), 'tea');
    await t.pump();
    expect(bloc.state.searchQuery, 'tea');

    bloc.add(const PosSearchChanged(''));
    await t.pump();
    await t.pump();

    expect(ctrl.text, isEmpty);
  });

  testWidgets('the clear button clears field and bloc together', (t) async {
    final bloc = PosBloc(useCase: _UseCase())
      ..add(const PosSearchChanged('cola'));
    addTearDown(bloc.close);
    await t.pump();
    final ctrl = await pump(t, bloc);
    await t.pump();

    await t.tap(find.byIcon(PhosphorIconsFill.xCircle));
    await t.pump();

    expect(ctrl.text, isEmpty);
    expect(bloc.state.searchQuery, isEmpty);
  });
}
