import 'package:flutter/cupertino.dart' show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Textes des composants Material (calendrier, boutons, menu copier/coller…)
/// en malagasy : Flutter ne fournit pas cette langue. On part des textes
/// anglais par défaut et on surcharge ceux que le gérant peut voir.
class MgMaterialLocalizations extends DefaultMaterialLocalizations {
  const MgMaterialLocalizations();

  static const delegate = _MgMaterialLocalizationsDelegate();

  static const _months = [
    'Janoary', 'Febroary', 'Martsa', 'Aprily', 'Mey', 'Jona', //
    'Jolay', 'Aogositra', 'Septambra', 'Oktobra', 'Novambra', 'Desambra',
  ];

  /// Du dimanche au samedi.
  static const _weekdays = [
    'Alahady', 'Alatsinainy', 'Talata', 'Alarobia', //
    'Alakamisy', 'Zoma', 'Asabotsy',
  ];

  // Boutons et bulles d'aide
  @override
  String get okButtonLabel => 'Ekena';
  @override
  String get cancelButtonLabel => 'Aoka ihany';
  @override
  String get closeButtonLabel => 'Akatony';
  @override
  String get closeButtonTooltip => 'Akatony';
  @override
  String get backButtonTooltip => 'Miverina';
  @override
  String get saveButtonLabel => 'Tehirizo';
  @override
  String get deleteButtonTooltip => 'Fafana';
  @override
  String get copyButtonLabel => 'Adikao';
  @override
  String get cutButtonLabel => 'Hanaisotra';
  @override
  String get pasteButtonLabel => 'Apetraho';
  @override
  String get selectAllButtonLabel => 'Fidio daholo';
  @override
  String get showMenuTooltip => 'Asehoy ny lisitra';

  // Calendrier : vue calendrier uniquement (voir showDatePicker)
  @override
  String get datePickerHelpText => 'FIDIO NY DATY';
  @override
  String get dateHelpText => 'jj/vv/tttt';
  @override
  String get dateInputLabel => 'Daty';
  @override
  String get calendarModeButtonLabel => 'Hiala amin\'ny kalandrie';
  @override
  String get inputDateModeButtonLabel => 'Hiala amin\'ny fanoratana';
  @override
  String get nextMonthTooltip => 'Volana manaraka';
  @override
  String get previousMonthTooltip => 'Volana teo aloha';
  @override
  String get nextPageTooltip => 'Pejy manaraka';
  @override
  String get previousPageTooltip => 'Pejy teo aloha';
  @override
  String get selectYearSemanticsLabel => 'Fidio ny taona';
  @override
  String get invalidDateFormatLabel => 'Tsy mety ny daty';
  @override
  String get invalidDateRangeLabel => 'Tsy mety ny daty';
  @override
  String get dateOutOfRangeLabel => 'Ivelan\'ny daty azo fidiana';

  // Semaine : le lundi est le premier jour
  @override
  int get firstDayOfWeekIndex => 1;

  /// Abréviations distinctes, du dimanche au samedi (quatre jours
  /// commencent par « Al » : les initiales seules seraient ambiguës).
  @override
  List<String> get narrowWeekdays =>
      const ['Ah', 'At', 'Ta', 'Ar', 'Ak', 'Zo', 'As'];

  // Dates au format jour/mois/année et noms de mois en malagasy
  @override
  String formatMonthYear(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  /// Titre du calendrier : mois abrégé, sinon « Asabotsy 26 Septambra » est
  /// coupé sur un téléphone.
  @override
  String formatMediumDate(DateTime date) =>
      '${_weekdays[date.weekday % 7]} ${date.day} '
      '${_months[date.month - 1].substring(0, 3)}';

  @override
  String formatFullDate(DateTime date) =>
      '${_weekdays[date.weekday % 7]} ${date.day} '
      '${_months[date.month - 1]} ${date.year}';

  @override
  String formatShortDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1].substring(0, 3)} ${date.year}';

  @override
  String formatShortMonthDay(DateTime date) =>
      '${date.day} ${_months[date.month - 1].substring(0, 3)}';

  @override
  String formatCompactDate(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }
}

/// Flutter signale (sans gravité) l'absence de textes Cupertino pour `mg` ;
/// l'app n'utilise aucun composant Cupertino, les textes par défaut suffisent.
class MgCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const MgCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'mg';

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture<CupertinoLocalizations>(
          const DefaultCupertinoLocalizations());

  @override
  bool shouldReload(MgCupertinoLocalizationsDelegate old) => false;
}

class _MgMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _MgMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'mg';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture<MaterialLocalizations>(const MgMaterialLocalizations());

  @override
  bool shouldReload(_MgMaterialLocalizationsDelegate old) => false;
}
