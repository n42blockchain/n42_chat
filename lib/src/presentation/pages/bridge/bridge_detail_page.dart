import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../integration/bridge/bridge_manager.dart';
import '../../../integration/bridge/bridge_platform.dart';
import '../../../integration/bridge/bridge_state.dart';
import '../../../core/theme/app_dimensions.dart';

import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'bridge_status_text.dart';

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
            child: Text(S.of(ctx)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.errorTextOf(ctx),
            ),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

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
    // A login that waits for the user, such as an unscanned code, can be
    // checked or started again.
    final waiting = _state.isLoading && !_isActionInProgress;
    final canStart = _state.canLogin || _state.hasError || waiting;
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: _info.displayName),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingS,
                AppDimensions.spacing,
                AppDimensions.spacingXL,
              ),
              children: [
                _buildHeader(),
                if (_qrCodeUrl != null) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  _buildQRSection(_qrCodeUrl!),
                ],
                if (_state.isConnected || waiting) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  _buildActions(),
                ],
                if (_lastResponse != null) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  _buildResponseSection(),
                ],
                const SizedBox(height: AppDimensions.spacingM),
                _buildInfoSection(),
              ],
            ),
          ),
          if (canStart || (_isActionInProgress && !_state.isConnected))
            CommunityBottomBar(
              child: N42Button.primary(
                text: _state.canLogin
                    ? S.of(context)?.ui3Connect ?? 'Connect'
                    : S.of(context)?.commonRetry ?? 'Retry',
                size: N42ButtonSize.large,
                isLoading: _isActionInProgress,
                onPressed: _handleLogin,
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
    decoration: chatCardDecoration(context),
    padding: const EdgeInsets.all(AppDimensions.spacing),
    child: child,
  );

  Widget _caption(String text) => Text(
    text,
    style: AppTextStyles.bodySmall.copyWith(
      fontWeight: FontWeight.w600,
      color: context.textSecondary,
    ),
  );

  Widget _buildHeader() {
    final statusColor = bridgeStatusColor(context, _state.status);
    final note = AppTextStyles.bodySmall.copyWith(color: context.textSecondary);
    return _card(
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          meIconBox(context, _info.icon),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      bridgeStatusIcon(_state.status),
                      color: statusColor,
                      size: AppDimensions.iconSizeSmall,
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Expanded(
                      child: Text(
                        bridgeStatusText(context, _state.status),
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                if (_state.remoteUsername != null)
                  Text(
                    _state.remoteUsername!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                Text(_info.description, style: note),
                if (_state.hasError && _state.errorMessage != null)
                  Text(
                    _state.errorMessage!,
                    style: note.copyWith(color: statusColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    final divider = Divider(
      height: AppDimensions.dividerThickness,
      thickness: AppDimensions.dividerThickness,
      indent: 56,
      color: context.dividerThin,
    );
    return meGroupCard(
      context,
      children: [
        if (_state.isConnected) ...[
          _buildActionTile(
            icon: Icons.people_outline,
            title: 'Sync Contacts',
            onTap: _handleSync,
          ),
          divider,
        ],
        _buildActionTile(
          icon: Icons.refresh,
          title: 'Refresh Status',
          onTap: _handleRefreshStatus,
        ),
        if (_state.isConnected) ...[
          divider,
          _buildActionTile(
            icon: Icons.logout,
            title: 'Disconnect',
            color: AppColors.errorTextOf(context),
            onTap: _handleLogout,
          ),
        ],
      ],
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return CommunityRow(
      leading: Icon(icon, color: color ?? context.textSecondary, size: 24),
      title: title,
      titleColor: _isActionInProgress ? context.textSecondary : color,
      onTap: _isActionInProgress ? null : onTap,
    );
  }

  Widget _buildResponseSection() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _caption('Bridge response'),
          const SizedBox(height: AppDimensions.spacingS),
          SelectableText(
            _lastResponse!,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRSection(String mxcUrl) {
    const size = 220.0;
    final client = MatrixClientManager.instance.client;
    final url = mx_utils.MatrixUtils.mxcToHttp(mxcUrl, client: client);
    final failed = Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacing),
        child: Text(
          S.of(context)?.commonLoadFailed ?? 'Failed to load',
          textAlign: TextAlign.center,
          // The tile stays white in dark mode so that the code scans.
          style: AppTextStyles.bodySmall.copyWith(color: Colors.black),
        ),
      ),
    );
    return _card(
      Column(
        children: [
          Text(
            S.of(context)?.qrcodeScanQrCode ?? 'Scan QR Code',
            style: AppTextStyles.headlineSmall.copyWith(
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          Text(
            'Open ${_info.displayName} on your phone and scan this QR code to link your account.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacing),
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
            child: url == null
                ? failed
                : Image.network(
                    url,
                    headers:
                        mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
                          url,
                          client: client,
                        ),
                    semanticLabel:
                        S.of(context)?.qrcodeScanQrCode ?? 'Scan QR Code',
                    filterQuality: FilterQuality.none,
                    loadingBuilder: (_, child, progress) =>
                        progress == null ? child : const N42Loading(),
                    errorBuilder: (_, _, _) => failed,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    final l10n = S.of(context);
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Platform', _info.displayName),
          _buildInfoRow(
            l10n?.settingsStatus ?? 'Status',
            _info.isActive ? 'Active' : 'Low maintenance',
          ),
          _buildInfoRow(l10n?.settingsLanguage ?? 'Language', _info.language),
          _buildInfoRow('DMs', _support(_info.supportsDM)),
          _buildInfoRow('Groups', _support(_info.supportsGroups)),
          _buildInfoRow('Relay mode', _support(_info.supportsRelay)),
          _buildInfoRow(
            'Auth methods',
            _info.authMethods.map((m) => m.name).join(', '),
          ),
        ],
      ),
    );
  }

  String _support(bool supported) => supported ? 'Supported' : 'Not supported';

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingXS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
