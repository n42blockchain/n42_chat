import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

/// N42豆页面（类似微信豆）
class N42BeanPage extends StatefulWidget {
  const N42BeanPage({super.key});

  @override
  State<N42BeanPage> createState() => _N42BeanPageState();
}

class _N42BeanPageState extends State<N42BeanPage> {
  final int _beanCount = 0; // N42豆数量

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final features = [
      s?.profileN42BeanFeature1 ?? 'Exclusive member stickers and themes',
      s?.profileN42BeanFeature2 ?? 'Chat bubble customization',
      s?.profileN42BeanFeature3 ?? 'Red packet cover customization',
      s?.profileN42BeanFeature4 ?? 'Exclusive nickname badge',
      s?.profileN42BeanFeature5 ?? 'Group chat privileges',
      s?.profileN42BeanFeature6 ?? 'Cloud storage expansion',
      s?.profileN42BeanFeature7 ?? 'Video call beauty filters',
      s?.profileN42BeanFeature8 ?? 'Moments background customization',
      s?.profileN42BeanFeature9 ?? 'VIP customer service priority',
    ];
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: s?.profileN42BeanTitle ?? 'N42 Bean',
        actions: [
          IconButton(
            icon: Icon(
              Icons.receipt_long_outlined,
              color: AppColors.primaryOf(context),
            ),
            tooltip: s?.profileN42BeanDetails ?? 'N42 Bean Details',
            onPressed: _showBeanDetail,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppDimensions.spacing),
        child: N42Button.primary(
          text: s?.profileGotIt ?? 'Got it',
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: mePagePadding,
        children: [
          const SizedBox(height: AppDimensions.spacing),
          Center(
            child: Container(
              width: AppDimensions.avatarSizeProfile,
              height: AppDimensions.avatarSizeProfile,
              decoration: chatCircleDecoration(context),
              child: Icon(
                Icons.eco_outlined,
                color: AppColors.primaryOf(context),
                size: AppDimensions.spacingXXL,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spacing),
          Text(
            _beanCount > 0
                ? '$_beanCount'
                : (s?.profileNoN42Bean ?? 'No N42 Bean'),
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineLarge.copyWith(
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXL),
          Text(
            s?.profileN42BeanDescription ?? 'N42 Bean is a token used to redeem virtual items and services in N42. Currently available for:',
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          meGroupCard(
            context,
            children: [
              const SizedBox(height: AppDimensions.spacingS),
              for (final feature in features) _buildFeatureItem(feature),
              const SizedBox(height: AppDimensions.spacingS),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_rounded,
            color: AppColors.primaryOf(context),
            size: AppDimensions.iconSizeSmall,
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodyLarge.copyWith(
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBeanDetail() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: N42EmptyState(
          icon: Icons.receipt_long_outlined,
          iconSize: 64,
          title:
              S.of(context)?.profileNoN42BeanRecords ?? 'No N42 Bean records',
        ),
      ),
    );
  }
}
