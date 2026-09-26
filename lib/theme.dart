import 'package:flutter/material.dart';

/// Thème pensé pour des gérants âgés : textes grands, contrastes forts,
/// boutons hauts et espacés, champs bien délimités.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF0D47A1),
    contrastLevel: 0.5,
  );
  const radius = BorderRadius.all(Radius.circular(16));
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);

  TextStyle bold(double size, [Color? color]) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
      );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: base.textTheme.copyWith(
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 17),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 19),
      titleSmall: base.textTheme.titleSmall?.copyWith(fontSize: 17),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      toolbarHeight: 72,
      titleTextStyle: bold(22, scheme.onPrimary),
      iconTheme: IconThemeData(size: 32, color: scheme.onPrimary),
      actionsIconTheme: IconThemeData(size: 32, color: scheme.onPrimary),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: bold(18),
      unselectedLabelStyle: const TextStyle(fontSize: 18),
      labelColor: scheme.onPrimary,
      unselectedLabelColor: scheme.onPrimary.withValues(alpha: 0.75),
      indicatorColor: scheme.onPrimary,
      dividerColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(96, 60),
        textStyle: bold(19),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(96, 60),
        textStyle: bold(19),
        side: BorderSide(color: scheme.primary, width: 2),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: bold(18),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      extendedTextStyle: bold(19),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: radius),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      labelStyle: TextStyle(fontSize: 18),
      floatingLabelStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      hintStyle: TextStyle(fontSize: 18),
    ),
    listTileTheme: ListTileThemeData(
      minVerticalPadding: 14,
      titleTextStyle: bold(19, scheme.onSurface),
      subtitleTextStyle: TextStyle(fontSize: 16.5, color: scheme.onSurfaceVariant),
    ),
    // Filtres : choisi = fond plein et texte clair ; non choisi = contour et
    // texte foncé (les couleurs sont fixées car un style de texte sans couleur
    // rendait le libellé invisible).
    chipTheme: ChipThemeData(
      labelStyle: TextStyle(fontSize: 18, color: scheme.onSurface),
      secondaryLabelStyle: bold(18, scheme.onPrimary),
      backgroundColor: scheme.surface,
      selectedColor: scheme.primary,
      checkmarkColor: scheme.onPrimary,
      side: BorderSide(color: scheme.primary, width: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontSize: 18),
      actionTextColor: Color(0xFFFFD54F),
    ),
    dialogTheme: DialogThemeData(
      titleTextStyle: bold(22, scheme.onSurface),
      contentTextStyle: TextStyle(fontSize: 18, color: scheme.onSurface),
    ),
    dividerTheme: const DividerThemeData(thickness: 1.5),
  );
}
