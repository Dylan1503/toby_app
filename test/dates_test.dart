import 'package:flutter_test/flutter_test.dart';
import 'package:toby_app/utils/dates.dart';

void main() {
  test('monthString extrait l\'année-mois', () {
    expect(monthString('2026-09-26'), '2026-09');
  });

  group('monthsBetween', () {
    test('un seul mois quand les deux dates sont dans le même mois', () {
      expect(monthsBetween('2026-09-05', '2026-09-28'), ['2026-09']);
    });

    test('plusieurs mois dans la même année', () {
      expect(
        monthsBetween('2026-06-20', '2026-09-05'),
        ['2026-06', '2026-07', '2026-08', '2026-09'],
      );
    });

    test('traverse une fin d\'année', () {
      expect(
        monthsBetween('2026-11-15', '2027-02-10'),
        ['2026-11', '2026-12', '2027-01', '2027-02'],
      );
    });
  });
}
