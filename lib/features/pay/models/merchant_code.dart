/// Préfixe des ID marchand (le même que côté `2w-api`).
const String merchantCodePrefix = '2W-WW';

/// Accepte « 2W-WW001 », « 2wWW001 » ou « 2W-WW 001 » et renvoie « 2W-WW001 ».
/// `null` si ce n'est pas un identifiant marchand. Même règle que l'API, qui reste seule juge.
String? normalizeMerchantCode(String raw) {
  final compact = raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  final match = RegExp(r'^2WWW(\d{3,})$').firstMatch(compact);
  return match == null ? null : '$merchantCodePrefix${match.group(1)}';
}

/// Retrouve l'ID marchand dans le contenu d'un QR code : l'ID seul, ou noyé dans un texte.
String? merchantCodeFromQr(String content) {
  final direct = normalizeMerchantCode(content.trim());
  if (direct != null) return direct;
  final found = RegExp(
    r'2W-?WW\d{3,}',
    caseSensitive: false,
  ).firstMatch(content);
  return found == null ? null : normalizeMerchantCode(found.group(0)!);
}
