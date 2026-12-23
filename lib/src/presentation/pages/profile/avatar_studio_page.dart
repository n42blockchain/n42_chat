import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../domain/entities/avatar_decoration_preset.dart';
import '../../../domain/entities/user_entity.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../widgets/common/common_widgets.dart';
import 'nft_avatar_picker_page.dart';
import '../../../core/theme/app_dimensions.dart';

enum _AvatarStudioOperation { decoration, bindNft, clearNft }

class AvatarStudioPage extends StatefulWidget {
  const AvatarStudioPage({super.key});

  @override
  State<AvatarStudioPage> createState() => _AvatarStudioPageState();
}

class _AvatarStudioPageState extends State<AvatarStudioPage> {
  _AvatarStudioOperation? _pendingOperation;
  String? _pendingSuccessMessage;

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const LoadUserProfileData());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final backgroundColor = context.pageBackground;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (_pendingOperation == null) return;

        if (state.status == AuthStatus.authenticated) {
          final successMessage = _pendingSuccessMessage;
          setState(() {
            _pendingOperation = null;
            _pendingSuccessMessage = null;
          });
          if (successMessage != null && successMessage.isNotEmpty) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(successMessage)));
          }
        } else if (state.status == AuthStatus.error) {
          final error =
              state.errorMessage ??
              (S.of(context)?.chatUpdateFailed ?? 'Update failed');
          setState(() {
            _pendingOperation = null;
            _pendingSuccessMessage = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: AppColors.errorFill,
            ),
          );
        }
      },
      builder: (context, state) {
        final user = state.user;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: N42AppBar(
            title: S.of(context)?.ui3ProfileAvatarStudio ?? 'Avatar Studio',
            backgroundColor: context.navBarColor,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _buildHeroCard(context, isDark, user),
              const SizedBox(height: AppDimensions.spacing),
              _buildDecorationSection(context, user),
              const SizedBox(height: AppDimensions.spacing),
              _buildNftSection(context, user),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroCard(BuildContext context, bool isDark, UserEntity? user) {
    final surfaceColor = context.surfaceColor;
    final textColor = context.textPrimary;
    final subtitleColor = context.textSecondary;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          N42Avatar(
            imageUrl: user?.avatarUrl,
            name: user?.displayName,
            size: 88,
            borderRadius: 24,
            isNftAvatar: user?.hasNftAvatar ?? false,
            decorationPreset:
                user?.avatarDecorationPreset ?? AvatarDecorationPreset.none,
          ),
          const SizedBox(height: 14),
          Text(
            user?.effectiveDisplayName ?? (S.of(context)?.commonMe ?? 'Me'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: _buildSummaryChips(
              isDark: isDark,
              user: user,
              subtitleColor: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSummaryChips({
    required bool isDark,
    required UserEntity? user,
    required Color subtitleColor,
  }) {
    final l10n = S.of(context);
    final labels = <String>[
      if (user?.hasNftAvatar ?? false) l10n?.web3NftAvatar ?? 'NFT Avatar',
      if ((user?.avatarDecorationPreset ?? AvatarDecorationPreset.none) !=
          AvatarDecorationPreset.none)
        (user?.avatarDecorationPreset ?? AvatarDecorationPreset.none)
            .displayName,
      if (!(user?.hasNftAvatar ?? false) &&
          (user?.avatarDecorationPreset ?? AvatarDecorationPreset.none) ==
              AvatarDecorationPreset.none)
        l10n?.ui3PhotoAvatar ?? 'Photo Avatar',
    ];

    return labels
        .map(
          (label) => Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacingM,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: ChatColors.of(context).cardFillSubtle,
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            ),
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: subtitleColor),
            ),
          ),
        )
        .toList();
  }

  Widget _buildDecorationSection(BuildContext context, UserEntity? user) {
    final surfaceColor = context.surfaceColor;
    final textColor = context.textPrimary;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.of(context)?.ui3AvatarStyles ?? 'Avatar Styles',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            S.of(context)?.ui3AvatarStylesDesc ?? 'Reuse one decoration selector for profile and avatar entry points.',
            style: TextStyle(fontSize: 13, color: context.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spacing),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: AvatarDecorationPreset.values.length,
            // Height follows the text scale: a fixed aspect ratio clipped
            // the label at 320pt width and at 130% text size.
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent:
                  84 + MediaQuery.textScalerOf(context).scale(12) * 2.4,
            ),
            itemBuilder: (context, index) {
              final preset = AvatarDecorationPreset.values[index];
              final isSelected = preset == user?.avatarDecorationPreset;
              return _DecorationCard(
                preset: preset,
                isSelected: isSelected,
                imageUrl: user?.avatarUrl,
                name: user?.displayName,
                isNftAvatar: user?.hasNftAvatar ?? false,
                onTap: () => _updateAvatarStyle(preset),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNftSection(BuildContext context, UserEntity? user) {
    final surfaceColor = context.surfaceColor;
    final l10n = S.of(context);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _buildActionTile(
            context,
            icon: Icons.token_outlined,
            title: user?.hasNftAvatar ?? false
                ? (l10n?.ui3ReplaceNftAvatar ?? 'Replace NFT Avatar')
                : (l10n?.profileBindNftAvatar ?? 'Bind NFT Avatar'),
            subtitle:
                l10n?.ui3NftAvatarDesc ??
                'Use an on-chain collectible as your avatar.',
            iconColor: const Color(0xFFF9A825),
            onTap: _openNftPicker,
          ),
          if (user?.hasNftAvatar ?? false) ...[
            Divider(height: 1, indent: 56, color: context.dividerColor),
            _buildActionTile(
              context,
              icon: Icons.restart_alt,
              title: l10n?.ui3UsePhotoAvatar ?? 'Use Photo Avatar',
              subtitle:
                  l10n?.ui3UsePhotoAvatarDesc ??
                  'Keep your uploaded avatar and clear the NFT binding.',
              iconColor: AppColors.error,
              onTap: _clearNftAvatar,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(title),
      subtitle: Text(subtitle, style: TextStyle(color: context.textSecondary)),
      trailing: const Icon(AppIcons.chevron),
      onTap: onTap,
    );
  }

  void _updateAvatarStyle(AvatarDecorationPreset preset) {
    final currentPreset =
        context.read<AuthBloc>().state.user?.avatarDecorationPreset ??
        AvatarDecorationPreset.none;
    if (preset == currentPreset) return;

    _dispatchUpdate(
      operation: _AvatarStudioOperation.decoration,
      successMessage:
          S.of(context)?.ui3AvatarStyleSet(preset.displayName) ??
          'Avatar style set to: ${preset.displayName}',
      event: UpdateUserProfile(avatarDecorationPreset: preset.storageKey),
    );
  }

  Future<void> _openNftPicker() async {
    final authBloc = context.read<AuthBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: authBloc,
          child: NftAvatarPickerPage(
            onConfirm:
                ({
                  required String imageUrl,
                  required String contractAddress,
                  required int tokenId,
                  required int chainId,
                }) {
                  _dispatchUpdate(
                    operation: _AvatarStudioOperation.bindNft,
                    successMessage:
                        S.of(context)?.ui3NftAvatarUpdated ??
                        'NFT avatar updated',
                    event: UpdateUserProfile(
                      nftContractAddress: contractAddress,
                      nftTokenId: tokenId,
                      nftChainId: chainId,
                      nftImageUrl: imageUrl,
                    ),
                  );
                },
          ),
        ),
      ),
    );
  }

  Future<void> _clearNftAvatar() async {
    final l10n = S.of(context);
    // Unbinding the NFT is a destructive account change: confirm first.
    final confirmed = await context.showConfirmDialog(
      title: l10n?.ui3UsePhotoAvatar ?? 'Use Photo Avatar',
      content:
          l10n?.ui3UsePhotoAvatarDesc ??
          'Keep your uploaded avatar and clear the NFT binding.',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    _dispatchUpdate(
      operation: _AvatarStudioOperation.clearNft,
      successMessage:
          l10n?.ui3SwitchedToPhotoAvatar ?? 'Switched back to photo avatar',
      event: const UpdateUserProfile(clearNftAvatar: true),
    );
  }

  void _dispatchUpdate({
    required _AvatarStudioOperation operation,
    required String successMessage,
    required UpdateUserProfile event,
  }) {
    // Ignore taps while a profile update is in flight.
    if (_pendingOperation != null) return;
    setState(() {
      _pendingOperation = operation;
      _pendingSuccessMessage = successMessage;
    });
    context.read<AuthBloc>().add(event);
  }
}

class _DecorationCard extends StatelessWidget {
  final AvatarDecorationPreset preset;
  final bool isSelected;
  final String? imageUrl;
  final String? name;
  final bool isNftAvatar;
  final VoidCallback onTap;

  const _DecorationCard({
    required this.preset,
    required this.isSelected,
    required this.imageUrl,
    required this.name,
    required this.isNftAvatar,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.spacingM),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? AppColors.primaryOf(context)
                  : context.dividerColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              N42Avatar(
                imageUrl: imageUrl,
                name: name,
                size: 46,
                decorationPreset: preset,
                isNftAvatar: isNftAvatar,
              ),
              const SizedBox(height: 10),
              Text(
                preset.displayName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
