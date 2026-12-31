import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/common/view_models/base_view_model.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/models/login_result.dart';
import 'package:two_w/features/auth/view_model/login_view_model.dart';

import '../../support/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late LoginViewModel vm;
  late List<(RessourceViewModelEventType, NetworkError?)> events;

  setUp(() {
    repository = FakeAuthRepository();
    events = [];
    vm = LoginViewModel(repository: repository)
      ..onEvent = (type, error) => events.add((type, error));
  });

  Future<void> enter(String pin) async {
    pin.split('').forEach(vm.addDigit);
    await Future<void>.delayed(Duration.zero);
  }

  test('envoie le numéro au format international puis le PIN', () async {
    vm.setPhone('90 12 34 56');
    await enter('1234');

    expect(repository.loginCalls, [
      {'phone': '+22890123456', 'pin': '1234'},
    ]);
    expect(events.single.$1, RessourceViewModelEventType.success);
    expect(vm.pin, isEmpty);
  });

  test('un numéro incomplet n\'appelle pas le serveur', () async {
    vm.setPhone('90 12');
    await enter('1234');

    expect(repository.loginCalls, isEmpty);
    expect(vm.error?.id, 'invalid_phone');
    expect(vm.pin, isEmpty);
  });

  test('le PIN accepté sert une seule fois (nouveau PIN)', () async {
    repository.loginResponse = const Right(
      LoginResult(profile: testProfile, mustChangePin: true),
    );
    vm.setPhone('90123456');
    await enter('4321');

    expect(vm.result?.mustChangePin, isTrue);
    expect(vm.takeAcceptedPin(), '4321');
    expect(vm.takeAcceptedPin(), isNull);
  });

  test('une erreur du serveur est transmise à la vue', () async {
    repository.loginResponse = const Left(
      NetworkError(
        id: 'pin_incorrect',
        message: 'Faux',
        extras: {'attemptsLeft': 2},
      ),
    );
    vm.setPhone('90123456');
    await enter('0000');

    expect(events.single.$1, RessourceViewModelEventType.error);
    expect(events.single.$2?.extras['attemptsLeft'], 2);
    expect(vm.pin, isEmpty);
  });

  test('saisie ignorée au-delà de 4 chiffres', () async {
    vm.setPhone('90123456');
    await enter('123456');
    expect(repository.loginCalls, hasLength(1));
  });
}
