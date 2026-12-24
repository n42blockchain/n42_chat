import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/story_entity.dart';
import '../../../domain/repositories/story_repository.dart';
import '../../widgets/common/common_widgets.dart';
import 'directory_list.dart';

/// WeChat-style social listening feed backed by music attached to Stories.
/// Likes are device-local preferences; the media itself remains sourced from
/// Matrix so another signed-in device can discover and play the same track.
class ListenPage extends StatefulWidget {
  final IStoryRepository? storyRepository;
  final AudioPlayer? audioPlayer;

  const ListenPage({super.key, this.storyRepository, this.audioPlayer});

  @override
  State<ListenPage> createState() => _ListenPageState();
}

class _ListenPageState extends State<ListenPage> {
  static const _favoriteKey = 'n42_listen_favorite_story_ids';

  late final AudioPlayer _player;
  StreamSubscription<List<UserStories>>? _storySubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;
  StreamSubscription<void>? _completionSubscription;
  final TextEditingController _searchController = TextEditingController();
  final List<File> _temporaryFiles = [];

  List<_ListenTrack> _tracks = const [];
  Set<String> _favorites = <String>{};
  _ListenTrack? _current;
  // The player reports its position several times a second; only the slider
  // listens to it.
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _loading = true;
  bool _favoritesOnly = false;
  String _query = '';
  bool _loadFailed = false;
  String? _playError;
  int _playGeneration = 0;

  IStoryRepository get _repository =>
      widget.storyRepository ?? getIt<IStoryRepository>();

  @override
  void initState() {
    super.initState();
    _player = widget.audioPlayer ?? AudioPlayer();
    _positionSubscription = _player.onPositionChanged.listen((value) {
      _position.value = value;
    });
    _durationSubscription = _player.onDurationChanged.listen((value) {
      if (mounted) setState(() => _duration = value);
    });
    _completionSubscription = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _position.value = Duration.zero;
      });
      unawaited(_playNext());
    });
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _playGeneration++;
    _storySubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _completionSubscription?.cancel();
    _searchController.dispose();
    _position.dispose();
    _player.dispose();
    for (final file in _temporaryFiles) {
      file.delete().ignore();
    }
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _favorites = (preferences.getStringList(_favoriteKey) ?? const <String>[])
          .toSet();
      final stories = await _repository.getStories();
      if (!mounted) return;
      _applyStories(stories);
      _storySubscription = _repository.watchStories().listen(
        _applyStories,
        onError: (Object error) {
          if (mounted && _tracks.isEmpty) {
            setState(() => _loadFailed = true);
          }
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  void _applyStories(List<UserStories> groups) {
    final tracks = <_ListenTrack>[];
    for (final group in groups) {
      for (final story in group.stories) {
        if (story.hasMusic && !story.isExpired) {
          tracks.add(_ListenTrack(story));
        }
      }
    }
    tracks.sort((a, b) => b.story.createdAt.compareTo(a.story.createdAt));
    if (!mounted) return;
    setState(() {
      _tracks = tracks;
      _loading = false;
      _loadFailed = false;
    });
  }

  String _titleOf(_ListenTrack track) {
    final title = track.story.musicTitle?.trim() ?? '';
    return title.isNotEmpty
        ? title
        : S.of(context)?.chatUnknownSong ?? 'Unknown Song';
  }

  String _artistOf(_ListenTrack track) {
    final artist = track.story.musicArtist?.trim() ?? '';
    return artist.isNotEmpty
        ? artist
        : S.of(context)?.chatUnknownArtist ?? 'Unknown Artist';
  }

  List<_ListenTrack> get _visibleTracks {
    final query = _query.toLowerCase().trim();
    return _tracks.where((track) {
      if (_favoritesOnly && !_favorites.contains(track.story.id)) return false;
      if (query.isEmpty) return true;
      return _titleOf(track).toLowerCase().contains(query) ||
          _artistOf(track).toLowerCase().contains(query) ||
          track.story.userName.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _refresh() async {
    // The first load failed before the live feed was attached.
    if (_storySubscription == null) return _initialize();
    try {
      final stories = await _repository.getStories();
      _applyStories(stories);
    } catch (error) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _toggleFavorite(_ListenTrack track) async {
    setState(() {
      if (!_favorites.add(track.story.id)) {
        _favorites.remove(track.story.id);
      }
    });
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_favoriteKey, _favorites.toList()..sort());
  }

  Future<void> _play(_ListenTrack track) async {
    if (_current?.story.id == track.story.id) {
      if (_playing) {
        await _player.pause();
      } else {
        await _player.resume();
      }
      if (mounted) setState(() => _playing = !_playing);
      return;
    }

    final generation = ++_playGeneration;
    setState(() {
      _current = track;
      _playing = false;
      _position.value = Duration.zero;
      _duration = Duration.zero;
      _playError = null;
    });

    try {
      final source = await _resolveSource(track.story.musicUrl!);
      if (!mounted || generation != _playGeneration) return;
      if (source == null) throw Exception('Music source is unavailable');
      await _player.stop();
      await _player.play(source);
      final startAt = track.story.musicStartAt;
      if (startAt != null && startAt > 0) {
        await _player.seek(Duration(seconds: startAt));
      }
      unawaited(_repository.recordView(track.story.id));
      if (mounted) setState(() => _playing = true);
    } catch (error) {
      if (mounted && generation == _playGeneration) {
        setState(() {
          // Nothing is loaded, so a second tap has to load it again.
          _current = null;
          _playing = false;
          _playError =
              S.of(context)?.ui3UnableToPlay(_titleOf(track), '$error') ??
              'Unable to play ${_titleOf(track)}: $error';
        });
      }
    }
  }

  Future<Source?> _resolveSource(String value) async {
    if (!value.startsWith('http') && !value.startsWith('mxc://')) {
      return File(value).existsSync() ? DeviceFileSource(value) : null;
    }

    final client = MatrixClientManager.instance.client;
    final resolved = value.startsWith('mxc://')
        ? mx_utils.MatrixUtils.getMediaDownloadUrl(value, client: client)
        : value;
    if (resolved == null || resolved.isEmpty) return null;
    final headers = mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
      resolved,
      client: client,
    );
    if (headers.isEmpty) return UrlSource(resolved);

    final response = await http
        .get(Uri.parse(resolved), headers: headers)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;
    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}/n42_listen_${DateTime.now().microsecondsSinceEpoch}.audio',
    );
    await file.writeAsBytes(response.bodyBytes, flush: true);
    _temporaryFiles.add(file);
    return DeviceFileSource(file.path);
  }

  Future<void> _playNext() async {
    final tracks = _visibleTracks;
    if (tracks.isEmpty) return;
    final index = _current == null
        ? -1
        : tracks.indexWhere((track) => track.story.id == _current!.story.id);
    await _play(tracks[(index + 1) % tracks.length]);
  }

  Future<void> _playPrevious() async {
    final tracks = _visibleTracks;
    if (tracks.isEmpty) return;
    final index = _current == null
        ? 0
        : tracks.indexWhere((track) => track.story.id == _current!.story.id);
    await _play(tracks[(index <= 0 ? tracks.length : index) - 1]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: S.of(context)?.discoverListen ?? 'Listen'),
      body: Column(
        children: [
          _buildControls(context),
          if (_playError != null || (_loadFailed && _tracks.isNotEmpty))
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPaddingH,
                AppDimensions.spacingS,
                AppDimensions.screenPaddingH,
                0,
              ),
              child: DecoratedBox(
                decoration: chatCardDecoration(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingM,
                    vertical: AppDimensions.spacingXS,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: AppColors.errorTextOf(context),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Expanded(
                        child: Text(
                          _playError ??
                              S.of(context)?.commonLoadFailed ??
                              'Failed to load',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.errorTextOf(context),
                          ),
                        ),
                      ),
                      if (_playError == null)
                        N42Button.text(
                          text: S.of(context)?.commonRetry ?? 'Retry',
                          onPressed: _refresh,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(child: _buildFeed(context)),
          if (_current != null) _buildNowPlaying(context),
        ],
      ),
    );
  }

  Widget _buildControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.screenPaddingH,
        AppDimensions.spacingS,
        AppDimensions.screenPaddingH,
        AppDimensions.spacingM,
      ),
      child: Column(
        children: [
          N42SearchBar(
            controller: _searchController,
            hintText:
                S.of(context)?.ui3SearchMusicHint ??
                'Search songs, artists, or friends',
            onChanged: (value) => setState(() => _query = value),
            showCancelButton: false,
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: AppDimensions.spacingS,
              runSpacing: AppDimensions.spacingS,
              children: [
                ChatFilterChip(
                  label: S.of(context)?.ui3ForYou ?? 'For You',
                  selected: !_favoritesOnly,
                  onSelected: (_) => setState(() => _favoritesOnly = false),
                ),
                ChatFilterChip(
                  label: S.of(context)?.ui3Liked ?? 'Liked',
                  selected: _favoritesOnly,
                  onSelected: (_) => setState(() => _favoritesOnly = true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeed(BuildContext context) {
    if (_loading) return const DirectorySkeleton();
    if (_loadFailed && _tracks.isEmpty) {
      return N42EmptyState.error(
        title: S.of(context)?.commonLoadFailed ?? 'Failed to load',
        description:
            S.of(context)?.ui3CheckNetworkRetry ??
            'Check your network and try again',
        buttonText: S.of(context)?.commonRetry ?? 'Retry',
        onButtonPressed: _refresh,
      );
    }
    final tracks = _visibleTracks;
    if (tracks.isEmpty) {
      return N42EmptyState(
        icon: Icons.headphones,
        iconSize: 56,
        title: _favoritesOnly
            ? S.of(context)?.ui3NoLikedMusic ?? 'No liked music yet'
            : S.of(context)?.ui3NoMusicStories ?? 'No music Stories yet',
        description: _favoritesOnly
            ? S.of(context)?.ui3LikedMusicHint ??
                  'Tap the heart beside a song to keep it here.'
            : S.of(context)?.ui3MusicStoriesHint ??
                  'Music shared in Stories will appear here.',
      );
    }

    return RefreshIndicator(
      color: AppColors.primaryOf(context),
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.screenPaddingH,
          vertical: AppDimensions.spacingS,
        ),
        itemCount: tracks.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppDimensions.spacingS),
        itemBuilder: (context, index) =>
            _buildTrackCard(context, tracks[index]),
      ),
    );
  }

  Widget _buildTrackCard(BuildContext context, _ListenTrack track) {
    final selected = _current?.story.id == track.story.id;
    final liked = _favorites.contains(track.story.id);
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    final cardColor = selected
        ? Color.alphaBlend(
            AppColors.primaryOf(context).withValues(alpha: 0.08),
            context.surfaceColor,
          )
        : context.surfaceColor;

    return DecoratedBox(
      decoration: chatCardDecoration(context, color: cardColor),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _play(track),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacingM,
              vertical: AppDimensions.spacingS,
            ),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    N42Avatar(
                      name: track.story.userName,
                      imageUrl: track.story.userAvatarUrl,
                      size: 48,
                    ),
                    if (selected)
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primaryFillOf(context)
                              .withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusM,
                          ),
                        ),
                        child: Icon(
                          _playing ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _titleOf(track),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: selected
                              ? AppColors.primaryOnTintOf(context)
                              : context.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingXS),
                      Text(
                        S
                                .of(context)
                                ?.ui3SharedBy(
                                  _artistOf(track),
                                  track.story.userName,
                                ) ??
                            '${_artistOf(track)} · shared by ${track.story.userName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey('listen-favorite-${track.story.id}'),
                  tooltip: liked
                      ? S.of(context)?.momentUnlike ?? 'Unlike'
                      : S.of(context)?.momentLike ?? 'Like',
                  onPressed: () => _toggleFavorite(track),
                  icon: Icon(
                    liked ? Icons.favorite : Icons.favorite_border,
                    color: liked
                        ? AppColors.primaryFillOf(context)
                        : context.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNowPlaying(BuildContext context) {
    final track = _current!;
    final max = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : 1.0;
    return Material(
      color: context.surfaceColor,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder(
              valueListenable: _position,
              builder: (context, position, _) => Slider(
                value: position.inMilliseconds.clamp(0, max.toInt()).toDouble(),
                max: max,
                activeColor: AppColors.primaryOf(context),
                inactiveColor: context.dividerColor,
                thumbColor: AppColors.primaryFillOf(context),
                onChanged: _duration == Duration.zero
                    ? null
                    : (milliseconds) => _player.seek(
                        Duration(milliseconds: milliseconds.round()),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPaddingH,
                0,
                AppDimensions.spacingS,
                AppDimensions.spacingS,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _titleOf(track),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _artistOf(track),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _playPrevious,
                    color: context.textPrimary,
                    tooltip:
                        S.of(context)?.a11yPreviousTrack ?? 'Previous track',
                    icon: const Icon(Icons.skip_previous),
                  ),
                  IconButton.filled(
                    onPressed: () => _play(track),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primaryFillOf(context),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: _playing
                        ? S.of(context)?.a11yPause ?? 'Pause'
                        : S.of(context)?.a11yPlay ?? 'Play',
                    icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                  ),
                  IconButton(
                    onPressed: _playNext,
                    color: context.textPrimary,
                    tooltip: S.of(context)?.a11yNextTrack ?? 'Next track',
                    icon: const Icon(Icons.skip_next),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListenTrack {
  final StoryEntity story;

  const _ListenTrack(this.story);
}
