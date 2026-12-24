import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/subscription_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/subscription_entity.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../widgets/common/chat_filter_chip.dart';
import '../../widgets/common/dialog_controller_scope.dart';
import '../../widgets/common/n42_button.dart';
import '../../widgets/common/n42_empty_state.dart';

/// 订阅页：我的订阅 + 可用计划 + 创建计划
class SubscriptionPage extends StatefulWidget {
  /// 限定某创作者（房间/用户）；为空显示全部计划
  final String? creatorId;
  final String? creatorName;

  const SubscriptionPage({super.key, this.creatorId, this.creatorName});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  final SubscriptionService _service = getIt<SubscriptionService>();
  List<UserSubscription> _mySubs = const [];
  List<SubscriptionPlan> _plans = const [];
  bool _loading = true;

  /// Plan or subscription id whose request is in flight; blocks repeat taps.
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final subs = await _service.getMySubscriptions();
    final plans = await _service.getPlans(creatorId: widget.creatorId);
    if (!mounted) return;
    setState(() {
      _mySubs = subs;
      _plans = plans;
      _loading = false;
    });
  }

  Future<void> _subscribe(SubscriptionPlan plan) async {
    if (_busyId != null) return;
    setState(() => _busyId = plan.id);
    try {
      await _service.subscribe(plan);
      await _load();
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.of(context)?.ui3SubscribedTo(plan.name) ??
              'Subscribed to ${plan.name}',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.primaryFillOf(context),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _cancel(UserSubscription sub) async {
    if (_busyId != null) return;
    final l10n = S.of(context);
    final confirmed = await context.showConfirmDialog(
      title: l10n?.ui3CancelSubscriptionTitle ?? 'Cancel subscription?',
      content:
          l10n?.ui3CancelSubscriptionConfirm(sub.plan.name) ??
          'Your subscription to ${sub.plan.name} stays active until it '
              'expires and will not renew.',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyId = sub.id);
    try {
      await _service.cancel(sub.id);
      await _load();
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _toggleAutoRenew(UserSubscription sub) async {
    if (_busyId != null) return;
    setState(() => _busyId = sub.id);
    try {
      await _service.toggleAutoRenew(sub.id);
      await _load();
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        title: Text(
          widget.creatorName == null
              ? (l10n?.ui3ProfileSubscriptions ?? 'Subscriptions')
              : (l10n?.ui3CreatorPlans(widget.creatorName!) ??
                    '${widget.creatorName} · Plans'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 17,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: context.navBarColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            AppIcons.back,
            color: context.textPrimary,
            size: AppDimensions.iconSizeSmall,
          ),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          AppDimensions.screenPaddingH,
          AppDimensions.spacingS,
          AppDimensions.screenPaddingH,
          AppDimensions.spacingM,
        ),
        child: N42Button.primary(
          text: l10n?.ui3NewPlan ?? 'New plan',
          icon: Icons.add,
          onPressed: _createPlan,
        ),
      ),
      body: _loading
          ? const N42Loading()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screenPaddingH,
                  AppDimensions.spacingM,
                  AppDimensions.screenPaddingH,
                  AppDimensions.spacingL,
                ),
                children: [
                  if (_mySubs.isNotEmpty) ...[
                    _sectionTitle(
                      l10n?.ui3MySubscriptions ?? 'My subscriptions',
                    ),
                    ..._mySubs.map(_buildMySubCard),
                    const SizedBox(height: AppDimensions.spacingL),
                  ],
                  _sectionTitle(l10n?.ui3AvailablePlans ?? 'Available plans'),
                  if (_plans.isEmpty)
                    _emptyPlans()
                  else
                    ..._plans.map(_buildPlanCard),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(
      bottom: AppDimensions.spacingS,
      top: AppDimensions.spacingXS,
    ),
    child: Text(
      t,
      style: TextStyle(
        color: context.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _emptyPlans() => N42EmptyState(
    icon: Icons.card_membership_outlined,
    iconSize: 64,
    iconColor: context.textTertiary,
    title:
        S.of(context)?.ui3NoPlansYet ??
        'No plans yet · tap “New plan” to create one',
  );

  Widget _buildMySubCard(UserSubscription sub) {
    final l10n = S.of(context);
    final active = sub.isActive;
    final busy = _busyId != null;
    final statusColor = active
        ? AppColors.success
        : (sub.status == SubscriptionStatus.cancelled
              ? AppColors.warning
              : context.textTertiary);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: chatCardDecoration(context),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sub.plan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingS,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                      child: Text(
                        active
                            ? (l10n?.ui3DaysLeft(sub.daysLeft) ??
                                  '${sub.daysLeft}d left')
                            : sub.status == SubscriptionStatus.cancelled
                            ? (l10n?.ui3SubscriptionCancelled ?? 'Cancelled')
                            : (l10n?.commonExpired ?? 'Expired'),
                        style: TextStyle(
                          // Text-safe shade on the 12% tint (raw green/orange/
                          // grey measured 1.7-2.2:1).
                          color: ChatContrast.onTint(
                            statusColor,
                            [context.surfaceColor],
                            dark: context.isDarkMode,
                            alpha: 0.12,
                          ),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  '${sub.plan.creatorName} · ${sub.plan.priceLabel}',
                  style: TextStyle(color: context.textSecondary, fontSize: 12),
                ),
                if (active) ...[
                  const SizedBox(height: AppDimensions.spacingXS),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      N42Button.text(
                        text: sub.autoRenew
                            ? (l10n?.ui3AutoRenewOn ?? 'Auto-renew: on')
                            : (l10n?.ui3AutoRenewOff ?? 'Auto-renew: off'),
                        size: N42ButtonSize.small,
                        onPressed: busy ? null : () => _toggleAutoRenew(sub),
                      ),
                      N42Button.text(
                        text: l10n?.commonCancel ?? 'Cancel',
                        size: N42ButtonSize.small,
                        // errorFill keeps 4.5:1 on light surfaces.
                        foregroundColor: context.isDarkMode
                            ? AppColors.error
                            : AppColors.errorFill,
                        onPressed: busy ? null : () => _cancel(sub),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard(SubscriptionPlan plan) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: chatCardDecoration(context),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                if (plan.description != null &&
                    plan.description!.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.spacingXS),
                  Text(
                    plan.description!,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: AppDimensions.spacingS),
                ...plan.benefits.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDimensions.spacingXS,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 15,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: AppDimensions.spacingXS + 2),
                        Expanded(
                          child: Text(
                            b,
                            style: TextStyle(
                              color: context.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingS),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        plan.priceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryOf(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                    SizedBox(
                      width: 104,
                      // Disabled while any request is in flight (no double pay).
                      child: N42Button.primary(
                        text: S.of(context)?.ui3Subscribe ?? 'Subscribe',
                        size: N42ButtonSize.small,
                        isLoading: _busyId == plan.id,
                        disabled: _busyId != null,
                        onPressed: () => _subscribe(plan),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================
  // 创建计划
  // ============================================

  InputDecoration _planFieldDecoration(
    BuildContext context,
    String label, {
    String? errorText,
  }) {
    // The host theme supplies an enabledBorder; override every border state
    // so the V3 form card has no inner outlines.
    const noBorder = InputBorder.none;
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      errorStyle: TextStyle(
        color: AppColors.errorTextOf(context),
        fontSize: 12,
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingM,
      ),
      border: noBorder,
      enabledBorder: noBorder,
      focusedBorder: noBorder,
      disabledBorder: noBorder,
      errorBorder: noBorder,
      focusedErrorBorder: noBorder,
    );
  }

  Future<void> _createPlan() async {
    final nameC = TextEditingController();
    final priceC = TextEditingController();
    final descC = TextEditingController();
    final benefitsC = TextEditingController();
    var period = SubscriptionPeriod.monthly;
    String? error;
    final l10n = S.of(context);

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => DialogControllerScope(
        // Keep controllers alive until the dialog route is fully disposed:
        // showDialog completes at pop start while the exit animation (and
        // TextField rebuilds) are still running.
        controllers: [nameC, priceC, descC, benefitsC],
        child: StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            backgroundColor: ctx.surfaceColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
            ),
            title: Text(
              l10n?.ui3NewPlan ?? 'New plan',
              style: TextStyle(
                color: ctx.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // V3 form card: no inner outlines, just thin dividers.
                  Container(
                    decoration: chatCardDecoration(ctx),
                    child: Column(
                      children: [
                        TextField(
                          controller: nameC,
                          decoration: _planFieldDecoration(
                            ctx,
                            l10n?.profileName ?? 'Name',
                            errorText: error,
                          ),
                          onChanged: (_) {
                            if (error != null) setLocal(() => error = null);
                          },
                        ),
                        Divider(
                          height: 1,
                          color: ctx.dividerThin,
                          indent: AppDimensions.spacing,
                          endIndent: AppDimensions.spacing,
                        ),
                        TextField(
                          controller: priceC,
                          keyboardType: TextInputType.number,
                          decoration: _planFieldDecoration(
                            ctx,
                            l10n?.ui3PlanPriceLabel ?? 'Price (e.g. 9.9 USDT)',
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: ctx.dividerThin,
                          indent: AppDimensions.spacing,
                          endIndent: AppDimensions.spacing,
                        ),
                        TextField(
                          controller: descC,
                          decoration: _planFieldDecoration(
                            ctx,
                            l10n?.ui3PlanDescriptionLabel ??
                                'Description (optional)',
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: ctx.dividerThin,
                          indent: AppDimensions.spacing,
                          endIndent: AppDimensions.spacing,
                        ),
                        TextField(
                          controller: benefitsC,
                          decoration: _planFieldDecoration(
                            ctx,
                            l10n?.ui3PlanBenefitsLabel ??
                                'Benefits (comma separated)',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  // Wrap (not Row): the chips no longer overflow at 320pt
                  // width or 130% text size.
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppDimensions.spacingS,
                    children: [
                      Text(
                        l10n?.ui3PlanPeriod ?? 'Period:',
                        style: TextStyle(color: ctx.textSecondary),
                      ),
                      ChatFilterChip(
                        label: l10n?.ui3Monthly ?? 'Monthly',
                        selected: period == SubscriptionPeriod.monthly,
                        onSelected: (_) =>
                            setLocal(() => period = SubscriptionPeriod.monthly),
                      ),
                      ChatFilterChip(
                        label: l10n?.ui3Yearly ?? 'Yearly',
                        selected: period == SubscriptionPeriod.yearly,
                        onSelected: (_) =>
                            setLocal(() => period = SubscriptionPeriod.yearly),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  l10n?.commonCancel ?? 'Cancel',
                  style: TextStyle(color: ctx.textSecondary),
                ),
              ),
              TextButton(
                onPressed: () {
                  if (nameC.text.trim().isEmpty) {
                    setLocal(
                      () => error =
                          l10n?.spacesNameRequired ?? 'Name is required',
                    );
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                child: Text(
                  l10n?.ui3Create ?? 'Create',
                  style: TextStyle(
                    color: AppColors.primaryOnTintOf(ctx),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (created == true && mounted) {
      final price = priceC.text.trim();
      final plan = SubscriptionPlan(
        id: 'plan_${DateTime.now().microsecondsSinceEpoch}',
        name: nameC.text.trim(),
        description: descC.text.trim().isEmpty ? null : descC.text.trim(),
        // Blank price means a free plan (matches SubscriptionPlan.fromJson).
        price: price.isEmpty ? '0' : price,
        period: period,
        creatorId: widget.creatorId ?? 'me',
        creatorName: widget.creatorName ?? 'Me',
        benefits: benefitsC.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      );
      await _service.upsertPlan(plan);
      await _load();
    }
  }
}
