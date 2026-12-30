import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/utils/room_metadata_utils.dart';
import '../../../domain/entities/space_entity.dart';
import '../../blocs/space/space_bloc.dart';
import '../../blocs/space/space_event.dart';
import '../../blocs/space/space_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';

/// 创建 Space 页面
class SpaceCreatePage extends StatefulWidget {
  const SpaceCreatePage({super.key});

  @override
  State<SpaceCreatePage> createState() => _SpaceCreatePageState();
}

class _SpaceCreatePageState extends State<SpaceCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  SpaceType _type = SpaceType.public;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SpaceBloc, SpaceState>(
      listenWhen: (prev, curr) =>
          curr.operationSuccess != null &&
          prev.operationSuccess != curr.operationSuccess,
      listener: (context, state) {
        if (state.operationSuccess != null) {
          Navigator.pop(context); // 创建成功后返回
        }
      },
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: N42AppBar(
          title: S.of(context)?.spacesCreate ?? 'Create Community',
          showBackButton: true,
          onBackPressed: () => Navigator.pop(context),
        ),
        body: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppDimensions.spacing),
                  children: [
                    // 社区名称
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: _v3InputDecoration(
                        context,
                        label: S.of(context)?.spacesName ?? 'Community Name',
                        hint:
                            S.of(context)?.spacesNameHint ??
                            'e.g. Crypto Traders',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return S.of(context)?.spacesNameRequired ??
                              'Name is required';
                        }
                        return null;
                      },
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppDimensions.spacing),

                    // 描述
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 3,
                      decoration: _v3InputDecoration(
                        context,
                        label:
                            S.of(context)?.spacesDescription ?? 'Description',
                        hint:
                            S.of(context)?.spacesDescriptionHint ??
                            'What is this community about?',
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacing),

                    TextFormField(
                      controller: _tagsCtrl,
                      decoration: _v3InputDecoration(
                        context,
                        label: S.of(context)?.contactTags ?? 'Tags',
                        hint: '#defi #trading #n42',
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),

                    // 类型选择
                    Text(
                      S.of(context)?.spacesType ?? 'Community Type',
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    _TypeSelector(
                      value: _type,
                      onChanged: (t) => setState(() => _type = t),
                    ),
                  ],
                ),
              ),
              CommunityBottomBar(
                child: BlocBuilder<SpaceBloc, SpaceState>(
                  buildWhen: (p, c) => p.isOperating != c.isOperating,
                  builder: (context, state) => N42Button.primary(
                    text: S.of(context)?.spacesCreate ?? 'Create Community',
                    size: N42ButtonSize.large,
                    isLoading: state.isOperating,
                    onPressed: _submit,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<SpaceBloc>().add(
      CreateSpace(
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        type: _type,
        topics: normalizeTopicLabels(_tagsCtrl.text),
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  final SpaceType value;
  final ValueChanged<SpaceType> onChanged;

  const _TypeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _TypeCard(
              selected: value == SpaceType.public,
              icon: Icons.public,
              title: S.of(context)?.spacesPublic ?? 'Public',
              subtitle:
                  S.of(context)?.spacesPublicDesc ??
                  'Anyone can discover and join',
              onTap: () => onChanged(SpaceType.public),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: _TypeCard(
              selected: value == SpaceType.private,
              icon: Icons.lock_outlined,
              title: S.of(context)?.spacesPrivate ?? 'Private',
              subtitle:
                  S.of(context)?.spacesPrivateDesc ??
                  'Only invited members can join',
              onTap: () => onChanged(SpaceType.private),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TypeCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primaryOf(context);
    final iconColor = AppColors.primaryOnTintOf(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(AppDimensions.spacing),
            decoration: chatCardDecoration(
              context,
              color: selected
                  ? Color.alphaBlend(
                      accent.withValues(alpha: 0.08),
                      context.surfaceColor,
                    )
                  : context.surfaceColor,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      icon,
                      color: selected ? iconColor : context.textSecondary,
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: AppDimensions.iconSizeSmall,
                      color: selected ? accent : context.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? iconColor : context.textPrimary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// V4 AppTextField 风格：14pt 圆角 + 中性描边，聚焦时品牌描边。
InputDecoration _v3InputDecoration(
  BuildContext context, {
  required String label,
  required String hint,
}) {
  final radius = BorderRadius.circular(AppDimensions.buttonRadius);
  final side = BorderSide(color: context.dividerColor);
  final focusedSide = BorderSide(color: AppColors.primaryOf(context));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: AppColors.inputBgOf(context.isDarkMode),
    border: OutlineInputBorder(borderRadius: radius, borderSide: side),
    enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: side),
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: focusedSide,
    ),
  );
}
