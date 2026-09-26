import 'package:flutter/material.dart';

import '../l10n/mg.dart';

/// Calendrier en malagasy, vue calendrier seulement (sans saisie au clavier,
/// plus simple pour un gérant peu à l'aise avec le numérique).
Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
  String? help,
}) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    helpText: help ?? Mg.pickDate,
    initialEntryMode: DatePickerEntryMode.calendarOnly,
  );
}
