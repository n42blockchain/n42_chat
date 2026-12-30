import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../data/datasources/matrix/contact_privacy_service.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../../core/utils/debug_log.dart';

/// 联系人权限设置页面
class ContactPermissionsPage extends StatefulWidget {
  final String userId;
  final String displayName;

  const ContactPermissionsPage({
    super.key,
    required this.userId,
    required this.displayName,
  });

  @override
  State<ContactPermissionsPage> createState() => _ContactPermissionsPageState();
}

class _ContactPermissionsPageState extends State<ContactPermissionsPage> {
  bool _chatOnly = false;
  bool _hideMyMoments = false;
  bool _hideTheirMoments = false;
  bool _hideMyStatus = false;
  bool _isSaving = false;
  bool _saveFailed = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  bool _isLoading = true;
  ContactPrivacyService get _privacy =>
      ContactPrivacyService(getIt<MatrixClientManager>());

  Future<void> _loadPermissions() async {
    if (_loadFailed) setState(() => _loadFailed = false);
    try {
      final data = await _privacy.load(widget.userId);
      if (!mounted) return;
      setState(() {
        _chatOnly = data['chatOnly'] == true;
        _hideMyMoments = data['hideMyMoments'] == true;
        _hideTheirMoments = data['hideTheirMoments'] == true;
        _hideMyStatus = data['hideMyStatus'] == true;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _savePermissions() => _privacy.save(widget.userId, {
    'chatOnly': _chatOnly,
    'hideMyMoments': _hideMyMoments,
    'hideTheirMoments': _hideTheirMoments,
    'hideMyStatus': _hideMyStatus,
  });

  Future<void> _updatePermissions(VoidCallback update) async {
    if (_isSaving || _isLoading) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final saveFailedMessage = S.of(context)?.commonSaveFailed ?? 'Save failed';

    setState(() {
      _isSaving = true;
      update();
    });

    try {
      await _savePermissions();
      if (mounted) setState(() => _saveFailed = false);
    } catch (e) {
      debugLog('ContactPermissionsPage: Failed to save permissions: $e');
      if (!mounted) {
        return;
      }
      await _loadPermissions();
      if (!mounted) return;
      setState(() => _saveFailed = true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(saveFailedMessage),
          backgroundColor: AppColors.errorFill,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    ValueChanged<bool>? onChanged(void Function(bool value) update) =>
        _isLoading || _isSaving
        ? null
        : (value) => _updatePermissions(() => update(value));

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.contactFriendPermissions ?? 'Friend Permissions',
        backgroundColor: context.pageBackground,
      ),
      // Switches of an unknown state would read as "everything allowed".
      body: _loadFailed
          ? N42EmptyState.error(
              title: l10n?.commonLoadFailed,
              description: l10n?.ui3CheckNetworkRetry,
              buttonText: l10n?.commonRetry,
              onButtonPressed: _loadPermissions,
            )
          : ListView(
              padding: mePagePadding,
              children: [
                if (_saveFailed) ...[
                  MaterialBanner(
                    content: Text(l10n?.commonSaveFailed ?? 'Save failed'),
                    actions: [
                      TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => _updatePermissions(() {}),
                        child: Text(l10n?.commonRetry ?? 'Retry'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                ],
                DetailGroup(
                  hasIcons: false,
                  children: [
                    DetailSwitchRow(
                      title: l10n?.contactSetChatOnly ?? 'Set as chat-only',
                      subtitle:
                          l10n?.contactChatOnlyDesc ??
                          'Only allow chatting, hide other content',
                      value: _chatOnly,
                      onChanged: onChanged((v) => _chatOnly = v),
                    ),
                    DetailSwitchRow(
                      title: l10n?.contactHideMyMoments ?? 'Hide my Moments',
                      subtitle:
                          l10n?.contactHideMyMomentsDesc ??
                          'This friend cannot see my Moments',
                      value: _hideMyMoments,
                      onChanged: onChanged((v) => _hideMyMoments = v),
                    ),
                    DetailSwitchRow(
                      title:
                          l10n?.contactHideTheirMoments ?? 'Hide their Moments',
                      subtitle:
                          l10n?.contactHideTheirMomentsDesc ??
                          "Don't see this friend's Moments",
                      value: _hideTheirMoments,
                      onChanged: onChanged((v) => _hideTheirMoments = v),
                    ),
                    DetailSwitchRow(
                      title: l10n?.contactHideMyStatus ?? 'Hide my status',
                      subtitle:
                          l10n?.contactHideMyStatusDesc ??
                          'This friend cannot see my status',
                      value: _hideMyStatus,
                      onChanged: onChanged((v) => _hideMyStatus = v),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
