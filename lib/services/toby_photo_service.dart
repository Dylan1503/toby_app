import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/database_helper.dart';
import '../utils/uuid.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Photo du Toby en attente d'envoi. N'existe que tant qu'elle n'a pas été
/// envoyée avec succès : voir la remarque sur `toby_photo` dans
/// `DatabaseHelper`.
class TobyPhoto {
  const TobyPhoto({
    required this.id,
    required this.uuid,
    required this.cheminLocal,
  });

  factory TobyPhoto.fromRow(Map<String, Object?> r) => TobyPhoto(
        id: r['id_photo'] as int,
        uuid: r['uuid'] as String,
        cheminLocal: r['chemin_local'] as String,
      );

  final int id;
  final String uuid;
  final String cheminLocal;
}

/// Photos du Toby, prises à l'appareil ou choisies dans la galerie,
/// compressées avant stockage, en attente d'envoi au serveur.
class TobyPhotoService {
  TobyPhotoService(this.db, {ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final DatabaseHelper db;
  final ImagePicker _picker;

  /// Garde-fou d'interface (pas une limite technique : ni SQLite ni le
  /// fichier local n'ont de problème avec plus de photos, voir le journal
  /// du projet) — évite juste une dérive, le serveur reste la galerie
  /// complète du Toby.
  static const maxPending = 5;

  Future<List<TobyPhoto>> list() async {
    final rows = await db.unsynced('toby_photo');
    return rows.map(TobyPhoto.fromRow).toList();
  }

  /// Prend/choisit une photo, la compresse (1280 px de large max, qualité
  /// 80) et l'enregistre localement, en attente du prochain Alefa.
  Future<TobyPhoto?> add(ImageSource source) async {
    if ((await list()).length >= maxPending) {
      throw const ScanException(Mg.tobyPhotoMaxReached);
    }
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (picked == null) return null;

    final dir = Directory(p.join(
      (await getApplicationDocumentsDirectory()).path,
      'toby_photos',
    ));
    await dir.create(recursive: true);
    final dest = p.join(dir.path, '${newUuid()}.jpg');
    await File(picked.path).copy(dest);

    final id = await db.insertLocal('toby_photo', {'chemin_local': dest});
    final rows = await db.unsynced('toby_photo');
    return TobyPhoto.fromRow(rows.firstWhere((r) => r['id_photo'] == id));
  }

  /// Retire une photo pas encore envoyée (fichier local et ligne en base).
  Future<void> delete(TobyPhoto photo) async {
    final file = File(photo.cheminLocal);
    if (await file.exists()) await file.delete();
    final database = await db.database;
    await database.delete(
      'toby_photo',
      where: 'id_photo = ?',
      whereArgs: [photo.id],
    );
  }

  /// Remplace une photo pas encore envoyée par une nouvelle prise/choisie,
  /// sans toucher aux autres ni au total en attente.
  Future<TobyPhoto?> replace(TobyPhoto photo, ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (picked == null) return null;

    final oldFile = File(photo.cheminLocal);
    if (await oldFile.exists()) await oldFile.delete();
    await File(picked.path).copy(photo.cheminLocal);
    return photo;
  }
}
