import '../../../l10n/app_localizations.dart';
import '../../domain/entities/stored_account_entity.dart';
import '../../domain/entities/user_profile_entity.dart';

/// One-line summaries for the accounts hub. Each takes the page's [S] and
/// falls back to English without it.
class SystemAccountSummaryHelper {
  const SystemAccountSummaryHelper._();

  static String accountSummary(List<StoredAccountEntity> accounts, {S? l10n}) {
    if (l10n != null) {
      return accounts.isEmpty
          ? l10n.accountNoSaved
          : l10n.ui3AccountCount(accounts.length);
    }
    if (accounts.isEmpty) {
      return 'No saved accounts on this device';
    }

    final activeCount = accounts.where((account) => account.isCurrent).length;
    final savedLabel = '${accounts.length} saved on this device';
    if (activeCount <= 0) {
      return savedLabel;
    }
    return '$savedLabel · $activeCount active now';
  }

  static String deviceSummary({
    required int deviceCount,
    String? currentDeviceId,
    S? l10n,
  }) {
    if (l10n != null) {
      final currentId = _compactDeviceId(currentDeviceId);
      return [
        if (deviceCount > 0) l10n.ui3DeviceCount(deviceCount),
        currentId == null
            ? l10n.settingsThisDevice
            : '${l10n.settingsThisDevice} $currentId',
      ].join(' · ');
    }
    if (deviceCount <= 0) {
      return 'Current session only';
    }

    final countLabel = deviceCount == 1
        ? '1 signed-in device'
        : '$deviceCount signed-in devices';
    final compactDeviceId = _compactDeviceId(currentDeviceId);
    if (compactDeviceId == null) {
      return countLabel;
    }
    return '$countLabel · current $compactDeviceId';
  }

  static String notificationSummary(NotificationSettings settings, {S? l10n}) {
    if (l10n != null) {
      if (!settings.enabled) return l10n.chatTimerOff;
      if (settings.doNotDisturb) {
        return '${l10n.settingsDoNotDisturbMode} '
            '${settings.doNotDisturbStart ?? '22:00'}–'
            '${settings.doNotDisturbEnd ?? '07:00'}';
      }
      return switch (settings.privacyMode) {
        NotificationPrivacyMode.full => l10n.settingsShowMessagePreview,
        NotificationPrivacyMode.senderOnly => l10n.settingsSenderOnly,
        NotificationPrivacyMode.hidden => l10n.settingsHiddenNotification,
      };
    }
    if (!settings.enabled) {
      return 'Notifications off';
    }
    if (settings.doNotDisturb) {
      final start = settings.doNotDisturbStart ?? '22:00';
      final end = settings.doNotDisturbEnd ?? '07:00';
      return 'Focus hours $start-$end';
    }

    switch (settings.privacyMode) {
      case NotificationPrivacyMode.full:
        return 'Preview, sound, and vibration controls';
      case NotificationPrivacyMode.senderOnly:
        return 'Show sender only on lock screen';
      case NotificationPrivacyMode.hidden:
        return 'Private notifications only';
    }
  }

  static String usernameSummary(String? username, {S? l10n}) {
    final trimmed = username?.trim();
    if (l10n != null) {
      return trimmed == null || trimmed.isEmpty
          ? l10n.commonNotSet
          : '@$trimmed';
    }
    if (trimmed == null || trimmed.isEmpty) {
      return 'Share your account without exposing phone number';
    }
    return '@$trimmed · public handle for direct contact';
  }

  static String currentAccountLabel({
    required String? userId,
    required String? homeserver,
    S? l10n,
  }) {
    final normalizedUserId = userId?.trim();
    if (normalizedUserId == null || normalizedUserId.isEmpty) {
      return l10n?.profileNotLoggedIn ?? 'Not signed in';
    }

    final normalizedHomeserver = homeserver?.trim();
    if (normalizedHomeserver == null || normalizedHomeserver.isEmpty) {
      return normalizedUserId;
    }
    return '$normalizedUserId · $normalizedHomeserver';
  }

  static String? _compactDeviceId(String? deviceId) {
    final normalized = deviceId?.trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    if (normalized.length <= 8) {
      return normalized;
    }
    return '${normalized.substring(0, 4)}...${normalized.substring(normalized.length - 4)}';
  }
}
