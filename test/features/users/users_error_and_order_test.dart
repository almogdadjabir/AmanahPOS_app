import 'dart:async';

import 'package:amana_pos/features/users/data/local/user_local_store.dart';
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/data/repository_impl/users_repo_impl.dart';
import 'package:amana_pos/features/users/domain/usecases/users_usecase.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/domain/user_conflict_service.dart';
import 'package:amana_pos/features/users/domain/user_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockUseCase extends Mock implements UsersUseCase {}

class _MockStore extends Mock implements UserLocalStore {}

class _MockService extends Mock implements UserService {}

class _MockConflicts extends Mock implements UserConflictService {}

UserResponseDto _list(String id) => UserResponseDto(
  success: true,
  data: [UserData(id: id, fullName: id, role: 'cashier', isActive: true)],
);

void main() {
  test('a failed local read is Left(null), never the exception text', () async {
    final store = _MockStore();
    when(store.readAll).thenThrow(StateError('Bad state: no such table'));
    final repo = UsersRepoImpl(
      store: store,
      service: _MockService.new,
      conflicts: _MockConflicts.new,
    );
    final r = await repo.getUsers();
    expect(r.isLeft(), isTrue);
    expect(r.getLeft().toNullable(), isNull);
  });

  test('a slow older load cannot overwrite a newer one', () async {
    final useCase = _MockUseCase();
    final slow = Completer<Either<String?, UserResponseDto>>();
    var calls = 0;
    when(() => useCase.getUsers()).thenAnswer((_) {
      calls++;
      return calls == 1 ? slow.future : Future.value(Right(_list('fresh')));
    });
    final bloc = UserBloc(useCase: useCase);
    bloc.add(const OnUserInitial());
    await Future<void>.delayed(Duration.zero);
    bloc.add(const OnUserInitial());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.userList.single.id, 'fresh');

    slow.complete(Right(_list('stale')));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.userList.single.id, 'fresh');
    await bloc.close();
  });

  test('a failed first load leaves no raw text for the screen', () async {
    final useCase = _MockUseCase();
    when(() => useCase.getUsers()).thenAnswer((_) async => const Left(null));
    final bloc = UserBloc(useCase: useCase);
    bloc.add(const OnUserInitial());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.userStatus, UserStatus.failure);
    expect(bloc.state.responseError, isNull);
    await bloc.close();
  });
}
