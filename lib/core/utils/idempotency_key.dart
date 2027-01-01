import 'dart:math';

const String _alphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

/// Identifiant unique d'une tentative de paiement (32 caractères, format exigé par l'API).
/// Le rejouer ne débite jamais deux fois ; en créer un nouveau, si.
String newIdempotencyKey([Random? random]) {
  final source = random ?? Random.secure();
  return String.fromCharCodes(
    List.generate(
      32,
      (_) => _alphabet.codeUnitAt(source.nextInt(_alphabet.length)),
    ),
  );
}
