import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/sticker_pack_subscription.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/repositories/sticker_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

/// Lists references directly, so loss of source-room access cannot hide removal.
class StickerSubscriptionsPage extends StatefulWidget {
  const StickerSubscriptionsPage({super.key});

  @override
  State<StickerSubscriptionsPage> createState() =>
      _StickerSubscriptionsPageState();
}

class _StickerSubscriptionsPageState extends State<StickerSubscriptionsPage> {
  late final IStickerRepository _repository = getIt<IStickerRepository>();
  IAuthRepository? _auth;
  IAccountBoundDeletionLifecycle? _lifecycle;
  AuthSessionInvalidation? _generation;
  StreamSubscription<AuthSessionInvalidation>? _invalidations;
  StreamSubscription<void>? _sessions;
  List<StickerPackSubscription> _references = [];
  BuildContext? _confirmation;
  bool _loading = true;
  bool _writing = false;
  bool _failed = false;
  bool _saveFailed = false;

  bool get _current =>
      _generation?.isCurrent == true &&
      identical(_lifecycle?.currentAccountGeneration, _generation) &&
      getIt.isRegistered<IAuthRepository>() &&
      identical(getIt<IAuthRepository>(), _auth) &&
      getIt.isRegistered<IStickerRepository>() &&
      identical(getIt<IStickerRepository>(), _repository);

  @override
  void initState() {
    super.initState();
    if (getIt.isRegistered<IAuthRepository>()) {
      final auth = getIt<IAuthRepository>();
      _auth = auth;
      if (auth is IAccountBoundDeletionLifecycle) {
        _lifecycle = auth as IAccountBoundDeletionLifecycle;
        _generation = _lifecycle!.currentAccountGeneration;
      }
      if (auth is IAccountBoundAuthInvalidation) {
        _invalidations = (auth as IAccountBoundAuthInvalidation)
            .accountInvalidationStream
            .listen((_) => _checkAccount());
      }
      if (auth is IAccountBoundSessionChanges) {
        _sessions = (auth as IAccountBoundSessionChanges).accountSessionChanges
            .listen((_) => _checkAccount());
      }
    }
    unawaited(_load());
  }

  void _closeConfirmation() {
    final owned = _confirmation;
    _confirmation = null;
    if (owned == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!owned.mounted) return;
      final route = ModalRoute.of(owned);
      if (route?.isActive == true) Navigator.of(owned).removeRoute(route!);
    });
  }

  void _checkAccount() {
    if (!mounted || _current) return;
    _closeConfirmation();
    setState(() {
      _references = [];
      _loading = false;
      _writing = false;
      _failed = false;
    });
  }

  Future<void> _load() async {
    if (_writing) return;
    if (!_current) {
      _checkAccount();
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final references = await _repository.getPackSubscriptions();
      if (!mounted) return;
      if (!_current) {
        _checkAccount();
        return;
      }
      setState(() {
        _references = List.unmodifiable(references);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (!_current) {
        _checkAccount();
        return;
      }
      setState(() {
        _loading = false;
        _failed = true;
        _saveFailed = false;
      });
    }
  }

  Future<void> _remove(StickerPackSubscription reference) async {
    if (_writing || !_current) return;
    setState(() => _writing = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) {
        _confirmation = dialog;
        final labels = S.of(dialog);
        return AlertDialog(
          scrollable: true,
          title: Text(labels?.stickerUnsubscribe ?? 'Unsubscribe'),
          content: Text(
            '${reference.roomId}${reference.stateKey.isEmpty ? '' : '\n${reference.stateKey}'}',
            textDirection: TextDirection.ltr,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(labels?.commonCancel ?? 'Cancel'),
            ),
            FilledButton(
              key: const ValueKey('sticker_unsubscribe_confirm'),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(labels?.stickerUnsubscribe ?? 'Unsubscribe'),
            ),
          ],
        );
      },
    );
    _confirmation = null;
    if (!mounted) return;
    if (!_current) {
      _checkAccount();
      return;
    }
    if (confirmed != true) {
      setState(() => _writing = false);
      return;
    }
    var success = false;
    try {
      success = await _repository.setPackSubscribed(reference, enabled: false);
    } catch (_) {
      /* Keep the reference available for explicit retry. */
    }
    if (!mounted) return;
    if (!_current) {
      _checkAccount();
      return;
    }
    setState(() {
      _writing = false;
      _failed = !success;
      _saveFailed = !success;
    });
    if (success) await _load();
  }

  @override
  void dispose() {
    unawaited(_invalidations?.cancel());
    unawaited(_sessions?.cancel());
    _closeConfirmation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = S.of(context);
    return PopScope(
      canPop: !_writing,
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: AppBar(
          backgroundColor: context.navBarColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(labels?.stickerSubscriptions ?? 'Sticker subscriptions'),
        ),
        body: !_current
            ? N42EmptyState(
                icon: Icons.lock_outline,
                iconSize: 56,
                title: labels?.stickerImportAccountChanged ?? 'Account changed or session expired. Reopen sticker import.',
              )
            : _loading
            ? const _SubscriptionsSkeleton()
            : RefreshIndicator(
                onRefresh: _load,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (_failed)
                      SliverPadding(
                        padding: mePagePadding,
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            children: [
                              Text(
                                _saveFailed
                                    ? labels?.commonFailedToSave ??
                                          'Failed to save'
                                    : labels?.commonLoadFailed ??
                                          'Failed to load',
                                key: const ValueKey(
                                  'sticker_subscription_error',
                                ),
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.errorTextOf(context),
                                ),
                              ),
                              const SizedBox(height: AppDimensions.spacingS),
                              N42Button.primary(
                                text: labels?.commonRetry ?? 'Retry',
                                onPressed: _writing ? null : _load,
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_references.isEmpty && !_failed)
                      SliverFillRemaining(
                        child: N42EmptyState.noData(
                          title:
                              labels?.stickerSubscriptionsEmpty ??
                              'No sticker subscriptions',
                        ),
                      ),
                    SliverPadding(
                      padding: mePagePadding,
                      sliver: SliverList.builder(
                        itemCount: _references.length,
                        itemBuilder: (context, index) =>
                            _buildReference(context, _references[index]),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildReference(
    BuildContext context,
    StickerPackSubscription reference,
  ) {
    return Container(
      key: ValueKey(reference.packId),
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacing,
        AppDimensions.spacing,
        AppDimensions.spacingS,
      ),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reference.roomId,
            textDirection: TextDirection.ltr,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
          if (reference.stateKey.isNotEmpty)
            Text(
              reference.stateKey,
              textDirection: TextDirection.ltr,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSecondary,
              ),
            ),
          // The confirmation dialog carries the filled button.
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: N42Button.text(
              key: const ValueKey('sticker_unsubscribe_button'),
              text: S.of(context)?.stickerUnsubscribe ?? 'Unsubscribe',
              foregroundColor: AppColors.errorTextOf(context),
              onPressed: _writing ? null : () => _remove(reference),
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading placeholder with the shape of the subscription cards.
class _SubscriptionsSkeleton extends StatelessWidget {
  const _SubscriptionsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: mePagePadding,
      itemCount: 3,
      itemBuilder: (_, _) => Container(
        height: 112,
        margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
        padding: const EdgeInsets.all(AppDimensions.spacing),
        alignment: AlignmentDirectional.topStart,
        decoration: chatCardDecoration(context),
        child: Container(
          width: 200,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.disabledBgOf(context.isDarkMode),
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
        ),
      ),
    );
  }
}
