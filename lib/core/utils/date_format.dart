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

const List<String> _fullMonths = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// « 21/12/2026 · 10:42 » : date et heure d'un reçu, à l'heure de Lomé (UTC).
String formatReceiptDate(DateTime date) {
  final utc = date.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(utc.day)}/${two(utc.month)}/${utc.year} · '
      '${two(utc.hour)}:${two(utc.minute)}';
}

/// « 1er janvier » : le jour où le plafond mensuel repart à zéro, depuis [now] (heure de Lomé).
String formatNextMonthStart(DateTime now) {
  final utc = now.toUtc();
  final next = DateTime.utc(utc.year, utc.month + 1);
  return '1er ${_fullMonths[next.month - 1]}';
}

/// « 10:42 » : l'heure à Lomé (UTC).
String formatTime(DateTime date) {
  final utc = date.toUtc();
  return '${_two(utc.hour)}:${_two(utc.minute)}';
}

/// Titre d'un groupe de l'historique : « AUJOURD'HUI », « HIER », « 15 DÉC. » (+ année si elle change).
String formatDayHeader(DateTime date, {required DateTime now}) {
  final d = date.toUtc();
  final n = now.toUtc();
  final diff = DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (diff == 0) return "AUJOURD'HUI";
  if (diff == 1) return 'HIER';
  final base = '${d.day} ${_months[d.month - 1].toUpperCase()}';
  return d.year == n.year ? base : '$base ${d.year}';
}

/// Vrai quand [a] et [b] tombent le même jour à Lomé (UTC).
bool isSameDay(DateTime a, DateTime b) {
  final x = a.toUtc();
  final y = b.toUtc();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// « Aujourd'hui », « Hier » ou « 12 déc. » (puis l'année si elle change), sans l'heure.
String formatDayLabel(DateTime date, {required DateTime now}) {
  final d = date.toUtc();
  final n = now.toUtc();
  final diff = DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (diff == 0) return "Aujourd'hui";
  if (diff == 1) return 'Hier';
  final base = '${d.day} ${_months[d.month - 1]}';
  return d.year == n.year ? base : '$base ${d.year}';
}

/// « Décembre 2026 » : depuis quand le compte existe (« Membre depuis »).
String formatMonthYear(DateTime date) {
  final utc = date.toUtc();
  final month = _fullMonths[utc.month - 1];
  return '${month[0].toUpperCase()}${month.substring(1)} ${utc.year}';
}
