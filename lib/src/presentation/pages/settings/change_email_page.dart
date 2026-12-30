import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/settings/settings_hub_widgets.dart';

/// 修改邮箱页面
class ChangeEmailPage extends StatefulWidget {
  const ChangeEmailPage({super.key});

  @override
  State<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends State<ChangeEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  bool _obscurePassword = true;
  bool _requiresCode = true;
  int _currentStep = 0; // 0: 输入密码和邮箱, 1: 输入验证码
  int _countdown = 0;
  Timer? _countdownTimer;
  _ChangeEmailAction? _pendingAction;

  @override
  void initState() {
    super.initState();
    // 获取当前绑定的邮箱
    context.read<AuthBloc>().add(const AuthGetBoundEmailRequested());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    if (!mounted) {
      return;
    }
    setState(() {
      _countdown = 60;
    });
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 0) {
        setState(() {
          _countdown--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _requestCode() {
    if (_pendingAction != null) return;
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _pendingAction = _ChangeEmailAction.requestCode;
      });
      context.read<AuthBloc>().add(
        AuthRequestChangeEmailRequested(
          password: _passwordController.text,
          newEmail: _emailController.text.trim(),
        ),
      );
    }
  }

  void _confirmChange() {
    if (_pendingAction != null) return;
    if (_requiresCode && _codeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.commonEnterVerificationCode ??
                  'Please enter verification code',
            ),
            backgroundColor: AppColors.errorFill,
          ),
        );
      return;
    }

    setState(() {
      _pendingAction = _ChangeEmailAction.confirmChange;
    });
    context.read<AuthBloc>().add(
      AuthConfirmChangeEmailRequested(
        newEmail: _emailController.text.trim(),
        code: _requiresCode ? _codeController.text : '',
        password: _passwordController.text,
      ),
    );
  }

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return S.of(context)?.commonEnterEmailAddress ??
          'Please enter email address';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return S.of(context)?.commonInvalidEmailFormat ?? 'Invalid email format';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          _pendingAction != null &&
          (previous.changeEmailStatus != current.changeEmailStatus ||
              previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (_pendingAction == _ChangeEmailAction.requestCode &&
            (state.changeEmailStatus == ChangeEmailStatus.codeSent ||
                state.changeEmailStatus == ChangeEmailStatus.linkSent)) {
          // 验证码发送成功，进入下一步
          setState(() {
            _currentStep = 1;
            _requiresCode =
                state.changeEmailStatus == ChangeEmailStatus.codeSent;
            _codeController.clear();
            _pendingAction = null;
          });
          _startCountdown();
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  S.of(context)?.settingsEmailVerificationSent ??
                      'Verification email sent',
                ),
                // Darkened green so the white label reaches 4.5:1.
                backgroundColor: ChatContrast.fillForWhiteText(
                  AppColors.success,
                ),
              ),
            );
        } else if (_pendingAction == _ChangeEmailAction.confirmChange &&
            state.changeEmailStatus == ChangeEmailStatus.success) {
          setState(() {
            _pendingAction = null;
          });
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  S.of(context)?.settingsEmailChangedSuccess ??
                      'Email changed successfully',
                ),
                // Darkened green so the white label reaches 4.5:1.
                backgroundColor: ChatContrast.fillForWhiteText(
                  AppColors.success,
                ),
              ),
            );
          Navigator.pop(context);
        } else if (state.changeEmailStatus == ChangeEmailStatus.failed) {
          setState(() {
            _pendingAction = null;
          });
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.errorMessage != null
                      ? resolveBlocMessage(context, state.errorMessage!)
                      : (S.of(context)?.settingsChangeEmailFailed ??
                            'Change email failed'),
                ),
                backgroundColor: AppColors.errorFill,
              ),
            );
        }
      },
      builder: (context, state) {
        final isLoading = _pendingAction != null;

        final l10n = S.of(context);

        return Form(
          key: _formKey,
          child: SettingsFormPage(
            title: S.of(context)?.commonChangeEmail ?? 'Change Email',
            action: _currentStep == 0
                ? N42Button.primary(
                    text:
                        l10n?.settingsSendVerificationEmail ??
                        'Send verification email',
                    isLoading: isLoading,
                    onPressed: _requestCode,
                  )
                : N42Button.primary(
                    text: l10n?.commonConfirm ?? 'Confirm',
                    isLoading: isLoading,
                    onPressed: _confirmChange,
                  ),
            children: [
              if (state.boundEmail != null)
                SettingsGroup(
                  children: [
                    SettingsRow(
                      icon: Icons.email_outlined,
                      title: state.boundEmail!,
                      subtitle:
                          l10n?.settingsCurrentBoundEmail ??
                          'Current bound email',
                      trailing: const SizedBox.shrink(),
                    ),
                  ],
                ),
              if (_currentStep == 0) ...[
                _buildPasswordField(),
                _buildNewEmailField(),
              ] else ...[
                if (_requiresCode)
                  _buildCodeField()
                else ...[
                  Text(
                    l10n?.settingsEmailLinkInstructions ?? 'Open the verification link in your email, then return here and confirm.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  SelectableText(
                    _emailController.text.trim(),
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ],
                _buildResendButton(isLoading),
              ],
              const SizedBox(height: AppDimensions.spacingS),
              SettingsNoteCard(
                icon: Icons.security,
                text: l10n?.settingsEmailSecurityNote ?? 'Your email is used for password recovery. Please keep it secure.',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPasswordField() {
    final l10n = S.of(context);
    return SettingsTextField(
      label: l10n?.settingsCurrentPassword ?? 'Current Password',
      hint: l10n?.settingsEnterCurrentPassword ?? 'Enter current password',
      icon: Icons.lock_outline,
      controller: _passwordController,
      obscureText: _obscurePassword,
      onToggleObscure: () =>
          setState(() => _obscurePassword = !_obscurePassword),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return S.of(context)?.settingsEnterCurrentPassword ??
              'Please enter current password';
        }
        return null;
      },
    );
  }

  Widget _buildNewEmailField() {
    final l10n = S.of(context);
    return SettingsTextField(
      label: l10n?.settingsNewEmailAddress ?? 'New Email Address',
      hint: l10n?.settingsEnterNewEmail ?? 'Enter new email address',
      icon: Icons.email_outlined,
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      validator: _validateEmail,
    );
  }

  Widget _buildCodeField() {
    final l10n = S.of(context);
    return SettingsTextField(
      label: l10n?.settingsVerificationCode ?? 'Verification Code',
      helper:
          '${l10n?.settingsCodeSentTo ?? 'Verification code sent to'} ${_emailController.text}',
      hint: l10n?.commonEnterVerificationCode ?? 'Enter verification code',
      icon: Icons.verified_outlined,
      controller: _codeController,
      keyboardType: TextInputType.text,
      plainInput: true,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _confirmChange(),
    );
  }

  Widget _buildResendButton(bool isLoading) {
    final canResend = _countdown == 0 && !isLoading;
    final textColor = context.textSecondary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_requiresCode)
          Flexible(
            child: Text(
              S.of(context)?.settingsDidNotReceiveCode ??
                  "Didn't receive the code?",
              style: AppTextStyles.bodyMedium.copyWith(color: textColor),
            ),
          ),
        Flexible(
          child: TextButton(
            onPressed: canResend ? _requestCode : null,
            child: Text(
              _countdown > 0
                  ? '${S.of(context)?.settingsResend ?? 'Resend'} (${_countdown}s)'
                  : S.of(context)?.settingsResend ?? 'Resend',
              style: AppTextStyles.bodyMedium.copyWith(
                // primaryOnTintOf: brand text at 4.5:1 on the page background.
                color: canResend
                    ? AppColors.primaryOnTintOf(context)
                    : textColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _ChangeEmailAction { requestCode, confirmChange }
