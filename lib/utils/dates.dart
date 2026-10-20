/// Jour calendaire local au format `YYYY-MM-DD` (comparable comme chaîne).
String dayString(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// `2026-09-26` → `26/09/2026`.
String displayDay(String day) {
  final p = day.split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : day;
}

/// `2026-09-26` → date locale à minuit (null si le format est invalide).
DateTime? parseDay(String day) {
  final p = day.split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  return (y == null || m == null || d == null) ? null : DateTime(y, m, d);
}

/// `2026-09-26` → `2026-09` (mois calendaire, comparable comme chaîne).
String monthString(String day) => day.substring(0, 7);

/// Les mois (`YYYY-MM`) entre deux jours `YYYY-MM-DD`, inclus, dans l'ordre.
/// Peut traverser une fin d'année (ex. novembre 2026 à février 2027).
List<String> monthsBetween(String fromDay, String toDay) {
  final from = parseDay(fromDay)!;
  final to = parseDay(toDay)!;
  final months = <String>[];
  var y = from.year, m = from.month;
  while (y < to.year || (y == to.year && m <= to.month)) {
    months.add('$y-${m.toString().padLeft(2, '0')}');
    m++;
    if (m > 12) {
      m = 1;
      y++;
    }
  }
  return months;
}
