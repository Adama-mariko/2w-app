import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/network/network_error.dart';

void main() {
  group('NetworkError.fromFunctionsException', () {
    test('lit {id, message, extras} renvoyé par 2w-api', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(
          code: 'failed-precondition',
          message: 'Votre solde ne suffit pas pour ce paiement.',
          details: {
            'id': 'insufficient_funds',
            'message': 'Votre solde ne suffit pas pour ce paiement.',
            'extras': {'amount': 25000, 'balance': 20000},
          },
        ),
      );

      expect(error.id, 'insufficient_funds');
      expect(error.message, 'Votre solde ne suffit pas pour ce paiement.');
      expect(error.extras, {'amount': 25000, 'balance': 20000});
      expect(error.statusCode, 412);
    });

    test('accepte des extras absents ou nuls', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(
          code: 'permission-denied',
          message: 'Refusé',
          details: {
            'id': 'permission_denied',
            'message': 'Refusé',
            'extras': null,
          },
        ),
      );

      expect(error.id, 'permission_denied');
      expect(error.extras, isEmpty);
      expect(error.statusCode, 403);
    });

    test('retombe sur le code Firebase quand il n\'y a pas de détails', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(code: 'not-found', message: 'Introuvable'),
      );

      expect(error.id, 'not-found');
      expect(error.message, 'Introuvable');
      expect(error.statusCode, 404);
    });

    test('donne un message français quand le serveur n\'en envoie pas', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(code: 'internal', message: ''),
      );

      expect(error.message, NetworkError.unknown().message);
    });

    test('reconnaît l\'absence de réseau', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(code: 'unavailable', message: 'x'),
      );

      expect(error, NetworkError.unavailable());
      expect(error.id, NetworkError.networkUnavailableId);
    });

    test('reconnaît un délai dépassé', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(code: 'deadline-exceeded', message: 'x'),
      );

      expect(error.id, NetworkError.timeoutId);
    });

    test('ignore des détails mal formés', () {
      final error = NetworkError.fromFunctionsException(
        FirebaseFunctionsException(
          code: 'internal',
          message: 'Oups',
          details: {'id': 12, 'message': 5, 'extras': 'texte'},
        ),
      );

      expect(error.id, 'internal');
      expect(error.message, 'Oups');
      expect(error.extras, isEmpty);
    });
  });

  test('deux erreurs identiques sont égales', () {
    expect(
      const NetworkError(id: 'a', message: 'b'),
      const NetworkError(id: 'a', message: 'b'),
    );
  });
}
