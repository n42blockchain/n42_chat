import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/friend_details_store.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';
import 'friend_photo.dart';

class FriendPhotosPage extends StatefulWidget {
  final FriendDetailsStore store;
  final List<String> photos;
  final Future<bool> Function(List<String>) onSave;

  const FriendPhotosPage({
    super.key,
    required this.store,
    required this.photos,
    required this.onSave,
  });

  @override
  State<FriendPhotosPage> createState() => _FriendPhotosPageState();
}

class _FriendPhotosPageState extends State<FriendPhotosPage> {
  late List<String> _photos = List.of(widget.photos);
  bool _busy = false;

  Future<void> _addPhotos() async {
    if (_busy) return;
    setState(() => _busy = true);
    final store = widget.store;
    bool current() => mounted && widget.store.key == store.key;
    final imported = <String>[];
    var saved = false;
    try {
      final images = await ImagePicker().pickMultiImage(
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (!current() || images.isEmpty) return;
      for (final image in images) {
        imported.add(await store.importPhoto(image));
        if (!current()) return;
      }
      final next = [..._photos, ...imported];
      saved = await widget.onSave(next);
      if (saved && current()) setState(() => _photos = next);
    } catch (_) {
      if (mounted) _showError();
    } finally {
      if (!saved) {
        for (final name in imported) {
          try {
            await store.deletePhoto(name);
          } catch (_) {
            /* Best-effort cleanup. */
          }
        }
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(S.of(context)?.commonSaveFailed ?? 'Save failed')),
  );

  Future<void> _delete(String name) async {
    if (_busy) return;
    final store = widget.store;
    final strings = S.of(context);
    final confirmed = await context.showConfirmDialog(
      title: strings?.commonDelete ?? 'Delete',
      content: strings?.ui3DeletePhotoConfirm ?? 'Delete this photo?',
      confirmText: strings?.commonDelete ?? 'Delete',
      isDanger: true,
    );
    if (!confirmed || !mounted || widget.store.key != store.key || _busy)
      return;
    setState(() => _busy = true);
    try {
      final next = _photos.where((photo) => photo != name).toList();
      if (await widget.onSave(next)) {
        if (mounted && widget.store.key == store.key)
          setState(() => _photos = next);
        try {
          await store.deletePhoto(name);
        } catch (_) {
          /* Best-effort cleanup. */
        }
      }
    } catch (_) {
      if (mounted) _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.contactPhotos ?? 'Photos',
        backgroundColor: context.pageBackground,
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: _photos.isEmpty
                ? N42EmptyState(
                    icon: Icons.photo_library_outlined,
                    title: S.of(context)?.contactAddPhoto ?? 'Add photo',
                  )
                : GridView.builder(
                    padding: mePagePadding,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 160,
                          mainAxisSpacing: AppDimensions.spacingM,
                          crossAxisSpacing: AppDimensions.spacingM,
                          mainAxisExtent: 156,
                        ),
                    itemCount: _photos.length,
                    itemBuilder: (context, index) {
                      final name = _photos[index];
                      return Column(
                        key: ValueKey(name),
                        children: [
                          FriendPhoto(
                            store: widget.store,
                            name: name,
                            size: 104,
                          ),
                          IconButton(
                            tooltip: S.of(context)?.commonDelete ?? 'Delete',
                            onPressed: _busy ? null : () => _delete(name),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          DetailActionBar(
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _addPhotos,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(S.of(context)?.commonAdd ?? 'Add'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
