import 'package:flutter/material.dart';

import 'app_services.dart';
import 'l10n/mg.dart';
import 'l10n/mg_material_localizations.dart';
import 'screens/config_screen.dart';
import 'screens/download_screen.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.create();
  runApp(MyApp(services: services));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.services});

  final AppServices services;

  /// Prêt → accueil ; Toby choisi mais téléchargement inachevé → reprise ;
  /// sinon première configuration.
  Widget _startScreen() {
    final settings = services.settings;
    if (settings.referenceReady) return HomeScreen(services: services);
    if (settings.idToby != null) return DownloadScreen(services: services);
    return ConfigScreen(services: services);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Mg.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('mg'),
      supportedLocales: const [Locale('mg')],
      localizationsDelegates: const [
        MgMaterialLocalizations.delegate,
        MgCupertinoLocalizationsDelegate(),
        DefaultWidgetsLocalizations.delegate,
      ],
      // Texte agrandi : au moins 15 % de plus que la taille du téléphone, et
      // jamais plus de 60 % pour ne pas casser les écrans.
      builder: (context, child) {
        final system = MediaQuery.textScalerOf(context).scale(1);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(system.clamp(1.15, 1.6)),
          ),
          child: child!,
        );
      },
      home: _startScreen(),
    );
  }
}
