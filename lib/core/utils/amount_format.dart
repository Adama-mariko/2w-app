/// « 5000 » devient « 5 000 » (espace insécable) : les montants sont des FCFA entiers.
String formatAmount(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u00A0');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}$buffer';
}

/// « 5 000 FCFA ».
String formatFcfa(int amount) => '${formatAmount(amount)}\u00A0FCFA';

/// « 5 000 F » : la forme courte des listes.
String formatFcfaShort(int amount) => '${formatAmount(amount)}\u00A0F';
