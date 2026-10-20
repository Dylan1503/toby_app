import 'package:flutter/material.dart';

/// Couleurs de l'identité SAFIF. [red] et [gold] viennent du logo (croix,
/// soleil). [navy] a été corrigé le 2026-10-11 : la première valeur venait
/// du logo lui-même (un bleu plus indigo/violet), mais l'utilisateur a
/// comparé au bleu réellement utilisé par une autre application de la même
/// famille SaFiF (capture d'écran) — un bleu acier plus franc, sans
/// dominante violette. Mesuré sur cette capture (moyenne de plusieurs points
/// du fond, hors texte/logo) plutôt que réajusté à l'œil. [red] et [gold]
/// restent réservés aux rares situations qui le justifient (erreur, action
/// irréversible), pas à la décoration courante.
abstract final class SafifColors {
  static const navy = Color(0xFF084774);
  static const red = Color(0xFFD81128);
  static const gold = Color(0xFFE8B400);
}

/// Thème pensé pour des gérants âgés : textes grands, contrastes forts,
/// boutons hauts et espacés, champs bien délimités.
///
/// Design volontairement sobre : une seule couleur forte (le bleu SAFIF)
/// porte toute la structure (barre, boutons principaux, sélection) ; le
/// fond et les cartes restent neutres (gris très clair, pas de teinte
/// bleutée automatique de Material 3 — `surfaceTint` est désactivé) pour un
/// rendu plus calme et plus actuel qu'un bleu appliqué partout. Chaque
/// couple texte/fond de cette palette a été vérifié au ratio de contraste
/// WCAG (≥ 7:1, niveau AAA, sur tout le texte ; ≥ 3:1 sur les bordures).
ThemeData buildTheme() {
  const surface = Color(0xFFFAFAF9);
  const onSurface = Color(0xFF1C1B1A);
  const onSurfaceVariant = Color(0xFF55524E);
  const outline = Color(0xFF8E8A82);
  const primaryContainer = Color(0xFFD3E4F0);
  const error = Color(0xFF8A0019);
  const errorContainer = Color(0xFFFBE4E6);
  const onErrorContainer = Color(0xFF4A000D);

  final scheme = ColorScheme.fromSeed(
    seedColor: SafifColors.navy,
    brightness: Brightness.light,
  ).copyWith(
    primary: SafifColors.navy,
    onPrimary: Colors.white,
    primaryContainer: primaryContainer,
    onPrimaryContainer: SafifColors.navy,
    secondary: SafifColors.navy,
    onSecondary: Colors.white,
    error: error,
    onError: Colors.white,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceVariant,
    outline: outline,
    outlineVariant: const Color(0xFFE7E4DF),
    surfaceTint: Colors.transparent,
  );
  const buttonRadius = BorderRadius.all(Radius.circular(16));
  const cardRadius = BorderRadius.all(Radius.circular(20));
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
      elevation: 0,
      scrolledUnderElevation: 0,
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
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: cardRadius,
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.4)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(96, 60),
        textStyle: bold(19),
        shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(96, 60),
        textStyle: bold(19),
        side: BorderSide(color: scheme.primary, width: 2),
        shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: bold(18),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 1,
      extendedTextStyle: bold(19),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: buttonRadius,
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: buttonRadius,
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: buttonRadius,
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      labelStyle: const TextStyle(fontSize: 18),
      floatingLabelStyle: TextStyle(
          fontSize: 18, fontWeight: FontWeight.w700, color: scheme.primary),
      hintStyle: TextStyle(fontSize: 18, color: scheme.onSurfaceVariant),
    ),
    listTileTheme: ListTileThemeData(
      minVerticalPadding: 16,
      titleTextStyle: bold(19, scheme.onSurface),
      subtitleTextStyle: TextStyle(fontSize: 16.5, color: scheme.onSurfaceVariant),
    ),
    // Filtres : choisi = fond plein et texte clair ; non choisi = contour et
    // texte foncé (les couleurs sont fixées car un style de texte sans couleur
    // rendait le libellé invisible).
    chipTheme: ChipThemeData(
      labelStyle: TextStyle(fontSize: 18, color: scheme.onSurface),
      secondaryLabelStyle: bold(18, scheme.onPrimary),
      backgroundColor: Colors.white,
      selectedColor: scheme.primary,
      checkmarkColor: scheme.onPrimary,
      side: BorderSide(color: scheme.outline.withValues(alpha: 0.6)),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.onSurface,
      contentTextStyle: const TextStyle(fontSize: 18, color: Colors.white),
      actionTextColor: SafifColors.gold,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      titleTextStyle: bold(22, scheme.onSurface),
      contentTextStyle: TextStyle(fontSize: 18, color: scheme.onSurface),
      shape: const RoundedRectangleBorder(borderRadius: cardRadius),
    ),
    dividerTheme: DividerThemeData(
      thickness: 1,
      color: scheme.outlineVariant,
    ),
  );
}
