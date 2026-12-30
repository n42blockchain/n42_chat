import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/settings/settings_hub_widgets.dart';

/// 修改密码页面
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _changePassword() {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isSubmitting = true;
      });
      context.read<AuthBloc>().add(
        AuthChangePasswordRequested(
          oldPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          _isSubmitting &&
          (previous.changePasswordStatus != current.changePasswordStatus ||
              previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (state.changePasswordStatus == ChangePasswordStatus.success) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                S.of(context)?.settingsPasswordChanged ?? 'Password changed successfully. Please login with your new password.',
              ),
              // Darkened green so the white label reaches 4.5:1.
              backgroundColor: ChatContrast.fillForWhiteText(AppColors.success),
            ),
          );
          // 修改成功后会自动登出，返回登录页
          Navigator.of(context).popUntil((route) => route.isFirst);
        } else if (state.changePasswordStatus == ChangePasswordStatus.failed) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage != null
                    ? resolveBlocMessage(context, state.errorMessage!)
                    : (S.of(context)?.settingsChangePasswordFailed ??
                          'Change password failed'),
              ),
              backgroundColor: AppColors.errorFill,
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = _isSubmitting;

        return Form(
          key: _formKey,
          child: SettingsFormPage(
            title: S.of(context)?.settingsChangePassword ?? 'Change Password',
            action: N42Button.primary(
              text: S.of(context)?.commonConfirm ?? 'Confirm',
              isLoading: isLoading,
              onPressed: _changePassword,
            ),
            children: [
              _buildInfoCard(),
              const SizedBox(height: AppDimensions.spacingXL),
              _buildCurrentPasswordField(),
              _buildNewPasswordField(),
              _buildConfirmPasswordField(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard() {
    final l10n = S.of(context);
    return SettingsNoteCard(
      icon: Icons.info_outline,
      text:
          '${l10n?.settingsChangePasswordInfo ?? 'After changing password, you will be logged out and need to login with the new password.'}\n'
          '${l10n?.settingsSecurityNote ?? 'For security, you will need to re-login on all devices after changing password.'}',
    );
  }

  Widget _buildCurrentPasswordField() {
    final l10n = S.of(context);
    return SettingsTextField(
      label: l10n?.settingsCurrentPassword ?? 'Current Password',
      hint: l10n?.settingsEnterCurrentPassword ?? 'Enter current password',
      icon: Icons.lock_outline,
      controller: _currentPasswordController,
      obscureText: _obscureCurrentPassword,
      onToggleObscure: () =>
          setState(() => _obscureCurrentPassword = !_obscureCurrentPassword),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return S.of(context)?.settingsEnterCurrentPassword ??
              'Please enter current password';
        }
        return null;
      },
    );
  }

  Widget _buildNewPasswordField() {
    final l10n = S.of(context);
    return SettingsTextField(
      label: l10n?.commonNewPassword ?? 'New Password',
      helper:
          l10n?.commonPasswordMinLength ??
          'Password must be at least 8 characters',
      hint: l10n?.settingsEnterNewPassword ?? 'Enter new password',
      icon: Icons.lock_outline,
      controller: _newPasswordController,
      obscureText: _obscureNewPassword,
      onToggleObscure: () =>
          setState(() => _obscureNewPassword = !_obscureNewPassword),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return S.of(context)?.settingsEnterNewPassword ??
              'Please enter new password';
        }
        if (value.length < 8) {
          return S.of(context)?.commonPasswordMinLength ??
              'Password must be at least 8 characters';
        }
        if (value == _currentPasswordController.text) {
          return S.of(context)?.settingsNewPasswordMustBeDifferent ??
              'New password must be different from current password';
        }
        return null;
      },
    );
  }

  Widget _buildConfirmPasswordField() {
    final l10n = S.of(context);
    return SettingsTextField(
      label: l10n?.commonConfirmNewPassword ?? 'Confirm New Password',
      hint: l10n?.commonReenterPassword ?? 'Re-enter password',
      icon: Icons.lock_outline,
      controller: _confirmPasswordController,
      obscureText: _obscureConfirmPassword,
      onToggleObscure: () =>
          setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _changePassword(),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return S.of(context)?.commonReenterPassword ??
              'Please re-enter password';
        }
        if (value != _newPasswordController.text) {
          return S.of(context)?.commonPasswordsDoNotMatch ??
              'Passwords do not match';
        }
        return null;
      },
    );
  }
}
