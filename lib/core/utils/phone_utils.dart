import '../config/app_config.dart';

/// Ne garde que les chiffres d'un numéro saisi.
String digitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

/// Vrai quand le numéro saisi a exactement les 8 chiffres d'un numéro togolais.
bool isValidLocalPhone(String value) =>
    digitsOnly(value).length == AppConfig.phoneLength;

/// « 90123456 » devient « +22890123456 », le format attendu par l'API.
String toInternationalPhone(String value) =>
    '${AppConfig.countryPrefix}${digitsOnly(value)}';

/// « 90123456 » devient « 90 12 34 56 », pour l'affichage.
String formatLocalPhone(String value) {
  final digits = digitsOnly(value);
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && i.isEven) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// « +22890123456 » devient « +228 90 12 34 56 ».
String formatInternationalPhone(String phone) {
  final digits = digitsOnly(phone);
  const prefix = '228';
  final local = digits.startsWith(prefix)
      ? digits.substring(prefix.length)
      : digits;
  return '${AppConfig.countryPrefix} ${formatLocalPhone(local)}';
}
