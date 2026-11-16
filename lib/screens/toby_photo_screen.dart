import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../services/toby_photo_service.dart';
import '../widgets/app_title.dart';
import '../widgets/big_button.dart';

/// Photos du Toby en attente d'envoi : ajout (caméra ou galerie),
/// suppression, remplacement — tant qu'elles n'ont pas encore été envoyées.
/// Une fois envoyées (Alefa), elles disparaissent d'ici : la galerie
/// complète vit sur le site, pas sur le téléphone (voir `TobyPhotoService`).
class TobyPhotoScreen extends StatefulWidget {
  const TobyPhotoScreen({super.key, required this.service});

  final TobyPhotoService service;

  @override
  State<TobyPhotoScreen> createState() => _TobyPhotoScreenState();
}

class _TobyPhotoScreenState extends State<TobyPhotoScreen> {
  late Future<List<TobyPhoto>> _photos = widget.service.list();
  bool _busy = false;
  String? _error;

  Future<void> _reload() async {
    // Bloc { } plutôt que la flèche => : une flèche renvoie la valeur de
    // l'affectation elle-même (un Future, puisque list() est async), ce que
    // setState refuse explicitement — son callback doit renvoyer void.
    setState(() {
      _photos = widget.service.list();
    });
    await _photos;
  }

  Future<void> _add(ImageSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.add(source);
      await _reload();
    } on ScanException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = Mg.unexpected(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _replace(TobyPhoto photo, ImageSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.replace(photo, source);
      await _reload();
    } catch (e) {
      setState(() => _error = Mg.unexpected(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(TobyPhoto photo) async {
    setState(() => _busy = true);
    try {
      await widget.service.delete(photo);
      await _reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openActions(TobyPhoto photo) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text(Mg.replacePhoto),
              onTap: () => Navigator.of(context).pop('replace'),
            ),
            ListTile(
              title: const Text(
                Mg.deletePhoto,
                style: TextStyle(color: Colors.red),
              ),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      await _delete(photo);
      return;
    }
    final source = await _pickSource();
    if (source != null) await _replace(photo, source);
  }

  Future<ImageSource?> _pickSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text(Mg.takePhoto),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              title: const Text(Mg.pickFromGallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.photosTitle)),
      body: FutureBuilder<List<TobyPhoto>>(
        future: _photos,
        builder: (context, snapshot) {
          final photos = snapshot.data;
          if (photos == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (photos.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    Mg.noPhotosYet,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17),
                  ),
                )
              else
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: [
                    for (final photo in photos)
                      GestureDetector(
                        onTap: _busy ? null : () => _openActions(photo),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(photo.cheminLocal),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              BigButton(
                label: Mg.takePhoto,
                onPressed: _busy ? null : () => _add(ImageSource.camera),
              ),
              const SizedBox(height: 10),
              BigButton(
                label: Mg.pickFromGallery,
                filled: false,
                onPressed: _busy ? null : () => _add(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
