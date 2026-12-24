import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../widgets/common/dialog_controller_scope.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../../widgets/common/n42_button.dart';

/// Status setting page, following the Me V3 card / icon-box template.
class StatusPage extends StatefulWidget {
  final String? currentStatus;

  const StatusPage({super.key, this.currentStatus});

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  List<StatusCategory> _getCategories(BuildContext context) {
    final s = S.of(context);
    return [
      StatusCategory(
        title: s?.profileMoodAndThoughts ?? 'Mood & Thoughts',
        items: [
          StatusItem(
            icon: Icons.sentiment_very_satisfied,
            text: s?.profileStatusHappy ?? 'Happy',
          ),
          StatusItem(
            icon: Icons.sentiment_dissatisfied,
            text: s?.profileStatusCracked ?? 'Shattered',
          ),
          StatusItem(
            icon: Icons.auto_awesome,
            text: s?.profileStatusLucky ?? 'Lucky',
          ),
          StatusItem(
            icon: Icons.wb_sunny_outlined,
            text: s?.profileStatusSunny ?? 'Sunny',
          ),
          StatusItem(
            icon: Icons.airline_seat_recline_normal,
            text: s?.profileStatusTired ?? 'Tired',
          ),
          StatusItem(
            icon: Icons.psychology_outlined,
            text: s?.profileStatusDaydream ?? 'Daydream',
          ),
          StatusItem(
            icon: Icons.flash_on,
            text: s?.profileStatusRushing ?? 'Rushing',
          ),
          StatusItem(icon: Icons.mood_bad, text: 'emo'),
          StatusItem(
            icon: Icons.cloud_outlined,
            text: s?.profileStatusOverthinking ?? 'Overthinking',
          ),
          StatusItem(
            icon: Icons.celebration,
            text: s?.profileStatusEnergized ?? 'Energized',
          ),
          StatusItem(icon: Icons.smart_toy_outlined, text: 'bot'),
        ],
      ),
      StatusCategory(
        title: s?.profileWorkAndStudy ?? 'Work & Study',
        items: [
          StatusItem(
            icon: Icons.construction,
            text: s?.profileStatusWorking ?? 'Working',
          ),
          StatusItem(
            icon: Icons.menu_book,
            text: s?.profileStatusStudying ?? 'Studying',
          ),
          StatusItem(
            icon: Icons.work_outline,
            text: s?.profileStatusBusy ?? 'Busy',
          ),
          StatusItem(
            icon: Icons.catching_pokemon,
            text: s?.profileStatusSlacking ?? 'Slacking',
          ),
          StatusItem(
            icon: Icons.flight_takeoff,
            text: s?.profileStatusTraveling ?? 'Traveling',
          ),
          StatusItem(
            icon: Icons.directions_run,
            text: s?.profileStatusGoingHome ?? 'Going Home',
          ),
          StatusItem(
            icon: Icons.do_not_disturb_on_outlined,
            text: s?.profileStatusDnd ?? 'Do Not Disturb',
          ),
        ],
      ),
      StatusCategory(
        title: s?.profileActivities ?? 'Activities',
        items: [
          StatusItem(
            icon: Icons.surfing,
            text: s?.profileStatusHanging ?? 'Hanging Out',
          ),
          StatusItem(
            icon: Icons.check_circle_outline,
            text: s?.profileStatusCheckIn ?? 'Check In',
          ),
          StatusItem(
            icon: Icons.fitness_center,
            text: s?.profileStatusExercising ?? 'Exercising',
          ),
          StatusItem(
            icon: Icons.coffee_outlined,
            text: s?.profileStatusCoffee ?? 'Coffee',
          ),
          StatusItem(
            icon: Icons.local_cafe_outlined,
            text: s?.profileStatusBubbleTea ?? 'Bubble Tea',
          ),
          StatusItem(
            icon: Icons.rice_bowl,
            text: s?.profileStatusEating ?? 'Eating',
          ),
          StatusItem(
            icon: Icons.child_friendly,
            text: s?.profileStatusParenting ?? 'Parenting',
          ),
          StatusItem(
            icon: Icons.public,
            text: s?.profileStatusSavingWorld ?? 'Saving World',
          ),
          StatusItem(
            icon: Icons.camera_alt_outlined,
            text: s?.profileStatusSelfie ?? 'Selfie',
          ),
        ],
      ),
      StatusCategory(
        title: s?.profileRest ?? 'Rest',
        items: [
          StatusItem(
            icon: Icons.self_improvement,
            text: s?.profileStatusRetreat ?? 'Retreat',
          ),
          StatusItem(
            icon: Icons.home_outlined,
            text: s?.profileStatusHome ?? 'Home',
          ),
          StatusItem(
            icon: Icons.bedtime_outlined,
            text: s?.profileStatusSleeping ?? 'Sleeping',
          ),
          StatusItem(
            icon: Icons.pets,
            text: s?.profileStatusCatLover ?? 'Cat Lover',
          ),
          StatusItem(
            icon: Icons.pets_outlined,
            text: s?.profileStatusDogWalking ?? 'Walking Dog',
          ),
          StatusItem(
            icon: Icons.sports_esports,
            text: s?.profileStatusGaming ?? 'Gaming',
          ),
          StatusItem(
            icon: Icons.headphones,
            text: s?.profileStatusListening ?? 'Listening',
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final categories = _getCategories(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.profileSetStatus ?? 'Set Status',
        leading: IconButton(
          icon: Icon(
            AppIcons.close,
            color: context.textPrimary,
            size: AppDimensions.iconSizeSmall,
          ),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          splashRadius: 22,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: mePagePadding,
          children: [
            _buildSubtitle(context),
            const SizedBox(height: AppDimensions.spacingM),
            _buildCustomInput(context),
            const SizedBox(height: AppDimensions.spacingM),
            for (final category in categories) ...[
              meSectionTitle(context, category.title),
              const SizedBox(height: AppDimensions.spacingS),
              _buildCategory(context, category),
              const SizedBox(height: AppDimensions.spacingM),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSubtitle(BuildContext context) {
    return Text(
      S.of(context)?.profileVisibleToFriends24h ??
          'Visible to friends for 24 hours',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 13, height: 1.3, color: context.textSecondary),
    );
  }

  Widget _buildCustomInput(BuildContext context) {
    return meGroupCard(
      context,
      children: [
        meMenuItem(
          context,
          icon: Icons.edit_outlined,
          title: S.of(context)?.profileWriteStatus ?? 'Write Status',
          onTap: _showCustomStatusDialog,
        ),
      ],
    );
  }

  Widget _buildCategory(BuildContext context, StatusCategory category) {
    const columns = 5;
    return meGroupCard(
      context,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingS,
            vertical: AppDimensions.spacingM,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / columns;
              return Wrap(
                spacing: 0,
                runSpacing: AppDimensions.spacingS,
                children: category.items
                    .map(
                      (item) => SizedBox(
                        width: itemWidth,
                        child: _buildStatusItem(context, item),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatusItem(BuildContext context, StatusItem item) {
    final isSelected = widget.currentStatus == item.text;
    final primary = AppColors.primaryOf(context);
    final fill = AppColors.primaryFillOf(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pop(context, item.text),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              isSelected
                  ? Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusL,
                        ),
                      ),
                      child: Icon(item.icon, color: Colors.white, size: 20),
                    )
                  : meIconBox(context, item.icon),
              const SizedBox(height: 6),
              Text(
                item.text,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? primary : context.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCustomStatusDialog() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => DialogControllerScope(
        controllers: [controller],
        child: AlertDialog(
          backgroundColor: dialogContext.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
          ),
          title: Text(S.of(context)?.profileWriteStatus ?? 'Write Status'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 20,
            decoration: InputDecoration(
              hintText:
                  S.of(context)?.profileEnterYourStatus ??
                  'Enter your status...',
              border: InputBorder.none,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
            ),
            N42Button.primary(
              expanded: false,
              size: N42ButtonSize.small,
              text: S.of(context)?.profileOk ?? 'OK',
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) return;
                Navigator.pop(dialogContext);
                Navigator.pop(context, value);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Status category
class StatusCategory {
  final String title;
  final List<StatusItem> items;

  StatusCategory({required this.title, required this.items});
}

/// Status item
class StatusItem {
  final IconData icon;
  final String text;

  StatusItem({required this.icon, required this.text});
}
