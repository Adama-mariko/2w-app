import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/utils/amount_format.dart';
import 'package:two_w/core/utils/date_format.dart';
import 'package:two_w/features/home/widgets/home_header.dart';

void main() {
  group('montants', () {
    test('espace entre les milliers', () {
      expect(formatAmount(0), '0');
      expect(formatAmount(999), '999');
      expect(formatAmount(5000), '5\u00A0000');
      expect(formatAmount(100000), '100\u00A0000');
      expect(formatAmount(1234567), '1\u00A0234\u00A0567');
    });

    test('FCFA et forme courte', () {
      expect(formatFcfa(2500), '2\u00A0500\u00A0FCFA');
      expect(formatFcfaShort(5000), '5\u00A0000\u00A0F');
      expect(formatAmount(-1500), '-1\u00A0500');
    });
  });

  group('dates', () {
    final now = DateTime.utc(2026, 12, 31, 14, 5);

    test('aujourd\'hui : l\'heure', () {
      expect(
        formatRelativeDay(DateTime.utc(2026, 12, 31, 10, 42), now: now),
        '10:42',
      );
      expect(
        formatRelativeDay(DateTime.utc(2026, 12, 31, 0, 3), now: now),
        '00:03',
      );
    });

    test('hier', () {
      expect(
        formatRelativeDay(DateTime.utc(2026, 12, 30, 23, 59), now: now),
        'Hier',
      );
    });

    test('plus ancien : jour et mois, avec l\'année si elle change', () {
      expect(
        formatRelativeDay(DateTime.utc(2026, 12, 12, 9), now: now),
        '12 déc.',
      );
      expect(
        formatRelativeDay(DateTime.utc(2026, 2, 3, 9), now: now),
        '3 févr.',
      );
      expect(
        formatRelativeDay(DateTime.utc(2025, 12, 28, 9), now: now),
        '28 déc. 2025',
      );
    });

    test(
      'minuit passé : « hier » suit le jour de Lomé, pas l\'heure locale',
      () {
        final lateNow = DateTime.utc(2027, 1, 1, 0, 10);
        expect(
          formatRelativeDay(DateTime.utc(2026, 12, 31, 23, 50), now: lateNow),
          'Hier',
        );
      },
    );
  });

  test('initiales', () {
    expect(initialsOf('Kofi Mensah'), 'KM');
    expect(initialsOf('  ama  '), 'A');
    expect(initialsOf('Jean Pierre Dupont'), 'JP');
    expect(initialsOf(''), '2W');
  });
}
