import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/story_entity.dart';
import '../../../domain/entities/user_entity.dart';
import '../../helpers/story_interaction_helper.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/moment/moment_bloc.dart';
import '../../blocs/story/story_bloc.dart';
import '../../blocs/story/story_event.dart';
import '../../blocs/story/story_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/story/story_bar.dart';
import '../../../integration/wallet_bridge.dart';
import '../../blocs/social/social_graph_bloc.dart';
import '../game/game_center_page.dart';
import '../moment/create_moment_page.dart';
import '../social/social_graph_page.dart';
import '../moment/moment_list_page.dart';
import '../profile/avatar_studio_page.dart';
import '../story/create_story_page.dart';
import '../story/story_viewer_page.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';

class SocialHubPage extends StatelessWidget {
  const SocialHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<StoryBloc>()
        ..add(const LoadStories())
        ..add(const SubscribeStories()),
      child: const _SocialHubView(),
    );
  }
}

class _SocialHubView extends StatelessWidget {
  const _SocialHubView();

  @override
  Widget build(BuildContext context) {
    final bgColor = context.pageBackground;
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: N42AppBar(
        title: l10n?.ui3StoriesAndFun ?? 'Stories & Fun',
        backgroundColor: context.navBarColor,
      ),
      body: BlocBuilder<StoryBloc, StoryState>(
        builder: (context, state) {
          final authUser = _tryGetAuthUser(context);

          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 32),
            children: [
              StoryBar(
                userStories: state.userStories,
                myStory: _buildMyStory(authUser, state),
                myAvatarUrl: authUser?.avatarUrl,
                myName: authUser?.displayName,
                onMyStoryTap: () => _openMyStory(context, authUser, state),
                onUserStoryTap: (userStory) =>
                    _openUserStory(context, userStory, state),
                onAddStory: () => _openCreateStory(context),
              ),
              if (state.error != null && state.userStories.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n?.commonLoadFailed ?? 'Failed to load',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ),
                      N42Button.text(
                        text: l10n?.commonRetry ?? 'Retry',
                        onPressed: () =>
                            context.read<StoryBloc>().add(const LoadStories()),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppDimensions.spacing),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                ),
                child: _ActionList(
                  actions: [
                    _QuickAction(
                      title: l10n?.ui3CreateStory ?? 'Create Story',
                      subtitle:
                          l10n?.ui3CreateStoryDesc ??
                          'Post a text or photo status.',
                      icon: Icons.add_circle_outline,
                      onTap: () => _openCreateStory(context),
                    ),
                    _QuickAction(
                      title: l10n?.ui3StoryCamera ?? 'Story Camera',
                      subtitle:
                          l10n?.ui3StoryCameraDesc ??
                          'Jump straight into filters and photo editing.',
                      icon: Icons.auto_awesome,
                      onTap: () => _openStoryCamera(context),
                    ),
                    _QuickAction(
                      title: S.of(context)?.commonMoments ?? 'Moments',
                      subtitle:
                          l10n?.ui3MomentsDesc ??
                          'Open the full feed and comments.',
                      icon: Icons.photo_library_outlined,
                      onTap: () => _openMoments(context),
                    ),
                    _QuickAction(
                      title: l10n?.ui3MomentCamera ?? 'Moment Camera',
                      subtitle:
                          l10n?.ui3MomentCameraDesc ??
                          'Create a post and pick media immediately.',
                      icon: Icons.camera_alt_outlined,
                      onTap: () => _openCreateMoment(context),
                    ),
                    _QuickAction(
                      title: S.of(context)?.discoverGames ?? 'Games',
                      subtitle:
                          l10n?.ui3GamesDesc ??
                          'Launch the built-in casual game center.',
                      icon: Icons.sports_esports_outlined,
                      onTap: () => _openGames(context),
                    ),
                    _QuickAction(
                      title: l10n?.ui3AvatarStudio ?? 'Avatar Studio',
                      subtitle:
                          l10n?.ui3AvatarStudioDesc ??
                          'Decorations, NFT avatar and identity flair.',
                      icon: Icons.face_retouching_natural,
                      onTap: () => _openAvatarStudio(context),
                    ),
                    _QuickAction(
                      title: l10n?.ui3SocialGraph ?? 'Social Graph',
                      subtitle:
                          l10n?.ui3SocialGraphDesc ??
                          'On-chain follows, fans and connections.',
                      icon: Icons.hub_outlined,
                      onTap: () => _openSocialGraph(context),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  UserStories? _buildMyStory(UserEntity? authUser, StoryState state) {
    if (state.myStories.isEmpty) return null;

    final currentUserId = MatrixClientManager.instance.userId;
    if (currentUserId == null) return null;

    return UserStories(
      userId: currentUserId,
      userName: authUser?.displayName ?? currentUserId,
      avatarUrl: authUser?.avatarUrl ?? state.myStories.first.userAvatarUrl,
      stories: state.myStories,
      lastUpdated: state.myStories.first.createdAt,
    );
  }

  UserEntity? _tryGetAuthUser(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.user;
    } catch (_) {
      return null;
    }
  }

  void _openCreateStory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<StoryBloc>(),
          child: const CreateStoryPage(),
        ),
      ),
    );
  }

  void _openStoryCamera(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<StoryBloc>(),
          child: const CreateStoryPage(
            initialMode: StoryMode.photo,
            autoPickMedia: true,
          ),
        ),
      ),
    );
  }

  void _openMoments(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const MomentListPage()));
  }

  void _openCreateMoment(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => getIt<MomentBloc>(),
          child: const CreateMomentPage(autoPickImages: true),
        ),
      ),
    );
  }

  void _openGames(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const GameCenterPage()));
  }

  /// 链上社交图谱（关注/粉丝/推荐）。页面/bloc/数据层此前全部就位，但全仓
  /// 零导航入口（附录 C 误标 ✅，2026-08-15 复核发现）——在此接线。
  /// 需要钱包地址：宿主未注入钱包桥或未创建钱包时给出明确提示而非空白页。
  void _openSocialGraph(BuildContext context) {
    // SocialGraphBloc 仅在宿主开 enableSocialGraph（依赖 DeBank key）时注册。
    // 八测在治理入口踩过同构崩溃（无条件入口 + 条件注册 = 点击即
    // GetIt not registered），此处必须先判注册再取。
    if (!getIt.isRegistered<SocialGraphBloc>()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3SocialGraphNotConfigured ??
                'Social graph is not configured on this build',
          ),
        ),
      );
      return;
    }
    final address = getIt.isRegistered<IWalletBridge>()
        ? getIt<IWalletBridge>().walletAddress
        : null;
    if (address == null || address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3ConnectWalletForSocialGraph ??
                'Connect a wallet to view your social graph',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => getIt<SocialGraphBloc>(),
          child: SocialGraphPage(address: address),
        ),
      ),
    );
  }

  void _openAvatarStudio(BuildContext context) {
    try {
      final authBloc = context.read<AuthBloc>();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: authBloc,
            child: const AvatarStudioPage(),
          ),
        ),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3AvatarStudioSignIn ??
                'Avatar Studio requires a signed-in user',
          ),
        ),
      );
    }
  }

  void _openMyStory(
    BuildContext context,
    UserEntity? authUser,
    StoryState state,
  ) {
    final myStory = _buildMyStory(authUser, state);
    if (myStory == null) {
      _openCreateStory(context);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryViewerPage(
          allUserStories: [myStory],
          currentUserId:
              authUser?.userId ?? MatrixClientManager.instance.userId,
          onDeleteStory: (story) => _handleStoryDelete(context, story),
        ),
      ),
    );
  }

  void _openUserStory(
    BuildContext context,
    UserStories userStory,
    StoryState state,
  ) {
    final userIndex = state.userStories.indexOf(userStory);
    if (userIndex < 0) return;

    final authUser = _tryGetAuthUser(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryViewerPage(
          allUserStories: state.userStories,
          initialUserIndex: userIndex,
          currentUserId:
              authUser?.userId ?? MatrixClientManager.instance.userId,
          onStoryViewed: (story) {
            context.read<StoryBloc>().add(ViewStory(story.id));
          },
          onDeleteStory: (story) => _handleStoryDelete(context, story),
          onReply: (userId, storyId, message) {
            return _handleStoryReply(
              context,
              userId: userId,
              storyId: storyId,
              message: message,
            );
          },
        ),
      ),
    );
  }

  Future<bool> _handleStoryReply(
    BuildContext context, {
    required String userId,
    required String storyId,
    required String message,
  }) {
    return StoryInteractionHelper.replyToStory(
      context,
      userId: userId,
      storyId: storyId,
      message: message,
    );
  }

  Future<bool> _handleStoryDelete(BuildContext context, StoryEntity story) {
    return StoryInteractionHelper.deleteStory(
      storyBloc: context.read<StoryBloc>(),
      story: story,
    );
  }
}

class _QuickAction {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

class _ActionList extends StatelessWidget {
  final List<_QuickAction> actions;

  const _ActionList({required this.actions});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: chatCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Column(
          children: [for (final action in actions) _buildRow(context, action)],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, _QuickAction action) {
    return InkWell(
      onTap: action.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        child: Row(
          children: [
            Icon(action.icon, size: 24, color: context.textSecondary),
            const SizedBox(width: AppDimensions.spacing),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    action.title,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  Text(
                    action.subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(AppIcons.chevron, size: 20, color: context.textTertiary),
          ],
        ),
      ),
    );
  }
}
