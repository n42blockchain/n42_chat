import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import '../../widgets/common/n42_button.dart';

/// 重置密码页面
///
/// 三步骤流程：
/// 1. 输入邮箱，发送验证码
/// 2. 输入验证码
/// 3. 设置新密码
class ResetPasswordPage extends StatefulWidget {
  final String homeserver;

  const ResetPasswordPage({super.key, required this.homeserver});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  static final _emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _currentStep = 0; // 0: 输入邮箱, 1: 输入验证码, 2: 设置新密码
  final _resendCountdown = ValueNotifier<int>(0);
  Timer? _countdownTimer;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _countdownTimer?.cancel();
    _resendCountdown.dispose();
    super.dispose();
  }

  void _startResendCountdown() {
    _resendCountdown.value = 60;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _resendCountdown.value--;
      if (_resendCountdown.value <= 0) timer.cancel();
    });
  }

  static bool _isBusy(AuthState state) =>
      state.passwordResetStatus == PasswordResetStatus.sendingCode ||
      state.passwordResetStatus == PasswordResetStatus.resetting;

  bool get _isRequestInFlight => _isBusy(context.read<AuthBloc>().state);

  void _sendVerificationCode() {
    // Keyboard submit and the resend link bypass the disabled button.
    if (_isRequestInFlight) return;
    if (_emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonEnterEmailAddress ??
                'Please enter email address',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!_emailRegex.hasMatch(_emailController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonInvalidEmailFormat ??
                'Please enter a valid email address',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    context.read<AuthBloc>().add(
      AuthRequestPasswordResetRequested(
        homeserver: widget.homeserver,
        email: _emailController.text.trim(),
      ),
    );
  }

  void _verifyCode() {
    if (_codeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonEnterVerificationCode ??
                'Please enter verification code',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _currentStep = 2;
    });
  }

  void _resetPassword() {
    if (_isRequestInFlight) return;
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(
        AuthConfirmPasswordResetRequested(
          homeserver: widget.homeserver,
          email: _emailController.text.trim(),
          code: _codeController.text.trim(),
          newPassword: _passwordController.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.navBarColor;
    final textColor = context.textPrimary;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            AppIcons.back,
            color: textColor,
            size: AppDimensions.iconSizeSmall,
          ),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () {
            if (_currentStep > 0) {
              setState(() {
                _currentStep--;
              });
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Text(
          S.of(context)?.authResetPassword ?? 'Reset Password',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.headlineSmall.copyWith(color: textColor),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: AuthFormFooter(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) => N42Button.primary(
            text: switch (_currentStep) {
              0 => S.of(context)?.authSendResetCode ?? 'Send Reset Code',
              1 => S.of(context)?.commonConfirm ?? 'Confirm',
              _ => S.of(context)?.authResetPassword ?? 'Reset Password',
            },
            isLoading: _currentStep != 1 && _isBusy(state),
            onPressed: switch (_currentStep) {
              0 => _sendVerificationCode,
              1 => _verifyCode,
              _ => _resetPassword,
            },
          ),
        ),
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.passwordResetStatus == PasswordResetStatus.codeSent) {
            setState(() {
              _currentStep = 1;
            });
            _startResendCountdown();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  S
                          .of(context)
                          ?.authResetCodeSent(_emailController.text.trim()) ??
                      'Reset code sent to ${_emailController.text.trim()}',
                ),
                backgroundColor: AppColors.success,
              ),
            );
          } else if (state.passwordResetStatus == PasswordResetStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  S.of(context)?.authPasswordResetSuccess ?? 'Password reset successful. Please login with your new password.',
                ),
                backgroundColor: AppColors.success,
              ),
            );
            // 返回登录页
            Navigator.of(context).pop(true);
          } else if (state.passwordResetStatus == PasswordResetStatus.failed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.errorMessage != null
                      ? resolveBlocMessage(context, state.errorMessage!)
                      : (S.of(context)?.authResetPasswordFailed ??
                            'Reset password failed'),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          return AuthFormBody(
            formKey: _formKey,
            children: [
              _buildStepIndicator(),
              const SizedBox(height: AppDimensions.spacingXL),
              ...switch (_currentStep) {
                0 => _buildEmailStep(),
                1 => _buildCodeStep(_isBusy(state)),
                _ => _buildPasswordStep(),
              },
            ],
          );
        },
      ),
    );
  }

  Widget _buildStepIndicator() {
    final activeColor = AppColors.primaryFillOf(context);
    final inactiveColor = AppColors.disabledBgOf(context.isDarkMode);

    return Semantics(
      label: '${_currentStep + 1} / 3',
      child: Row(
        children: [
          for (var step = 0; step < 3; step++) ...[
            if (step > 0) const SizedBox(width: AppDimensions.spacingS),
            Expanded(
              child: AnimatedContainer(
                duration: AppDimensions.animationFast,
                height: AppDimensions.spacingXS,
                decoration: BoxDecoration(
                  color: _currentStep >= step ? activeColor : inactiveColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXS),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The one question of this step, as the page's leading text.
  Widget _buildStepTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingXL),
      child: Text(
        text,
        style: AppTextStyles.headlineLarge.copyWith(color: context.textPrimary),
      ),
    );
  }

  List<Widget> _buildEmailStep() {
    return [
      _buildStepTitle(
        S.of(context)?.authEnterRegisteredEmail ??
            'Enter the email address you registered with',
      ),
      AuthFormField(
        key: const ValueKey<String>('reset_email'),
        label: S.of(context)?.authEmailAddress ?? 'Email Address',
        controller: _emailController,
        hint: S.of(context)?.commonEnterEmailAddress ?? 'Enter email address',
        prefixIcon: Icon(Icons.email_outlined, color: context.textSecondary),
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _sendVerificationCode(),
      ),
    ];
  }

  List<Widget> _buildCodeStep(bool isLoading) {
    return [
      _buildStepTitle(S.of(context)?.authEnterResetCode ?? 'Enter reset code'),
      Text(
        S.of(context)?.authResetCodeSent(_emailController.text.trim()) ??
            'Reset code sent to ${_emailController.text.trim()}',
        style: AppTextStyles.bodyMedium.copyWith(color: context.textSecondary),
      ),
      const SizedBox(height: AppDimensions.spacing),
      TextFormField(
        key: const ValueKey<String>('reset_code'),
        controller: _codeController,
        style: AppTextStyles.headlineLarge.copyWith(
          color: context.textPrimary,
          letterSpacing: 8,
        ),
        textAlign: TextAlign.center,
        decoration: InputDecoration(
          hintText: S.of(context)?.authVerificationCodePlaceholder ?? '------',
          hintStyle: AppTextStyles.headlineLarge.copyWith(
            color: context.textSecondary,
            letterSpacing: 8,
          ),
          filled: true,
          fillColor: context.surfaceColor,
          contentPadding: const EdgeInsets.all(AppDimensions.spacing),
          counterText: '',
        ),
        keyboardType: TextInputType.number,
        maxLength: 6,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _verifyCode(),
      ),
      const SizedBox(height: AppDimensions.spacingS),
      Center(
        child: ValueListenableBuilder<int>(
          valueListenable: _resendCountdown,
          builder: (context, seconds, _) => TextButton(
            onPressed: seconds > 0 || isLoading ? null : _sendVerificationCode,
            style: TextButton.styleFrom(
              disabledForegroundColor: context.textSecondary,
            ),
            child: Text(
              seconds > 0
                  ? S.of(context)?.authCanResendAfter(seconds) ??
                        'Can resend after $seconds seconds'
                  : S.of(context)?.authResendVerificationCode ??
                        'Resend verification code',
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildPasswordStep() {
    return [
      _buildStepTitle(S.of(context)?.authSetNewPassword ?? 'Set New Password'),
      AuthPasswordField(
        key: const ValueKey<String>('reset_new_password'),
        label: S.of(context)?.commonNewPassword ?? 'New Password',
        controller: _passwordController,
        hint: S.of(context)?.authPasswordHint ?? 'Min 8 characters',
        validator: (value) {
          if (value == null || value.isEmpty) {
            return S.of(context)?.authEnterPassword ?? 'Please enter password';
          }
          if (value.length < 8) {
            return S.of(context)?.commonPasswordMinLength ??
                'Password must be at least 8 characters';
          }
          return null;
        },
      ),
      const SizedBox(height: AppDimensions.spacing),
      AuthPasswordField(
        key: const ValueKey<String>('reset_confirm_password'),
        label:
            S.of(context)?.commonConfirmNewPassword ?? 'Confirm New Password',
        controller: _confirmPasswordController,
        hint: S.of(context)?.commonReenterPassword ?? 'Re-enter password',
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _resetPassword(),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return S.of(context)?.commonReenterPassword ??
                'Please re-enter password';
          }
          if (value != _passwordController.text) {
            return S.of(context)?.commonPasswordsDoNotMatch ??
                'Passwords do not match';
          }
          return null;
        },
      ),
    ];
  }
}
