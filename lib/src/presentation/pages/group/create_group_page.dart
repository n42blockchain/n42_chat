import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'group_member_picker.dart';

/// 创建群聊页面
class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _selectedUserIds = {};
  Uint8List? _avatarBytes;
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      if (mounted) {
        setState(() {
          _avatarBytes = bytes;
        });
      }
    }
  }

  void _toggleSelection(String userId) {
    setState(() {
      if (_selectedUserIds.contains(userId)) {
        _selectedUserIds.remove(userId);
      } else {
        _selectedUserIds.add(userId);
      }
    });
  }

  void _createGroup() {
    if (_isCreating) {
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonEnterGroupName ?? 'Enter group name',
          ),
        ),
      );
      return;
    }

    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.groupSelectAtLeastOne ??
                'Please select at least one member',
          ),
        ),
      );
      return;
    }

    setState(() => _isCreating = true);
    context.read<GroupBloc>().add(
      CreateGroup(
        name: name,
        inviteUserIds: _selectedUserIds.toList(),
        avatar: _avatarBytes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (!_isCreating) {
          return;
        }

        if (state.status == GroupStatus.created) {
          setState(() => _isCreating = false);
          if (state.createdRoomId != null) {
            Navigator.of(context).pop(state.createdRoomId);
          }
        } else if (state.status == GroupStatus.error &&
            state.errorMessage != null) {
          setState(() => _isCreating = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveBlocMessage(context, state.errorMessage!)),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: N42AppBar(
          title: S.of(context)?.commonCreateGroup ?? 'Create Group',
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingM,
                AppDimensions.spacing,
                0,
              ),
              child: Container(
                decoration: chatCardDecoration(context),
                padding: const EdgeInsets.all(AppDimensions.spacingM),
                child: Row(
                  children: [
                    N42TapArea(
                      onTap: _pickAvatar,
                      semanticLabel: S.of(context)?.profileAvatar ?? 'Avatar',
                      customBorder: const CircleBorder(),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.disabledBgOf(
                          context.isDarkMode,
                        ),
                        backgroundImage: _avatarBytes != null
                            ? ResizeImage(
                                MemoryImage(_avatarBytes!),
                                width: (56 * context.devicePixelRatio).round(),
                              )
                            : null,
                        child: _avatarBytes == null
                            ? Icon(
                                Icons.camera_alt_outlined,
                                color: context.textSecondary,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingM),
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hintText:
                              S.of(context)?.commonEnterGroupName ??
                              'Enter group name',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintStyle: AppTextStyles.bodyLarge.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: GroupMemberPicker(
                selectedUserIds: _selectedUserIds,
                onToggle: _toggleSelection,
              ),
            ),
            CommunityBottomBar(
              child: N42Button.primary(
                text:
                    S.of(context)?.groupDone(_selectedUserIds.length) ??
                    'Done(${_selectedUserIds.length})',
                size: N42ButtonSize.large,
                isLoading: _isCreating,
                disabled: _selectedUserIds.isEmpty,
                onPressed: _createGroup,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
