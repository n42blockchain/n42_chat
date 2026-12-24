import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/entities/account_action_origin.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../data/services/account_action_capture.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/repositories/message_action_repository.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../widgets/chat/forward_message_sheet.dart';
import '../../blocs/favorite/favorite_bloc.dart';
import '../../blocs/favorite/favorite_event.dart';
import '../../blocs/favorite/favorite_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/profile/card_list_skeleton.dart';

/// 收藏列表页面
class FavoriteListPage extends StatelessWidget {
  const FavoriteListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          FavoriteBloc(repository: GetIt.instance<IMessageActionRepository>())
            ..add(const LoadFavorites()),
      child: const _FavoriteListView(),
    );
  }
}

class _FavoriteListView extends StatelessWidget {
  const _FavoriteListView();

  @override
  Widget build(BuildContext context) {
    // Only deletes fail outside of loading.
    var deleteFailed = false;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.commonFavorites ?? 'Favorites',
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: AppColors.primaryOf(context)),
            tooltip: S.of(context)?.commonSearch ?? 'Search',
            onPressed: () => _showSearch(context),
          ),
          IconButton(
            icon: Icon(Icons.add, color: AppColors.primaryOf(context)),
            tooltip: S.of(context)?.commonAdd ?? 'Add',
            onPressed: () => _showAddOptions(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // 类型筛选
          _buildFilterBar(context),
          _buildSearchBar(context),

          // 收藏列表
          Expanded(
            child: BlocConsumer<FavoriteBloc, FavoriteState>(
              // A failed refresh or delete must not hide the loaded list.
              listenWhen: (prev, curr) {
                deleteFailed = !prev.isLoading;
                return curr.error != null &&
                    prev.error != curr.error &&
                    curr.favorites.isNotEmpty;
              },
              listener: (context, state) {
                final s = S.of(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      deleteFailed
                          ? s?.ui3StickerDeleteFailed ?? 'Failed to delete'
                          : s?.commonLoadFailed ?? 'Failed to load',
                    ),
                  ),
                );
              },
              builder: (context, state) {
                if (state.favorites.isEmpty) {
                  if (state.isLoading) {
                    return Semantics(
                      label: S.of(context)?.commonLoading ?? 'Loading...',
                      child: const CardListSkeleton(itemCount: 5, lines: 2),
                    );
                  }
                  if (state.error != null) {
                    return N42EmptyState.error(
                      title: S.of(context)?.commonLoadFailed ?? 'Load failed',
                      description: state.error,
                      buttonText: S.of(context)?.commonRetry ?? 'Retry',
                      onButtonPressed: () => _reload(context),
                    );
                  }
                }

                final favorites = state.filteredFavorites;
                if (favorites.isEmpty) {
                  final searching = state.searchQuery?.isNotEmpty ?? false;
                  return N42EmptyState(
                    icon: searching ? Icons.search_off : Icons.star_border,
                    iconSize: 64,
                    title:
                        S.of(context)?.favoriteNoFavorites ??
                        'No favorites yet',
                    description: searching
                        ? null
                        : S.of(context)?.favoriteLongPressToFavorite ??
                              'Long press message to favorite',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => _reload(context),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.spacing),
                    itemCount: favorites.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDimensions.spacingS),
                    itemBuilder: (context, index) =>
                        _buildFavoriteItem(context, favorites[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Reloads with the current filter and completes when the data is there.
  Future<void> _reload(BuildContext context) async {
    final bloc = context.read<FavoriteBloc>();
    final done = bloc.stream.firstWhere(
      (state) => !state.isLoading,
      orElse: () => bloc.state,
    );
    bloc.add(LoadFavorites(filterType: bloc.state.filterType));
    await done;
  }

  /// The active search, with a way to leave it.
  Widget _buildSearchBar(BuildContext context) {
    return BlocSelector<FavoriteBloc, FavoriteState, String>(
      selector: (state) => state.searchQuery ?? '',
      builder: (context, query) {
        if (query.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
          ),
          child: Row(
            children: [
              Icon(
                Icons.manage_search,
                size: AppDimensions.iconSizeSmall,
                color: context.textSecondary,
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Text(
                  query,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, color: context.textSecondary),
                tooltip: S.of(context)?.commonClear ?? 'Clear',
                onPressed: () =>
                    context.read<FavoriteBloc>().add(const SearchFavorites('')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    final filters = [
      (null, S.of(context)?.commonAll ?? 'All'),
      ('text', S.of(context)?.favoriteText ?? 'Text'),
      ('image', S.of(context)?.commonImage ?? 'Image'),
      ('link', S.of(context)?.favoriteLinkLabel ?? 'Link'),
      ('file', S.of(context)?.commonFile ?? 'File'),
      ('video', S.of(context)?.video ?? 'Video'),
    ];

    return BlocBuilder<FavoriteBloc, FavoriteState>(
      buildWhen: (prev, curr) => prev.filterType != curr.filterType,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingS,
          ),
          child: SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppDimensions.spacingS),
              itemBuilder: (context, index) {
                final (type, label) = filters[index];
                return ChatFilterChip(
                  label: label,
                  selected: state.filterType == type,
                  onSelected: (_) {
                    context.read<FavoriteBloc>().add(
                      ChangeFavoriteFilter(type),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildFavoriteItem(BuildContext context, MessageEntity favorite) {
    final details = context.read<FavoriteBloc>().state.details[favorite.id];
    final metaStyle = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );

    return Container(
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // Tap mirrors long-press so the options are not gesture-only.
          onTap: () => _showFavoriteOptions(context, favorite),
          onLongPress: () => _showFavoriteOptions(context, favorite),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 内容
                Text(
                  favorite.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                if (details?.remark.isNotEmpty ?? false) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(details!.remark, style: metaStyle),
                ],
                if (details?.tags.isNotEmpty ?? false) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  Wrap(
                    spacing: AppDimensions.spacingS,
                    runSpacing: AppDimensions.spacingXS,
                    children: [
                      for (final tag in details!.tags) _buildTag(context, tag),
                    ],
                  ),
                ],
                const SizedBox(height: AppDimensions.spacingM),

                // 来源和时间
                Row(
                  children: [
                    Icon(
                      _getTypeIcon(favorite.type),
                      size: AppDimensions.spacing,
                      color: context.textSecondary,
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Expanded(
                      child: Text(
                        favorite.senderName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: metaStyle,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                    Text(
                      _formatTime(context, favorite.timestamp),
                      style: metaStyle,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(BuildContext context, String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: AppDimensions.spacingXS,
      ),
      decoration: BoxDecoration(
        color: AppColors.disabledBgOf(context.isDarkMode),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        tag,
        style: AppTextStyles.bodySmall.copyWith(color: context.textPrimary),
      ),
    );
  }

  IconData _getTypeIcon(MessageType type) {
    switch (type) {
      case MessageType.text:
        return Icons.text_fields;
      case MessageType.image:
        return Icons.image;
      case MessageType.video:
        return Icons.videocam;
      case MessageType.file:
        return Icons.insert_drive_file;
      case MessageType.voice:
      case MessageType.audio:
        return Icons.mic;
      default:
        return Icons.star;
    }
  }

  void _showSearch(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _FavoriteSearchDialog(
        l10n: S.of(context),
        initialQuery: context.read<FavoriteBloc>().state.searchQuery ?? '',
        onSearch: (query) =>
            context.read<FavoriteBloc>().add(SearchFavorites(query)),
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    final repository = GetIt.instance<IMessageActionRepository>();
    final isCurrent = _captureAnnotationSession(repository);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.note_add_outlined),
              title: Text(S.of(context)?.favoriteNewNote ?? 'New Note'),
              onTap: () {
                Navigator.pop(sheetContext);
                _createNote(context, repository, isCurrent);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link_outlined),
              title: Text(S.of(context)?.favoriteLink ?? 'Favorite Link'),
              onTap: () {
                Navigator.pop(sheetContext);
                _addLink(context, repository, isCurrent);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createNote(
    BuildContext context,
    IMessageActionRepository repository,
    bool Function() isCurrent,
  ) async {
    final l10n = S.of(context);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FavoriteNoteDialog(
        l10n: l10n,
        onSave: (content) => _saveFavoriteMessage(
          context,
          _buildLocalFavoriteMessage(
            senderName: l10n?.favoriteMyNotes ?? 'My Notes',
            content: content,
          ),
          successMessage: l10n?.favoriteNoteAdded ?? 'Note added',
          repository: repository,
          isCurrent: isCurrent,
        ),
      ),
    );
  }

  Future<void> _addLink(
    BuildContext context,
    IMessageActionRepository repository,
    bool Function() isCurrent,
  ) async {
    final l10n = S.of(context);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FavoriteLinkDialog(
        l10n: l10n,
        onSave: (title, normalizedUrl) {
          final content = title.isEmpty
              ? normalizedUrl
              : '$title\n$normalizedUrl';
          return _saveFavoriteMessage(
            context,
            _buildLocalFavoriteMessage(
              senderName: l10n?.commonMe ?? 'Me',
              content: content,
              metadata: MessageMetadata(httpUrl: normalizedUrl),
            ),
            successMessage: l10n?.favoriteLinkAdded ?? 'Link added',
            repository: repository,
            isCurrent: isCurrent,
          );
        },
      ),
    );
  }

  MessageEntity _buildLocalFavoriteMessage({
    required String senderName,
    required String content,
    MessageMetadata? metadata,
  }) {
    final now = DateTime.now();
    return MessageEntity(
      id: 'favorite_local_${now.microsecondsSinceEpoch}',
      roomId: '__favorite_local__',
      senderId: '@favorite:local',
      senderName: senderName,
      content: content,
      type: MessageType.text,
      timestamp: now,
      isFromMe: true,
      metadata: metadata,
    );
  }

  Future<void> _saveFavoriteMessage(
    BuildContext context,
    MessageEntity message, {
    required String successMessage,
    required IMessageActionRepository repository,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) throw StateError('Favorite account changed');
    final favoriteBloc = context.read<FavoriteBloc>();
    final currentFilter = favoriteBloc.state.filterType;

    await repository.saveMessage(message);
    if (!isCurrent()) throw StateError('Favorite account changed');
    if (!context.mounted) {
      return;
    }

    favoriteBloc.add(LoadFavorites(filterType: currentFilter));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(successMessage)));
  }

  void _showFavoriteOptions(BuildContext context, MessageEntity favorite) {
    final repository = GetIt.instance<IMessageActionRepository>();
    final annotationsAvailable = repository is IFavoriteDetailsRepository;
    final details = context.read<FavoriteBloc>().state.details[favorite.id];
    final isCurrent = _captureAnnotationSession(repository);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share),
              title: Text(S.of(context)?.commonForward ?? 'Forward'),
              onTap: () {
                Navigator.pop(sheetContext);
                if (!isCurrent()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        S.of(context)?.chatForwardFailed('') ??
                            'Forward failed',
                      ),
                    ),
                  );
                  return;
                }
                final messages = GetIt.instance<IMessageRepository>();
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  isDismissible: false,
                  enableDrag: false,
                  builder: (_) => ForwardMessageSheet(
                    message: favorite,
                    isDark: context.isDarkMode,
                    isCurrent: isCurrent,
                    onForwardAsync: (roomId) async {
                      if (!isCurrent() ||
                          !identical(
                            GetIt.instance<IMessageRepository>(),
                            messages,
                          )) {
                        throw StateError('Account changed');
                      }
                      final sent = favorite.roomId == '__favorite_local__'
                          ? await messages.sendTextMessage(
                              roomId,
                              favorite.content,
                            )
                          : await repository.forwardMessage(
                              favorite.roomId,
                              favorite.id,
                              roomId,
                            );
                      if (!isCurrent() || sent == null || sent.id.isEmpty) {
                        throw StateError('Forward not acknowledged');
                      }
                    },
                  ),
                );
              },
            ),
            if (annotationsAvailable) ...[
              ListTile(
                leading: const Icon(Icons.label_outline),
                title: Text(S.of(context)?.favoriteEditTags ?? 'Edit Tags'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _editAnnotation(
                    context,
                    favorite,
                    tags: true,
                    repository: repository,
                    isCurrent: isCurrent,
                    initialValue: details?.tags.join(', ') ?? '',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note),
                title: Text(S.of(context)?.contactEditRemark ?? 'Edit Remark'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _editAnnotation(
                    context,
                    favorite,
                    tags: false,
                    repository: repository,
                    isCurrent: isCurrent,
                    initialValue: details?.remark ?? '',
                  );
                },
              ),
            ],
            ListTile(
              leading: Icon(Icons.delete, color: _dangerColor(sheetContext)),
              title: Text(
                S.of(context)?.commonDelete ?? 'Delete',
                style: TextStyle(color: _dangerColor(sheetContext)),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                final s = S.of(context);
                final confirmed = await context.showConfirmDialog(
                  title: s?.favoriteDeleteFavorite ?? 'Delete Favorite',
                  content:
                      s?.favoriteDeleteFavoriteConfirm ??
                      'Are you sure you want to delete this favorite?',
                  confirmText: s?.commonDelete ?? 'Delete',
                  isDanger: true,
                );
                if (!confirmed || !context.mounted) return;
                context.read<FavoriteBloc>().add(
                  DeleteFavorite(
                    favorite.id,
                    origin: AccountActionOrigin(repository, isCurrent),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  bool Function() _captureAnnotationSession(
    IMessageActionRepository repository,
  ) {
    final getIt = GetIt.instance;
    if (!getIt.isRegistered<MatrixClientManager>() ||
        !getIt.isRegistered<IAuthRepository>()) {
      return () => false;
    }
    final manager = getIt<MatrixClientManager>();
    final auth = getIt<IAuthRepository>();
    final origin = captureAccountAction(manager, auth);
    return () =>
        origin?.isCurrent == true &&
        getIt.isRegistered<IMessageActionRepository>() &&
        getIt.isRegistered<MatrixClientManager>() &&
        getIt.isRegistered<IAuthRepository>() &&
        identical(getIt<IMessageActionRepository>(), repository) &&
        identical(getIt<MatrixClientManager>(), manager) &&
        identical(getIt<IAuthRepository>(), auth);
  }

  Future<void> _editAnnotation(
    BuildContext context,
    MessageEntity favorite, {
    required bool tags,
    required IMessageActionRepository repository,
    required bool Function() isCurrent,
    required String initialValue,
  }) async {
    final bloc = context.read<FavoriteBloc>();
    final l10n = S.of(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FavoriteAnnotationDialog(
        title: tags
            ? (l10n?.favoriteEditTags ?? 'Edit Tags')
            : (l10n?.contactEditRemark ?? 'Edit Remark'),
        hint: tags
            ? (l10n?.favoriteEnterTagsHint ?? 'Enter tags separated by commas')
            : (l10n?.profileEnterRemark ?? 'Enter remark'),
        initialValue: initialValue,
        onSave: (value) async {
          if (!isCurrent()) throw StateError('Account changed');
          if (tags) {
            final parsed = value
                .split(RegExp('[,，]'))
                .map((tag) => tag.trim())
                .where((tag) => tag.isNotEmpty)
                .toSet()
                .toList();
            await repository.editFavoriteTags(favorite.id, parsed);
          } else {
            await repository.editFavoriteRemark(favorite.id, value.trim());
          }
          if (!isCurrent()) throw StateError('Account changed');
          if (!bloc.isClosed) {
            bloc.add(LoadFavorites(filterType: bloc.state.filterType));
          }
        },
      ),
    );
  }

  String _formatTime(BuildContext context, DateTime time) {
    // Calendar days: 23:00 seen at 01:00 is "yesterday", not "today".
    final now = DateTime.now();
    final local = time.toLocal();
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;

    if (days <= 0) {
      return S.of(context)?.favoriteToday ?? 'Today';
    } else if (days == 1) {
      return S.of(context)?.favoriteYesterday ?? 'Yesterday';
    } else if (days < 7) {
      return S.of(context)?.favoriteDaysAgoText(days) ?? '$days days ago';
    } else {
      return S.of(context)?.favoriteDateFormat(local.month, local.day) ??
          '${local.month}/${local.day}';
    }
  }
}

/// Red shade that reaches 4.5:1 on the current surface (AppColors.error is
/// about 3.55:1 on white).
Color _dangerColor(BuildContext context) {
  final theme = Theme.of(context);
  return ChatContrast.onTint(
    AppColors.error,
    [theme.colorScheme.surface],
    dark: theme.brightness == Brightness.dark,
    alpha: 0,
  );
}

class _FavoriteSearchDialog extends StatefulWidget {
  final S? l10n;
  final String initialQuery;
  final ValueChanged<String> onSearch;

  const _FavoriteSearchDialog({
    required this.l10n,
    required this.initialQuery,
    required this.onSearch,
  });

  @override
  State<_FavoriteSearchDialog> createState() => _FavoriteSearchDialogState();
}

class _FavoriteSearchDialogState extends State<_FavoriteSearchDialog> {
  late final _controller = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n?.commonSearch ?? 'Search'),
      content: TextField(
        controller: _controller,
        decoration: InputDecoration(
          hintText: l10n?.commonSearch ?? 'Search',
          border: InputBorder.none,
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n?.commonCancel ?? 'Cancel'),
        ),
        TextButton(
          onPressed: () {
            final query = _controller.text;
            Navigator.pop(context);
            widget.onSearch(query);
          },
          child: Text(l10n?.commonConfirm ?? 'OK'),
        ),
      ],
    );
  }
}

class _FavoriteNoteDialog extends StatefulWidget {
  final S? l10n;
  final Future<void> Function(String content) onSave;

  const _FavoriteNoteDialog({required this.l10n, required this.onSave});

  @override
  State<_FavoriteNoteDialog> createState() => _FavoriteNoteDialogState();
}

class _FavoriteNoteDialogState extends State<_FavoriteNoteDialog> {
  final _controller = TextEditingController();
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    if (_saving) return;
    final content = _controller.text.trim();
    if (content.isEmpty) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(content);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(l10n?.favoriteNewNote ?? 'New Note'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _controller,
                enabled: !_saving,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText:
                      l10n?.favoriteEnterNoteContent ?? 'Enter note content',
                  border: InputBorder.none,
                ),
              ),
              if (_failed)
                Text(
                  l10n?.commonSaveFailed ?? 'Save failed',
                  style: TextStyle(color: _dangerColor(context)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n?.commonConfirm ?? 'OK'),
          ),
        ],
      ),
    );
  }
}

class _FavoriteLinkDialog extends StatefulWidget {
  final S? l10n;
  final Future<void> Function(String title, String normalizedUrl) onSave;

  const _FavoriteLinkDialog({required this.l10n, required this.onSave});

  @override
  State<_FavoriteLinkDialog> createState() => _FavoriteLinkDialogState();
}

class _FavoriteLinkDialogState extends State<_FavoriteLinkDialog> {
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    if (_saving) return;
    final url = _normalizeFavoriteUrl(_urlController.text);
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.l10n?.chatPleaseEnterValidLink ?? 'Please enter a valid URL',
          ),
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(_titleController.text.trim(), url);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(l10n?.favoriteLink ?? 'Favorite Link'),
        // Scrollable so both fields stay reachable above the keyboard.
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                enabled: !_saving,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l10n?.favoriteLinkTitle ?? 'Link title',
                  border: InputBorder.none,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlController,
                enabled: !_saving,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  hintText: l10n?.favoriteLinkUrl ?? 'https://',
                  border: InputBorder.none,
                ),
              ),
              if (_failed)
                Text(
                  l10n?.commonSaveFailed ?? 'Save failed',
                  style: TextStyle(color: _dangerColor(context)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n?.commonConfirm ?? 'OK'),
          ),
        ],
      ),
    );
  }
}

String? _normalizeFavoriteUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;
  final candidate = trimmed.contains('://') ? trimmed : 'https://$trimmed';
  final uri = Uri.tryParse(candidate);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return null;
  }
  return candidate;
}

class _FavoriteAnnotationDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String initialValue;
  final Future<void> Function(String value) onSave;

  const _FavoriteAnnotationDialog({
    required this.title,
    required this.hint,
    required this.initialValue,
    required this.onSave,
  });

  @override
  State<_FavoriteAnnotationDialog> createState() =>
      _FavoriteAnnotationDialogState();
}

class _FavoriteAnnotationDialogState extends State<_FavoriteAnnotationDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave(_controller.text);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _controller,
                enabled: !_saving,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(hintText: widget.hint),
              ),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l10n?.commonSaveFailed ?? 'Save failed',
                    style: TextStyle(color: _dangerColor(context)),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n?.commonSave ?? 'Save'),
          ),
        ],
      ),
    );
  }
}
