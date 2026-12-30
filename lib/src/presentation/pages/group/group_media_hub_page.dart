import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/url_preview_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'group_album_page.dart';
import 'group_files_page.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群媒体中心页面
///
/// 统一入口：相册 | 文件 | 链接
class GroupMediaHubPage extends StatefulWidget {
  final String roomId;
  final String groupName;
  final int initialTab;

  const GroupMediaHubPage({
    super.key,
    required this.roomId,
    required this.groupName,
    this.initialTab = 0,
  });

  @override
  State<GroupMediaHubPage> createState() => _GroupMediaHubPageState();
}

class _GroupMediaHubPageState extends State<GroupMediaHubPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: S.of(context)?.groupChatFiles ?? 'Chat Files'),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primaryOf(context),
            unselectedLabelColor: context.textSecondary,
            indicatorColor: AppColors.primaryOf(context),
            tabs: [
              Tab(text: S.of(context)?.groupAlbum ?? 'Album'),
              Tab(text: S.of(context)?.groupFiles ?? 'Files'),
              Tab(text: S.of(context)?.groupLinks ?? 'Links'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 相册 Tab
                _KeepAlive(
                  child: GroupAlbumPage(
                    roomId: widget.roomId,
                    groupName: widget.groupName,
                    embedded: true,
                  ),
                ),
                // 文件 Tab
                _KeepAlive(
                  child: GroupFilesPage(
                    roomId: widget.roomId,
                    groupName: widget.groupName,
                    embedded: true,
                  ),
                ),
                // 链接 Tab
                _KeepAlive(child: _LinksTab(roomId: widget.roomId)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps a visited tab alive so switching back does not reload the room.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// 链接 Tab
class _LinksTab extends StatefulWidget {
  final String roomId;

  const _LinksTab({required this.roomId});

  @override
  State<_LinksTab> createState() => _LinksTabState();
}

class _LinksTabState extends State<_LinksTab> {
  List<_LinkItem> _links = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadLinks();
  }

  Future<void> _loadLinks() async {
    matrix.Timeline? timeline;
    try {
      final clientManager = GetIt.instance<MatrixClientManager>();
      final client = clientManager.client;
      final room = client?.getRoomById(widget.roomId);
      if (room == null) {
        _showFailure();
        return;
      }

      timeline = await room.getTimeline();
      final links = <_LinkItem>[];
      final seenUrls = <String>{};

      for (final event in timeline.events) {
        if (event.type != matrix.EventTypes.Message) continue;
        final msgType = event.messageType;
        if (msgType != matrix.MessageTypes.Text) continue;

        final body = event.body;
        final url = UrlPreviewService.extractFirstUrl(body);
        if (url != null && seenUrls.add(url)) {
          final sender = event.senderFromMemoryOrFallback;
          links.add(
            _LinkItem(
              url: url,
              title: null,
              senderName: sender.calcDisplayname(),
              sentAt: event.originServerTs,
            ),
          );
        }

        if (links.length >= 100) break;
      }

      if (mounted) {
        setState(() {
          _links = links;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugLog('LinksTab: Failed to load links: $e');
      _showFailure();
    } finally {
      timeline?.cancelSubscriptions();
    }
  }

  void _showFailure() {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadFailed = true;
    });
  }

  void _retry() {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    _loadLinks();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const CommunityListSkeleton();
    if (_loadFailed) return CommunityErrorState(onRetry: _retry);
    if (_links.isEmpty) {
      return N42EmptyState(
        icon: Icons.link,
        iconSize: 56,
        title: S.of(context)?.groupNoLinks ?? 'No links',
      );
    }

    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingM),
        ),
        CommunitySliverCard(
          itemCount: _links.length,
          itemBuilder: (context, index) =>
              _buildLinkItem(context, _links[index]),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingXL),
        ),
      ],
    );
  }

  Widget _buildLinkItem(BuildContext context, _LinkItem link) {
    final host = Uri.tryParse(link.url)?.host ?? '';
    return CommunityRow(
      leading: meIconBox(context, Icons.link),
      title: link.title ?? (host.isEmpty ? link.url : host),
      subtitle: [
        link.url,
        [
          if (link.senderName != null) link.senderName!,
          _formatDate(link.sentAt),
        ].join(' · '),
      ].join('\n'),
      subtitleMaxLines: 3,
      onTap: () async {
        final uri = Uri.tryParse(link.url);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      onLongPress: () {
        Clipboard.setData(ClipboardData(text: link.url));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.linksCopied ?? 'Link copied'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.month}/${date.day}';
  }
}

class _LinkItem {
  final String url;
  final String? title;
  final String? senderName;
  final DateTime? sentAt;

  const _LinkItem({
    required this.url,
    this.title,
    this.senderName,
    this.sentAt,
  });
}
