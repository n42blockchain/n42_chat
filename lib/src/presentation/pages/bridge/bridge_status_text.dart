import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../integration/bridge/bridge_state.dart';

/// The connection state in words.
String bridgeStatusText(BuildContext context, BridgeConnectionStatus status) {
  final l10n = S.of(context);
  return switch (status) {
    BridgeConnectionStatus.connected => 'Connected',
    BridgeConnectionStatus.connecting =>
      l10n?.chatConnectingCall ?? 'Connecting...',
    BridgeConnectionStatus.reconnecting =>
      l10n?.callReconnectingCall ?? 'Reconnecting...',
    BridgeConnectionStatus.error => 'Connection error',
    BridgeConnectionStatus.disconnected => 'Not Connected',
    BridgeConnectionStatus.notAvailable => 'Not Available',
  };
}

IconData bridgeStatusIcon(BridgeConnectionStatus status) => switch (status) {
  BridgeConnectionStatus.connected => Icons.check_circle,
  BridgeConnectionStatus.connecting ||
  BridgeConnectionStatus.reconnecting => Icons.sync,
  BridgeConnectionStatus.error => Icons.error_outline,
  BridgeConnectionStatus.disconnected => Icons.link_off,
  BridgeConnectionStatus.notAvailable => Icons.block,
};

/// Text-safe on the card surface.
Color bridgeStatusColor(BuildContext context, BridgeConnectionStatus status) =>
    switch (status) {
      BridgeConnectionStatus.connected => AppColors.primaryOnTintOf(context),
      BridgeConnectionStatus.error => AppColors.errorTextOf(context),
      _ => context.textSecondary,
    };
