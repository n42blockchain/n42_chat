import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/friend_details_store.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../data/datasources/local/secure_storage_datasource.dart';
import '../../widgets/common/detail_group.dart';
import 'friend_photo.dart';

/// Read-only preview of this account's private annotations on a friend.
class FriendDetailsSummary extends StatefulWidget {
  final String userId;
  final int revision;
  final VoidCallback onEdit;

  const FriendDetailsSummary({
    super.key,
    required this.userId,
    required this.revision,
    required this.onEdit,
  });

  @override
  State<FriendDetailsSummary> createState() => _FriendDetailsSummaryState();
}

class _FriendDetailsSummaryState extends State<FriendDetailsSummary> {
  Map<String, dynamic> _details = {};
  FriendDetailsStore? _store;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(FriendDetailsSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userId != oldWidget.userId ||
        widget.revision != oldWidget.revision) {
      _details = {};
      _store = null;
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final storage = SecureStorageDataSource();
      final session = await storage.getSession();
      if (session == null) return;
      final store = FriendDetailsStore(
        session['homeserver']!,
        session['userId']!,
        widget.userId,
      );
      final details = await store.load();
      final current = await storage.getSession();
      if (!mounted ||
          generation != _generation ||
          current?['userId'] != session['userId'] ||
          current?['homeserver'] != session['homeserver'])
        return;
      setState(() {
        _store = store;
        _details = details;
      });
    } catch (_) {
      // Keep the existing edit entry available if local data cannot be read.
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = S.of(context);
    final phone = _details['phone'] as String? ?? '';
    final notes = _details['notes'] as String? ?? '';
    final tags = List<String>.from(_details['tags'] as List? ?? const []);
    final photos = List<String>.from(_details['photos'] as List? ?? const []);
    final store = _store;
    return DetailGroup(
      hasIcons: false,
      children: [
        DetailRow(
          title: strings?.contactFriendInfo ?? 'Friend Info',
          subtitle: strings?.contactFriendInfoDesc ?? "Add friend's remark, phone, tags, notes, photos and set permissions.",
          onTap: widget.onEdit,
        ),
        if (phone.isNotEmpty)
          DetailRow(
            title: strings?.contactPhone ?? 'Phone',
            value: phone,
            onTap: widget.onEdit,
          ),
        if (tags.isNotEmpty)
          DetailRow(
            title: strings?.contactTags ?? 'Tags',
            value: tags.join(', '),
            onTap: widget.onEdit,
          ),
        if (notes.isNotEmpty)
          DetailRow(
            title: strings?.contactNotes ?? 'Notes',
            subtitle: notes,
            onTap: widget.onEdit,
          ),
        if (photos.isNotEmpty && store != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DetailRow(
                title: strings?.contactPhotos ?? 'Photos',
                value:
                    strings?.contactPhotoCount(photos.length) ??
                    '${photos.length} photos',
                onTap: widget.onEdit,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spacing,
                  0,
                  AppDimensions.spacing,
                  AppDimensions.spacing,
                ),
                child: Wrap(
                  spacing: AppDimensions.spacingS,
                  runSpacing: AppDimensions.spacingS,
                  children: [
                    for (final name in photos)
                      FriendPhoto(
                        key: ValueKey('${store.key}/$name'),
                        store: store,
                        name: name,
                        size: 64,
                      ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
