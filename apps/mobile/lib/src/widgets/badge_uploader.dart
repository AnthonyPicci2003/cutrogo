import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

enum BadgeCategory { activities, discover, services }

class BadgeUploader extends StatefulWidget {
  const BadgeUploader({
    required this.category,
    required this.currentImage,
    required this.onImageChange,
    this.enabled = true,
    super.key,
  });

  final BadgeCategory category;
  final String? currentImage;
  final Future<void> Function(File croppedImage) onImageChange;
  final bool enabled;

  @override
  State<BadgeUploader> createState() => _BadgeUploaderState();
}

class _BadgeUploaderState extends State<BadgeUploader> {
  bool _busy = false;

  Color get _categoryColor => switch (widget.category) {
    BadgeCategory.activities => const Color(0xFF1B4F72),
    BadgeCategory.discover => const Color(0xFF2E7D5A),
    BadgeCategory.services => const Color(0xFFE8A020),
  };

  IconData get _categoryIcon => switch (widget.category) {
    BadgeCategory.activities => Icons.storefront_outlined,
    BadgeCategory.discover => Icons.explore_outlined,
    BadgeCategory.services => Icons.support_agent_outlined,
  };

  Widget _placeholder() => Container(
    width: 50,
    height: 50,
    color: _categoryColor.withValues(alpha: .12),
    alignment: Alignment.center,
    child: Icon(_categoryIcon, color: _categoryColor),
  );

  Future<void> _chooseImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Scatta foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Scegli dalla galleria'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Annulla'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final selected = await ImagePicker().pickImage(source: source);
      if (selected == null || !mounted) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: selected.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85,
        maxWidth: 512,
        maxHeight: 512,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Ritaglia badge',
            toolbarColor: _categoryColor,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: _categoryColor,
            cropStyle: CropStyle.circle,
            lockAspectRatio: true,
            showCropGrid: false,
          ),
          IOSUiSettings(
            title: 'Ritaglia badge',
            cropStyle: CropStyle.circle,
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );
      if (cropped == null || !mounted) return;
      final file = File(cropped.path);
      if (await file.length() > 5 * 1024 * 1024) {
        throw StateError('L’immagine ritagliata supera il limite di 5 MB.');
      }
      await widget.onImageChange(file);
    } catch (error) {
      if (mounted) {
        debugPrint('CutroGo badge image update failed: ${error.runtimeType}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Immagine non aggiornata. Controlla il file e riprova.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.currentImage;
    return Semantics(
      button: widget.enabled,
      label: 'Modifica badge ${widget.category.name}',
      child: InkWell(
        onTap: widget.enabled && !_busy ? _chooseImage : null,
        customBorder: const CircleBorder(),
        child: Stack(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _categoryColor, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: ClipOval(
                  child: _busy
                      ? const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : image == null || image.isEmpty
                      ? _placeholder()
                      : CachedNetworkImage(
                          imageUrl: image,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _placeholder(),
                        ),
                ),
              ),
            ),
            if (widget.enabled && !_busy)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 14,
                    color: _categoryColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
