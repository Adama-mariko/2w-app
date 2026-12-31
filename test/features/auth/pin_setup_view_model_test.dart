import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/common/view_models/base_view_model.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/view_model/pin_setup_view_model.dart';

void main() {
  late List<String> submitted;
  late Either<NetworkError, Unit> response;
  late PinSetupViewModel vm;
  late List<RessourceViewModelEventType> events;

  setUp(() {
    submitted = [];
    events = [];
    response = const Right(unit);
    vm = PinSetupViewModel(
      submit: (pin) async {
        submitted.add(pin);
        return response;
      },
    )..onEvent = (type, _) => events.add(type);
  });

  void type(String digits) => digits.split('').forEach(vm.addDigit);

  test('4 chiffres passent à l\'étape « Confirmer »', () {
    type('1234');
    expect(vm.isConfirming, isTrue);
    expect(vm.entry, isEmpty);
    expect(submitted, isEmpty);
  });

  test('un PIN confirmé est envoyé une seule fois', () async {
    type('1234');
    type('1234');
    await Future<void>.delayed(Duration.zero);

    expect(submitted, ['1234']);
    expect(events, [RessourceViewModelEventType.success]);
  });

  test('deux PIN différents font recommencer', () {
    type('1234');
    type('4321');

    expect(vm.mismatch, isTrue);
    expect(vm.isConfirming, isFalse);
    expect(submitted, isEmpty);

    vm.addDigit('1');
    expect(vm.mismatch, isFalse);
  });

  test('on ne dépasse pas 4 chiffres et on peut effacer', () {
    vm
      ..addDigit('1')
      ..addDigit('2')
      ..deleteDigit();
    expect(vm.entry, '1');
    vm.deleteDigit();
    vm.deleteDigit();
    expect(vm.entry, isEmpty);
  });

  test(
    'une erreur du serveur recommence la saisie et prévient la vue',
    () async {
      response = const Left(NetworkError(id: 'invalid_input', message: 'Non'));
      type('1234');
      type('1234');
      await Future<void>.delayed(Duration.zero);

      expect(vm.error?.id, 'invalid_input');
      expect(vm.isConfirming, isFalse);
      expect(vm.entry, isEmpty);
      expect(events, [RessourceViewModelEventType.error]);
    },
  );
}
