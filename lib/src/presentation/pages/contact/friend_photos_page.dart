import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/services/friend_details_store.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/utils/a11y_l10n.dart';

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
      appBar: N42AppBar(title: S.of(context)?.contactPhotos ?? 'Photos'),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 160,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: .8,
              ),
              itemCount: _photos.length,
              itemBuilder: (context, index) {
                final name = _photos[index];
                return Column(
                  children: [
                    Expanded(
                      child: FutureBuilder<File>(
                        future: widget.store.photo(name),
                        builder: (context, snapshot) {
                          final file = snapshot.data;
                          if (file == null)
                            return const Icon(Icons.image_outlined);
                          return InkWell(
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (context) => Dialog(
                                backgroundColor: context.surfaceColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppDimensions.dialogRadius,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: InteractiveViewer(
                                        child: Image.file(
                                          file,
                                          errorBuilder: (_, _, _) =>
                                              const Icon(Icons.broken_image),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text(
                                        MaterialLocalizations.of(context)
                                            .closeButtonLabel,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            child: Image.file(
                              file,
                              fit: BoxFit.cover,
                              semanticLabel: A11yL10n.of(context).image,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.broken_image),
                            ),
                          );
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: S.of(context)?.commonDelete ?? 'Delete',
                      onPressed: _busy ? null : () => _delete(name),
                      icon: Icon(
                        Icons.delete_outline,
                        color: AppColors.errorTextOf(context),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: N42Button.primary(
                icon: Icons.add_photo_alternate_outlined,
                text: S.of(context)?.commonAdd ?? 'Add',
                onPressed: _busy ? null : _addPhotos,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
