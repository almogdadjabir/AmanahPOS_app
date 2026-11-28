import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/login/domain/usecase/login_usecase.dart';
import 'package:amana_pos/features/settings/data/models/update_profile_request_dto.dart';
import 'package:amana_pos/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockUseCase extends Mock implements LoginUseCase {}

class _MockAuth extends Mock implements AuthBloc {}

void main() {
  late _MockUseCase useCase;
  late SettingsBloc bloc;

  setUpAll(
    () => registerFallbackValue(const UpdateProfileRequestDto(fullName: 'A')),
  );

  setUp(() {
    useCase = _MockUseCase();
    bloc = SettingsBloc(useCase: useCase, authBloc: _MockAuth());
  });
  tearDown(() => bloc.close());

  Future<SettingsState> save() async {
    final done = bloc.stream.firstWhere(
      (s) =>
          s.submitStatus == SettingsSubmitStatus.failure ||
          s.submitStatus == SettingsSubmitStatus.success,
    );
    bloc.add(
      OnUpdateProfile(dto: const UpdateProfileRequestDto(fullName: 'A')),
    );
    return done;
  }

  test('a Left with no message is a failure, not a success', () async {
    when(
      () => useCase.updateProfile(any()),
    ).thenAnswer((_) async => const Left(null));
    final s = await save();
    expect(s.submitStatus, SettingsSubmitStatus.failure);
    expect(s.submitError, isNull);
  });

  test('the server message loses its support line', () async {
    when(() => useCase.updateProfile(any())).thenAnswer(
      (_) async =>
          const Left('Number is already used.\n(CONFLICT_UNIQUE · req_2)'),
    );
    final s = await save();
    expect(s.submitError, 'Number is already used.');
  });

  test('an exception never reaches the user as text', () async {
    when(() => useCase.updateProfile(any())).thenThrow(StateError('boom'));
    final s = await save();
    expect(s.submitStatus, SettingsSubmitStatus.failure);
    expect(s.submitError, isNull);
  });
}
