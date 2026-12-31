const List<String> _months = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// « 10:42 » pour aujourd'hui, « Hier », sinon « 12 déc. » (puis l'année si elle change).
///
/// Les heures sont celles de Lomé (UTC+0), la même référence que les plafonds mensuels.
String formatRelativeDay(DateTime date, {required DateTime now}) {
  final d = date.toUtc();
  final today = DateTime.utc(
    now.toUtc().year,
    now.toUtc().month,
    now.toUtc().day,
  );
  final day = DateTime.utc(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;

  if (diff == 0) return '${_two(d.hour)}:${_two(d.minute)}';
  if (diff == 1) return 'Hier';
  final base = '${d.day} ${_months[d.month - 1]}';
  return d.year == today.year ? base : '$base ${d.year}';
}
