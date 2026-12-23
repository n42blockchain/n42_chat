import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../domain/entities/avatar_decoration_preset.dart';
import '../../../domain/entities/user_entity.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../widgets/common/common_widgets.dart';
import 'avatar_studio_page.dart';
import 'profile_address_manage_page.dart';
import 'profile_invoice_manage_page.dart';
import 'profile_ringtone_select_page.dart';

import 'n42_bean_page.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';

/// 个人资料编辑页面
///
/// 微信风格的个人资料设置页面
class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key});

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

enum _PendingProfileOperation {
  avatar,
  displayName,
  gender,
  region,
  pokeText,
  signature,
  ringtone,
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final ImagePicker _imagePicker = ImagePicker();
  _PendingProfileOperation? _pendingOperation;
  String? _pendingSuccessMessage;
  String? _pendingErrorFallback;

  bool get _isUploading => _pendingOperation == _PendingProfileOperation.avatar;

  @override
  void initState() {
    super.initState();
    // 加载用户资料数据
    context.read<AuthBloc>().add(const LoadUserProfileData());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        debugLog(
          'ProfileEditPage: AuthState changed - status: ${state.status}, pendingOperation: $_pendingOperation',
        );

        if (_pendingOperation == null) {
          return;
        }

        if (state.status == AuthStatus.authenticated) {
          final successMessage = _pendingSuccessMessage;
          setState(() {
            _pendingOperation = null;
            _pendingSuccessMessage = null;
            _pendingErrorFallback = null;
          });
          if (successMessage != null && successMessage.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(successMessage),
                backgroundColor: AppColors.success,
              ),
            );
          }
        } else if (state.status == AuthStatus.error) {
          final errorMessage = state.errorMessage ?? _pendingErrorFallback;
          debugLog('ProfileEditPage: Profile operation failed - $errorMessage');
          setState(() {
            _pendingOperation = null;
            _pendingSuccessMessage = null;
            _pendingErrorFallback = null;
          });
          if (errorMessage != null && errorMessage.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                backgroundColor: AppColors.error,
              ),
            );
          }
        }
      },
      builder: (context, state) {
        final user = state.user;

        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(
            title: S.of(context)?.profilePersonalProfile ?? 'Personal Profile',
            backgroundColor: context.navBarColor,
          ),
          body: ListView(
            children: [
              const SizedBox(height: 10),

              // 基本信息区块
              _buildSection(
                children: [
                  // 头像
                  _buildListTile(
                    title: S.of(context)?.profileAvatar ?? 'Avatar',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isUploading)
                          const SizedBox(
                            width: AppDimensions.spacingL,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          N42Avatar(
                            name: user?.displayName ?? '',
                            imageUrl: user?.avatarUrl,
                            size: 60,
                            isNftAvatar: user?.hasNftAvatar ?? false,
                            decorationPreset:
                                user?.avatarDecorationPreset ??
                                AvatarDecorationPreset.none,
                          ),
                        const SizedBox(width: AppDimensions.spacingS),
                        const Icon(
                          AppIcons.chevron,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                    onTap: _pickAvatar,
                  ),
                  _buildDivider(),

                  _buildListTile(
                    title:
                        S.of(context)?.ui3ProfileAvatarStudio ??
                        'Avatar Studio',
                    value: _avatarStudioLabel(user),
                    onTap: _openAvatarStudio,
                  ),
                  _buildDivider(),

                  // 名字
                  _buildListTile(
                    title: S.of(context)?.profileName ?? 'Name',
                    value:
                        user?.displayName ??
                        (S.of(context)?.commonNotSet ?? 'Not Set'),
                    onTap: () => _editDisplayName(user?.displayName),
                  ),
                  _buildDivider(),

                  // 性别
                  _buildListTile(
                    title: S.of(context)?.profileGender ?? 'Gender',
                    value: _getGenderText(context, user?.gender),
                    onTap: _selectGender,
                  ),
                  _buildDivider(),

                  // 地区
                  _buildListTile(
                    title: S.of(context)?.profileRegion ?? 'Region',
                    value:
                        user?.region ??
                        (S.of(context)?.commonNotSet ?? 'Not Set'),
                    onTap: _selectRegion,
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 账号信息区块
              _buildSection(
                children: [
                  // N42 ID
                  _buildListTile(
                    title: S.of(context)?.profileN42IdTitle ?? 'N42 ID',
                    value: user?.userId ?? '',
                    showArrow: false,
                  ),
                  _buildDivider(),

                  // 我的二维码
                  _buildListTile(
                    title: S.of(context)?.commonMyQrCode ?? 'My QR Code',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code,
                          size: 20,
                          color: context.textSecondary,
                        ),
                        const SizedBox(width: AppDimensions.spacingS),
                        const Icon(
                          AppIcons.chevron,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                    onTap: () => _showMyQRCode(user?.userId ?? ''),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 其他信息区块
              _buildSection(
                children: [
                  // 拍一拍
                  _buildListTile(
                    title: S.of(context)?.profilePoke ?? 'Poke',
                    value: user?.pokeText?.isNotEmpty == true
                        ? user!.pokeText!
                        : (S.of(context)?.commonNotSet ?? 'Not Set'),
                    onTap: () => _editPokeText(user?.pokeText),
                  ),
                  _buildDivider(),

                  // 签名
                  _buildListTile(
                    title: S.of(context)?.profileSignature ?? 'Signature',
                    value:
                        user?.signature ??
                        (S.of(context)?.commonNotSet ?? 'Not Set'),
                    onTap: () => _editSignature(user?.signature),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 更多设置区块
              _buildSection(
                children: [
                  // 来电铃声
                  _buildListTile(
                    title: S.of(context)?.profileRingtone ?? 'Ringtone',
                    value:
                        user?.ringtone ??
                        (S.of(context)?.profileDefaultRingtone ??
                            'Default Ringtone'),
                    onTap: () => _selectRingtone(user?.ringtone),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 地址与发票区块
              _buildSection(
                children: [
                  // 我的地址
                  _buildListTile(
                    title: S.of(context)?.profileMyAddresses ?? 'My Addresses',
                    onTap: _manageAddresses,
                  ),
                  _buildDivider(),

                  // 我的发票抬头
                  _buildListTile(
                    title: S.of(context)?.profileMyInvoices ?? 'My Invoices',
                    onTap: _manageInvoices,
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // N42 Bean区块
              _buildSection(
                children: [
                  _buildListTile(
                    title: S.of(context)?.profileN42Bean ?? 'N42 Bean',
                    onTap: _openN42Bean,
                  ),
                ],
              ),

              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSection({required List<Widget> children}) {
    // Material (not a colored Container) so row InkWells show their ink.
    return Material(
      color: context.surfaceColor,
      child: Column(children: children),
    );
  }

  Widget _buildListTile({
    required String title,
    String? value,
    Widget? trailing,
    VoidCallback? onTap,
    bool showArrow = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: 14,
        ),
        child: Row(
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                height: 1.3,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(width: AppDimensions.spacing),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (trailing != null)
                    trailing
                  else ...[
                    if (value != null)
                      Expanded(
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.3,
                            color: context.textSecondary,
                          ),
                        ),
                      ),
                    if (showArrow) ...[
                      const SizedBox(width: AppDimensions.spacingS),
                      Icon(
                        AppIcons.chevron,
                        color: context.textTertiary,
                        size: 20,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.only(left: AppDimensions.spacing),
      child: Divider(height: 1, color: context.dividerColor),
    );
  }

  String _getGenderText(BuildContext context, String? gender) {
    switch (gender) {
      case 'male':
        return S.of(context)?.profileMale ?? 'Male';
      case 'female':
        return S.of(context)?.profileFemale ?? 'Female';
      default:
        return S.of(context)?.commonNotSet ?? 'Not Set';
    }
  }

  String _avatarStudioLabel(UserEntity? user) {
    final parts = <String>[
      if (user?.hasNftAvatar ?? false) 'NFT',
      if ((user?.avatarDecorationPreset ?? AvatarDecorationPreset.none) !=
          AvatarDecorationPreset.none)
        (user?.avatarDecorationPreset ?? AvatarDecorationPreset.none)
            .displayName,
    ];

    return parts.isEmpty
        ? (S.of(context)?.ui3ProfileCustomize ?? 'Customize')
        : parts.join(' · ');
  }

  void _dispatchProfileOperation({
    required _PendingProfileOperation operation,
    String? successMessage,
    String? errorFallback,
    required void Function(AuthBloc bloc) dispatch,
  }) {
    setState(() {
      _pendingOperation = operation;
      _pendingSuccessMessage = successMessage;
      _pendingErrorFallback = errorFallback;
    });
    dispatch(context.read<AuthBloc>());
  }

  Future<void> _pickAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(S.of(context)?.commonTakePhoto ?? 'Take Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(
                S.of(context)?.profileChooseFromGallery ??
                    'Choose from Gallery',
              ),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(S.of(context)?.commonCancel ?? 'Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      debugLog('ProfileEditPage: Picking image from $source');

      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image == null) {
        debugLog('ProfileEditPage: No image selected');
        return;
      }

      debugLog(
        'ProfileEditPage: Image selected: ${image.path}, name: ${image.name}',
      );

      final bytes = await image.readAsBytes();
      debugLog('ProfileEditPage: Image bytes: ${bytes.length}');

      if (!mounted) return;
      if (bytes.isEmpty) {
        throw Exception(
          S.of(context)?.commonImageDataEmpty ?? 'Image data is empty',
        );
      }

      // 确保文件名有正确的扩展名
      String filename = image.name;
      if (!filename.contains('.')) {
        // iOS 相机可能不带扩展名，添加 .jpg
        filename = '$filename.jpg';
      }

      debugLog('ProfileEditPage: Uploading avatar with filename: $filename');

      _dispatchProfileOperation(
        operation: _PendingProfileOperation.avatar,
        successMessage: S.of(context)?.profileAvatarUpdated ?? 'Avatar updated',
        errorFallback:
            S.of(context)?.profileAvatarUploadFailed ?? 'Avatar upload failed',
        dispatch: (bloc) =>
            bloc.add(UpdateAvatar(avatarBytes: bytes, filename: filename)),
      );
    } catch (e, stackTrace) {
      debugLog('ProfileEditPage: Pick image error: $e');
      debugLog('ProfileEditPage: Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _pendingOperation = null;
          _pendingSuccessMessage = null;
          _pendingErrorFallback = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${S.of(context)?.commonSelectImageFailed ?? 'Failed to select image'}: $e',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<String?> _showProfileTextDialog({
    required String title,
    required String? currentValue,
    required String hintText,
    String? description,
    String? examplePrefix,
    String? exampleFallback,
    int maxLength = 50,
    int maxLines = 1,
    bool hideCounter = false,
    bool outlined = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _ProfileTextInputDialog(
        title: title,
        initialText: currentValue ?? '',
        hintText: hintText,
        description: description,
        examplePrefix: examplePrefix,
        exampleFallback: exampleFallback,
        maxLength: maxLength,
        maxLines: maxLines,
        hideCounter: hideCounter,
        outlined: outlined,
      ),
    );
  }

  Future<void> _editDisplayName(String? currentName) async {
    final result = await _showProfileTextDialog(
      title: S.of(context)?.profileChangeName ?? 'Change Name',
      currentValue: currentName,
      hintText: S.of(context)?.profileEnterNickname ?? 'Enter nickname',
      maxLength: 20,
      hideCounter: true,
    );

    if (result != null && result.isNotEmpty && result != currentName) {
      final nextDisplayName = result;
      if (!mounted) return;
      _dispatchProfileOperation(
        operation: _PendingProfileOperation.displayName,
        errorFallback: S.of(context)?.chatUpdateFailed ?? 'Update failed',
        dispatch: (bloc) => bloc.add(UpdateDisplayName(nextDisplayName)),
      );
    }
  }

  Future<void> _selectGender() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                S.of(context)?.profileMale ?? 'Male',
                textAlign: TextAlign.center,
              ),
              onTap: () => Navigator.pop(context, 'male'),
            ),
            const Divider(height: 1),
            ListTile(
              title: Text(
                S.of(context)?.profileFemale ?? 'Female',
                textAlign: TextAlign.center,
              ),
              onTap: () => Navigator.pop(context, 'female'),
            ),
            const Divider(height: 1),
            ListTile(
              title: Text(
                S.of(context)?.commonCancel ?? 'Cancel',
                textAlign: TextAlign.center,
              ),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (result != null && mounted) {
      final genderText = result == 'male'
          ? (S.of(context)?.profileMale ?? 'Male')
          : (S.of(context)?.profileFemale ?? 'Female');
      _dispatchProfileOperation(
        operation: _PendingProfileOperation.gender,
        successMessage:
            S.of(context)?.profileGenderSetTo(genderText) ??
            'Gender set to: $genderText',
        errorFallback: S.of(context)?.chatUpdateFailed ?? 'Update failed',
        dispatch: (bloc) => bloc.add(UpdateUserProfile(gender: result)),
      );
    }
  }

  Future<void> _selectRegion() async {
    // 世界著名城市 - 按地区分类
    final regions = [
      'North America',
      'Europe',
      'Asia',
      'Oceania',
      'South America',
      'Middle East',
      'Africa',
    ];

    final province = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      S.of(context)?.profileSelectRegion ?? 'Select Region',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(AppIcons.close),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: regions.length,
                itemBuilder: (context, index) => ListTile(
                  title: Text(regions[index]),
                  onTap: () => Navigator.pop(context, regions[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (province != null && mounted) {
      // 选择城市
      final cities = _getCitiesForRegion(province);

      if (cities.isNotEmpty) {
        final city = await showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          builder: (context) => SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacing),
                    child: Text(
                      S.of(context)?.profileSelectCity ?? 'Select City',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: cities.length,
                      itemBuilder: (context, index) => ListTile(
                        title: Text(cities[index]),
                        onTap: () => Navigator.pop(context, cities[index]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        if (city != null && mounted) {
          _dispatchProfileOperation(
            operation: _PendingProfileOperation.region,
            successMessage:
                S.of(context)?.profileRegionSetTo(city) ??
                'Region set to: $city',
            errorFallback: S.of(context)?.chatUpdateFailed ?? 'Update failed',
            dispatch: (bloc) => bloc.add(UpdateUserProfile(region: city)),
          );
        }
      }
    }
  }

  List<String> _getCitiesForRegion(String region) {
    // 世界著名城市数据
    final Map<String, List<String>> cityData = {
      'North America': [
        'New York',
        'Los Angeles',
        'Chicago',
        'San Francisco',
        'Miami',
        'Toronto',
        'Vancouver',
        'Mexico City',
      ],
      'Europe': [
        'London',
        'Paris',
        'Berlin',
        'Rome',
        'Madrid',
        'Amsterdam',
        'Barcelona',
        'Vienna',
        'Prague',
        'Zurich',
      ],
      'Asia': [
        'Tokyo',
        'Singapore',
        'Hong Kong',
        'Seoul',
        'Shanghai',
        'Beijing',
        'Bangkok',
        'Mumbai',
        'Taipei',
        'Osaka',
      ],
      'Oceania': ['Sydney', 'Melbourne', 'Auckland', 'Brisbane', 'Perth'],
      'South America': [
        'São Paulo',
        'Rio de Janeiro',
        'Buenos Aires',
        'Lima',
        'Bogotá',
        'Santiago',
      ],
      'Middle East': [
        'Dubai',
        'Abu Dhabi',
        'Tel Aviv',
        'Istanbul',
        'Doha',
        'Riyadh',
      ],
      'Africa': [
        'Cape Town',
        'Cairo',
        'Johannesburg',
        'Nairobi',
        'Casablanca',
        'Lagos',
      ],
    };
    return cityData[region] ?? [];
  }

  Future<void> _editPokeText(String? currentPokeText) async {
    final result = await _showProfileTextDialog(
      title: S.of(context)?.profileSetPoke ?? 'Set Poke',
      currentValue: currentPokeText,
      hintText:
          S.of(context)?.profileEnterPokeSuffixHint ??
          'Enter poke suffix, e.g.: on the shoulder',
      description: S.of(context)?.profileFriendPokedMe ?? 'Friend poked me',
      examplePrefix:
          '${S.of(context)?.profileExample ?? 'Example'}: '
          '${S.of(context)?.profileFriendPokedMe ?? 'Friend poked me'}',
      exampleFallback:
          S.of(context)?.profileOnTheShoulder ?? ' on the shoulder',
      outlined: true,
    );

    if (result != null && mounted) {
      _dispatchProfileOperation(
        operation: _PendingProfileOperation.pokeText,
        successMessage: result.isEmpty
            ? (S.of(context)?.profilePokeCleared ?? 'Poke cleared')
            : (S.of(context)?.profilePokeSetTo(result) ??
                  'Poke set to: poked me$result'),
        errorFallback: S.of(context)?.chatUpdateFailed ?? 'Update failed',
        dispatch: (bloc) => bloc.add(UpdateUserProfile(pokeText: result)),
      );
    }
  }

  Future<void> _editSignature(String? currentSignature) async {
    final result = await _showProfileTextDialog(
      title: S.of(context)?.profileEditSignature ?? 'Edit Signature',
      currentValue: currentSignature,
      hintText:
          S.of(context)?.profileIntroduceYourself ??
          'A sentence to introduce yourself',
      maxLines: 3,
    );

    if (result != null && result != currentSignature && mounted) {
      _dispatchProfileOperation(
        operation: _PendingProfileOperation.signature,
        successMessage: result.isEmpty
            ? (S.of(context)?.profileSignatureCleared ?? 'Signature cleared')
            : (S.of(context)?.profileSignatureUpdated ?? 'Signature updated'),
        errorFallback: S.of(context)?.chatUpdateFailed ?? 'Update failed',
        dispatch: (bloc) => bloc.add(UpdateUserProfile(signature: result)),
      );
    }
  }

  Future<void> _showMyQRCode(String userId) async {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingXL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                S.of(context)?.commonMyQrCode ?? 'My QR Code',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingL),
              // QR code 内层始终白底——保证扫码识别（深色模式同样）。
              Container(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: QrImageView(
                  data: 'n42chat://user/$userId',
                  version: QrVersions.auto,
                  size: 200,
                ),
              ),
              const SizedBox(height: AppDimensions.spacing),
              Text(
                userId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.3,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingS),
              Text(
                S.of(context)?.profileScanToAddFriend ??
                    'Scan the QR code above to add me as a friend',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectRingtone(String? currentRingtone) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (context) => RingtoneSelectPage(
          currentRingtone:
              currentRingtone ??
              (S.of(context)?.profileDefaultRingtone ?? 'Default Ringtone'),
        ),
      ),
    );

    if (result != null && result != currentRingtone && mounted) {
      _dispatchProfileOperation(
        operation: _PendingProfileOperation.ringtone,
        successMessage:
            S.of(context)?.profileRingtoneSetTo(result) ??
            'Ringtone set to: $result',
        errorFallback: S.of(context)?.chatUpdateFailed ?? 'Update failed',
        dispatch: (bloc) => bloc.add(UpdateUserProfile(ringtone: result)),
      );
    }
  }

  Future<void> _openAvatarStudio() async {
    final authBloc = context.read<AuthBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: authBloc,
          child: const AvatarStudioPage(),
        ),
      ),
    );
  }

  Future<void> _manageAddresses() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const AddressManagePage()),
    );
  }

  Future<void> _manageInvoices() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const InvoiceManagePage()),
    );
  }

  Future<void> _openN42Bean() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const N42BeanPage()));
  }
}

/// 个人资料文本输入弹窗。
///
/// TextEditingController 由弹窗自身 State 持有并在 dispose 时释放，
/// 避免 showDialog 返回后、退出动画尚未结束时就释放 controller 导致
/// TextField 重建时抛 "A TextEditingController was used after being disposed"
/// 并连锁触发 InheritedElement 依赖断言失败。
class _ProfileTextInputDialog extends StatefulWidget {
  const _ProfileTextInputDialog({
    required this.title,
    required this.initialText,
    required this.hintText,
    this.description,
    this.examplePrefix,
    this.exampleFallback,
    this.maxLength = 50,
    this.maxLines = 1,
    this.hideCounter = false,
    this.outlined = false,
  });

  final String title;
  final String initialText;
  final String hintText;
  final String? description;
  final String? examplePrefix;
  final String? exampleFallback;
  final int maxLength;
  final int maxLines;
  final bool hideCounter;
  final bool outlined;

  @override
  State<_ProfileTextInputDialog> createState() =>
      _ProfileTextInputDialogState();
}

class _ProfileTextInputDialogState extends State<_ProfileTextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.description != null) ...[
              Text(
                widget.description!,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingS),
            ],
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: widget.maxLength,
              maxLines: widget.maxLines,
              decoration: InputDecoration(
                hintText: widget.hintText,
                border: widget.outlined ? const OutlineInputBorder() : null,
                counterText: widget.hideCounter ? '' : null,
                contentPadding: widget.outlined
                    ? const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingM,
                        vertical: 10,
                      )
                    : null,
              ),
            ),
            if (widget.examplePrefix != null) ...[
              const SizedBox(height: AppDimensions.spacingS),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) => Text(
                  '${widget.examplePrefix}'
                  '${value.text.isEmpty ? (widget.exampleFallback ?? '') : value.text}',
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(S.of(context)?.commonConfirm ?? 'Confirm'),
        ),
      ],
    );
  }
}

/// 地址管理页面
