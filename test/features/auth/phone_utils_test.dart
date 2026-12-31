import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/utils/external_links.dart';
import 'package:two_w/core/utils/phone_utils.dart';

void main() {
  test('digitsOnly ne garde que les chiffres', () {
    expect(digitsOnly('90 12-34 56'), '90123456');
  });

  test('un numéro togolais a exactement 8 chiffres', () {
    expect(isValidLocalPhone('90 12 34 56'), isTrue);
    expect(isValidLocalPhone('90 12 34 5'), isFalse);
    expect(isValidLocalPhone('901234567'), isFalse);
  });

  test('le format international attendu par l\'API', () {
    expect(toInternationalPhone('90 12 34 56'), '+22890123456');
  });

  test('l\'affichage groupe les chiffres par deux', () {
    expect(formatLocalPhone('90123456'), '90 12 34 56');
    expect(formatLocalPhone('9012'), '90 12');
    expect(formatInternationalPhone('+22890123456'), '+228 90 12 34 56');
  });

  test('le lien WhatsApp encode le message', () {
    final uri = whatsAppUri('Bonjour & merci', number: '22800000000');
    expect(uri.host, 'wa.me');
    expect(uri.path, '/22800000000');
    expect(uri.queryParameters['text'], 'Bonjour & merci');
  });
}
