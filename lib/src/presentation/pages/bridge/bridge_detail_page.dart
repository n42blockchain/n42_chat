import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../integration/bridge/bridge_manager.dart';
import '../../../integration/bridge/bridge_platform.dart';
import '../../../integration/bridge/bridge_state.dart';
import '../../../core/theme/app_dimensions.dart';

import '../../widgets/common/n42_app_bar.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Detail page for a single bridge platform.
///
/// Shows connection status, allows login/logout, and provides
/// bridge management controls.
class BridgeDetailPage extends StatefulWidget {
  final BridgePlatform platform;
  final BridgeManager bridgeManager;

  const BridgeDetailPage({
    super.key,
    required this.platform,
    required this.bridgeManager,
  });

  @override
  State<BridgeDetailPage> createState() => _BridgeDetailPageState();
}

class _BridgeDetailPageState extends State<BridgeDetailPage> {
  StreamSubscription<Map<BridgePlatform, BridgeState>>? _subscription;
  late BridgeState _state;
  bool _isActionInProgress = false;
  String? _lastResponse;
  String? _qrCodeUrl;

  BridgePlatformInfo get _info =>
      BridgePlatformRegistry.getInfo(widget.platform);

  /// Text-safe shade of [color] on the section surface (4.5:1); system
  /// red / orange and many platform brand colors fail on white.
  Color _onSurface(Color color) => ChatContrast.onTint(
    color,
    [context.surfaceColor],
    dark: context.isDarkMode,
    alpha: 0,
  );

  @override
  void initState() {
    super.initState();
    _state = widget.bridgeManager.getState(widget.platform);
    _subscription = widget.bridgeManager.stateStream.listen((states) {
      final newState = states[widget.platform];
      if (newState != null && mounted) {
        setState(() => _state = newState);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _isActionInProgress = true;
      _lastResponse = null;
      _qrCodeUrl = null;
    });

    try {
      final response = await widget.bridgeManager.login(widget.platform);
      if (mounted) {
        setState(() {
          _lastResponse = response.text;
          _qrCodeUrl = response.qrCodeUrl;
          _isActionInProgress = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastResponse = 'Error: $e';
          _isActionInProgress = false;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Disconnect ${_info.displayName}?'),
        content: const Text(
          'You will stop receiving messages from this platform '
          'until you reconnect.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: _onSurface(AppColors.error),
            ),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isActionInProgress = true);

    try {
      final response = await widget.bridgeManager.logout(widget.platform);
      if (mounted) {
        setState(() {
          _lastResponse = response.text;
          _isActionInProgress = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastResponse = 'Error: $e';
          _isActionInProgress = false;
        });
      }
    }
  }

  Future<void> _handleSync() async {
    setState(() => _isActionInProgress = true);

    try {
      final response = await widget.bridgeManager.syncContacts(widget.platform);
      if (mounted) {
        setState(() {
          _lastResponse = response.text;
          _isActionInProgress = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastResponse = 'Error: $e';
          _isActionInProgress = false;
        });
      }
    }
  }

  Future<void> _handleRefreshStatus() async {
    setState(() => _isActionInProgress = true);

    try {
      final response = await widget.bridgeManager.queryStatus(widget.platform);
      if (mounted) {
        setState(() {
          _lastResponse = response.text;
          _isActionInProgress = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastResponse = 'Error: $e';
          _isActionInProgress = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: _info.displayName),
      body: ListView(
        children: [
          _buildHeader(isDark),
          const SizedBox(height: AppDimensions.spacingM),
          _buildStatusSection(isDark),
          const SizedBox(height: AppDimensions.spacingM),
          _buildActionsSection(isDark),
          if (_lastResponse != null) ...[
            const SizedBox(height: AppDimensions.spacingM),
            _buildResponseSection(isDark),
          ],
          if (_qrCodeUrl != null) ...[
            const SizedBox(height: AppDimensions.spacingM),
            _buildQRSection(isDark),
          ],
          const SizedBox(height: AppDimensions.spacingM),
          _buildInfoSection(isDark),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(AppDimensions.spacingXL),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _info.brandColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
            ),
            child: Icon(_info.icon, color: _info.brandColor, size: 32),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            _info.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          Text(
            _info.description,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: context.textSupporting,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusSection(bool isDark) {
    final bgColor = context.surfaceColor;
    final textColor = context.textPrimary;

    return Container(
      color: bgColor,
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STATUS',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: context.textSupporting,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Row(
            children: [
              _buildStatusIndicator(),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _statusTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                    if (_state.remoteUsername != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          _state.remoteUsername!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.3,
                            color: context.textSupporting,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator() {
    Color color;
    IconData icon;

    switch (_state.status) {
      case BridgeConnectionStatus.connected:
        color = AppColors.primaryOf(context);
        icon = Icons.check_circle;
      case BridgeConnectionStatus.connecting:
      case BridgeConnectionStatus.reconnecting:
        color = _onSurface(AppColors.warning);
        icon = Icons.sync;
      case BridgeConnectionStatus.error:
        color = AppColors.error;
        icon = Icons.error;
      case BridgeConnectionStatus.disconnected:
        color = context.textSecondary;
        icon = Icons.remove_circle_outline;
      case BridgeConnectionStatus.notAvailable:
        color = context.textSecondary;
        icon = Icons.block;
    }

    return Icon(icon, color: color, size: 28);
  }

  String get _statusTitle {
    switch (_state.status) {
      case BridgeConnectionStatus.connected:
        return 'Connected';
      case BridgeConnectionStatus.connecting:
        return 'Connecting...';
      case BridgeConnectionStatus.reconnecting:
        return 'Reconnecting...';
      case BridgeConnectionStatus.error:
        return 'Error';
      case BridgeConnectionStatus.disconnected:
        return 'Not Connected';
      case BridgeConnectionStatus.notAvailable:
        return 'Not Available';
    }
  }

  Widget _buildActionsSection(bool isDark) {
    final bgColor = context.surfaceColor;

    // Material (not a colored Container) so the ListTile ink is visible.
    return Material(
      color: bgColor,
      child: Column(
        children: [
          if (_state.canLogin)
            _buildActionTile(
              icon: Icons.login,
              title: 'Connect',
              color: _info.brandColor,
              onTap: _isActionInProgress ? null : _handleLogin,
            ),
          if (_state.isConnected) ...[
            _buildActionTile(
              icon: Icons.sync,
              title: 'Sync Contacts',
              onTap: _isActionInProgress ? null : _handleSync,
            ),
            _buildActionTile(
              icon: Icons.refresh,
              title: 'Refresh Status',
              onTap: _isActionInProgress ? null : _handleRefreshStatus,
            ),
            const Divider(height: 1),
            _buildActionTile(
              icon: Icons.logout,
              title: 'Disconnect',
              color: AppColors.error,
              onTap: _isActionInProgress ? null : _handleLogout,
            ),
          ],
          if (_state.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppDimensions.spacing),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_state.hasError)
            _buildActionTile(
              icon: Icons.refresh,
              title: 'Retry Connection',
              color: AppColors.warning,
              onTap: _isActionInProgress ? null : _handleLogin,
            ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    Color? color,
    VoidCallback? onTap,
  }) {
    final defaultColor = context.textPrimary;
    final tint = color == null ? defaultColor : _onSurface(color);

    return ListTile(
      leading: Icon(icon, color: tint, size: 22),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: tint, fontSize: 16, height: 1.3),
      ),
      trailing: _isActionInProgress
          ? const SizedBox(
              width: AppDimensions.spacingL,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
      onTap: onTap,
    );
  }

  Widget _buildResponseSection(bool isDark) {
    final bgColor = context.surfaceColor;

    return Container(
      color: bgColor,
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BRIDGE RESPONSE',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: context.textSupporting,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          SelectableText(
            _lastResponse!,
            style: TextStyle(
              fontSize: 14,
              color: context.textSecondary,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRSection(bool isDark) {
    final bgColor = context.surfaceColor;

    return Container(
      color: bgColor,
      padding: const EdgeInsets.all(AppDimensions.spacingXL),
      child: Column(
        children: [
          Text(
            'Scan QR Code',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            'Open ${_info.displayName} on your phone and scan this QR code to link your account.',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: context.textSupporting,
            ),
          ),
          const SizedBox(height: AppDimensions.spacing),
          // QR code would be displayed here using the mxc:// URL
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Center(
              child: Text(
                'QR Code\n(from bridge bot)',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(bool isDark) {
    final bgColor = context.surfaceColor;
    final textColor = context.textSupporting;

    return Container(
      color: bgColor,
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INFO',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: textColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildInfoRow('Platform', _info.displayName, textColor),
          _buildInfoRow(
            'Status',
            _info.isActive ? 'Active' : 'Low maintenance',
            textColor,
          ),
          _buildInfoRow('Language', _info.language, textColor),
          _buildInfoRow(
            'DMs',
            _info.supportsDM ? 'Supported' : 'Not supported',
            textColor,
          ),
          _buildInfoRow(
            'Groups',
            _info.supportsGroups ? 'Supported' : 'Not supported',
            textColor,
          ),
          _buildInfoRow(
            'Relay mode',
            _info.supportsRelay ? 'Supported' : 'Not supported',
            textColor,
          ),
          _buildInfoRow(
            'Auth methods',
            _info.authMethods.map((m) => m.name).join(', '),
            textColor,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingXS),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, height: 1.3, color: color),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.3,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
