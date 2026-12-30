import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/services/friend_details_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/a11y_l10n.dart';

/// Square preview of a private contact photo; tapping it opens the original.
///
/// Photos are stored at up to 2048px, so the preview is decoded near its
/// display [size] instead of at full resolution.
class FriendPhoto extends StatefulWidget {
  const FriendPhoto({
    super.key,
    required this.store,
    required this.name,
    required this.size,
  });

  final FriendDetailsStore store;
  final String name;
  final double size;

  @override
  State<FriendPhoto> createState() => _FriendPhotoState();
}

class _FriendPhotoState extends State<FriendPhoto> {
  late Future<File> _file = widget.store.photo(widget.name);

  @override
  void didUpdateWidget(FriendPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name != widget.name ||
        oldWidget.store.key != widget.store.key) {
      _file = widget.store.photo(widget.name);
    }
  }

  static Widget _broken(BuildContext _, Object _, StackTrace? _) =>
      const Center(child: Icon(Icons.broken_image_outlined));

  void _open(File file) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InteractiveViewer(
              child: Image.file(file, errorBuilder: _broken),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Twice the box keeps the short side of a wide photo sharp under cover.
    final pixels = (widget.size * context.devicePixelRatio * 2).round();
    return SizedBox.square(
      dimension: widget.size,
      child: Material(
        color: AppColors.disabledBgOf(context.isDarkMode),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        clipBehavior: Clip.antiAlias,
        child: FutureBuilder<File>(
          future: _file,
          builder: (context, snapshot) {
            final file = snapshot.data;
            if (file == null) return const SizedBox.shrink();
            return InkWell(
              onTap: () => _open(file),
              child: Image(
                image: ResizeImage(
                  FileImage(file),
                  width: pixels,
                  height: pixels,
                  policy: ResizeImagePolicy.fit,
                ),
                fit: BoxFit.cover,
                semanticLabel: A11yL10n.of(context).image,
                errorBuilder: _broken,
              ),
            );
          },
        ),
      ),
    );
  }
}
