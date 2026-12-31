import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';

class _MockFunctions extends Mock implements FirebaseFunctions {}

class _MockCallable extends Mock implements HttpsCallable {}

class _MockResult extends Mock implements HttpsCallableResult<Object?> {}

void main() {
  late _MockFunctions functions;
  late _MockCallable callable;

  setUp(() {
    functions = _MockFunctions();
    callable = _MockCallable();
    when(() => functions.httpsCallable('pay')).thenReturn(callable);
  });

  FunctionsClient client({Duration timeout = const Duration(seconds: 1)}) =>
      FunctionsClient(functions, timeout: timeout);

  test('renvoie les données de la fonction', () async {
    final result = _MockResult();
    when(
      () => result.data,
    ).thenReturn({'reference': 'TX-8F3A21', 'newBalance': 15000});
    when(() => callable.call<Object?>(any())).thenAnswer((_) async => result);

    final response = await client().call('pay', {'amount': 5000});

    expect(response.isRight(), isTrue);
    expect(response.getOrElse(() => {}), {
      'reference': 'TX-8F3A21',
      'newBalance': 15000,
    });
    verify(() => callable.call<Object?>({'amount': 5000})).called(1);
  });

  test('renvoie une table vide quand la fonction ne répond rien', () async {
    final result = _MockResult();
    when(() => result.data).thenReturn(null);
    when(() => callable.call<Object?>(any())).thenAnswer((_) async => result);

    final response = await client().call('pay');

    expect(response.getOrElse(() => {'x': 1}), isEmpty);
  });

  test('transforme un refus de l\'API en NetworkError', () async {
    when(() => callable.call<Object?>(any())).thenThrow(
      FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Solde insuffisant',
        details: {
          'id': 'insufficient_funds',
          'message': 'Solde insuffisant',
          'extras': {},
        },
      ),
    );

    final response = await client().call('pay', {'amount': 1});

    expect(response.fold((e) => e.id, (_) => null), 'insufficient_funds');
  });

  test(
    'signale un résultat incertain quand le serveur ne répond pas à temps',
    () async {
      when(
        () => callable.call<Object?>(any()),
      ).thenAnswer((_) => Completer<HttpsCallableResult<Object?>>().future);

      final response = await client(
        timeout: const Duration(milliseconds: 50),
      ).call('pay');

      expect(response.fold((e) => e.id, (_) => null), NetworkError.timeoutId);
    },
  );

  test('ne laisse jamais échapper une exception inattendue', () async {
    when(() => callable.call<Object?>(any())).thenThrow(StateError('boom'));

    final response = await client().call('pay');

    expect(response.fold((e) => e, (_) => null), NetworkError.unknown());
  });
}
