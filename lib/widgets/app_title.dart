import 'package:flutter/material.dart';

/// Titre de barre d'application sur deux lignes au maximum : un nom de Toby
/// ou de formation long reste lisible au lieu d'être coupé.
class AppTitle extends StatelessWidget {
  const AppTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 2,
      softWrap: true,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(height: 1.15),
    );
  }
}
