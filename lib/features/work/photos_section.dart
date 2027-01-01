import 'package:flutter/material.dart';

import '../../data/review_models.dart';
import '../../data/work_service.dart';
import 'common.dart';

/// Foto de perfil y fotos de trabajos del propio profesional.
class PhotosSection extends StatefulWidget {
  const PhotosSection({super.key, required this.work});
  final WorkService work;

  @override
  State<PhotosSection> createState() => _PhotosSectionState();
}

class _PhotosSectionState extends State<PhotosSection> {
  late Future<List<Photo>> _photos = widget.work.photosOf(widget.work.myId);
  late Future<String?> _avatar = widget.work.avatarOf(widget.work.myId);

  Future<void> _do(Future<void> Function() action) async {
    await guarded(context, action);
    if (mounted) {
      setState(() {
        _photos = widget.work.photosOf(widget.work.myId);
        _avatar = widget.work.avatarOf(widget.work.myId);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text('Mis fotos', style: Theme.of(context).textTheme.titleMedium),
          FutureBuilder<String?>(
            future: _avatar,
            builder: (context, s) => s.data == null
                ? const SizedBox.shrink()
                : Center(
                    child: CircleAvatar(radius: 40, backgroundImage: NetworkImage(s.data!)),
                  ),
          ),
          OutlinedButton(
            onPressed: () => _do(widget.work.uploadAvatar),
            child: const Text('Cambiar foto de perfil'),
          ),
          FutureBuilder<List<Photo>>(
            future: _photos,
            builder: (context, s) => PhotoGrid(
              photos: s.data ?? const [],
              onRemove: (p) => _do(() => widget.work.removePhoto(p.id)),
            ),
          ),
          OutlinedButton(
            onPressed: () => _do(widget.work.addPhoto),
            child: const Text('Agregar foto de un trabajo'),
          ),
        ],
      );
}

class PhotoGrid extends StatelessWidget {
  const PhotoGrid({super.key, required this.photos, this.onRemove});
  final List<Photo> photos;
  final void Function(Photo)? onRemove;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in photos)
            Column(children: [
              InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(p.url))),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(p.url, width: 100, height: 100, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
                ),
              ),
              if (onRemove != null)
                TextButton(onPressed: () => onRemove!(p), child: const Text('Quitar')),
            ]),
        ],
      );
}
