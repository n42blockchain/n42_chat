import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../integration/bridge/bridge_manager.dart';
import '../../../integration/bridge/bridge_platform.dart';
import '../../../integration/bridge/bridge_state.dart';
import 'bridge_detail_page.dart';
import 'bridge_status_text.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../../l10n/app_localizations.dart';

import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../../widgets/community/community_parts.dart';

/// Page displaying all available bridge platforms and their connection status.
///
/// Shows a list of Mautrix bridge platforms grouped by status:
/// connected bridges first, then available bridges, then unavailable.
class BridgeListPage extends StatefulWidget {
  final BridgeManager bridgeManager;

  const BridgeListPage({super.key, required this.bridgeManager});

  @override
  State<BridgeListPage> createState() => _BridgeListPageState();
}

class _BridgeListPageState extends State<BridgeListPage> {
  StreamSubscription<Map<BridgePlatform, BridgeState>>? _subscription;
  Map<BridgePlatform, BridgeState> _states = {};
  bool _isLoading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _states = widget.bridgeManager.states;
    _subscription = widget.bridgeManager.stateStream.listen((states) {
      if (mounted) {
        setState(() => _states = states);
      }
    });
    _load();
  }

  Future<void> _load({bool rediscover = false}) async {
    var failed = false;
    try {
      final manager = widget.bridgeManager;
      // Rediscovering needs a first successful initialization.
      if (!manager.isInitialized) {
        await manager.initialize();
      } else if (rediscover) {
        await manager.rediscoverBridges();
      }
    } catch (e) {
      failed = true;
      debugPrint('BridgeListPage: load failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _states = widget.bridgeManager.states;
      _isLoading = false;
      _loadFailed = failed;
    });
  }

  Future<void> _refreshBridges() {
    setState(() => _isLoading = true);
    return _load(rediscover: true);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.ui3ConnectedAccounts ?? 'Connected Accounts',
        actions: [
          if (!_isLoading)
            IconButton(
              tooltip: l10n?.a11yRefresh ?? 'Refresh',
              icon: Icon(Icons.refresh, color: AppColors.primaryOf(context)),
              onPressed: _refreshBridges,
            ),
        ],
      ),
      body: _isLoading
          ? const CommunityListSkeleton()
          : _loadFailed
          ? CommunityErrorState(onRetry: _refreshBridges)
          : _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = S.of(context);
    final connected = <BridgeState>[];
    final available = <BridgeState>[];
    final unavailable = <BridgeState>[];

    for (final state in _states.values) {
      if (state.isConnected) {
        connected.add(state);
      } else if (state.isAvailable) {
        available.add(state);
      } else {
        unavailable.add(state);
      }
    }

    return CustomScrollView(
      slivers: [
        for (final (title, states) in [
          ('Connected', connected),
          (l10n?.aiAssistantAvailable ?? 'Available', available),
          (l10n?.aiAssistantUnavailable ?? 'Not Available', unavailable),
        ])
          if (states.isNotEmpty) ...[
            SliverToBoxAdapter(child: CommunitySectionTitle(title)),
            CommunitySliverCard(
              itemCount: states.length,
              itemBuilder: (context, index) =>
                  _buildRow(context, states[index]),
            ),
          ],
        SliverToBoxAdapter(child: _buildFooterNote()),
      ],
    );
  }

  Widget _buildRow(BuildContext context, BridgeState state) {
    final info = BridgePlatformRegistry.getInfo(state.platform);
    final enabled = state.isAvailable;
    return CommunityRow(
      leading: meIconBox(
        context,
        info.icon,
        color: enabled ? null : context.textSecondary,
      ),
      title: info.displayName,
      titleColor: enabled ? null : context.textSecondary,
      subtitle: _getStatusText(state),
      subtitleMaxLines: 2,
      trailing: state.isConnected || state.isLoading || state.hasError
          ? Icon(
              bridgeStatusIcon(state.status),
              color: bridgeStatusColor(context, state.status),
              size: AppDimensions.iconSizeSmall,
            )
          : null,
      showChevron: enabled,
      onTap: enabled ? () => _openDetail(context, state.platform) : null,
    );
  }

  String _getStatusText(BridgeState state) => switch (state.status) {
    BridgeConnectionStatus.connected when state.remoteUsername != null =>
      'Connected as ${state.remoteUsername}',
    BridgeConnectionStatus.error when state.errorMessage != null =>
      state.errorMessage!,
    BridgeConnectionStatus.notAvailable => 'Not configured on server',
    _ => bridgeStatusText(context, state.status),
  };

  Widget _buildFooterNote() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacingXL),
      child: Text(
        'Bridge availability depends on server configuration. '
        'Contact your server admin to enable additional bridges.',
        textAlign: TextAlign.center,
        style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
      ),
    );
  }

  void _openDetail(BuildContext context, BridgePlatform platform) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BridgeDetailPage(
          platform: platform,
          bridgeManager: widget.bridgeManager,
        ),
      ),
    );
  }
}
