import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/datasources/local/secure_storage_datasource.dart';
import '../../../n42_chat.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../main/chat_main_page.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import '../../widgets/auth/social_login_buttons.dart';
import '../../widgets/common/n42_button.dart';
import 'register_page.dart';
import 'reset_password_page.dart';
import '../../../core/utils/debug_log.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// 登录页面
///
/// 微信风格的登录界面
class LoginPage extends StatefulWidget {
  final String? initialUsername;
  final String? initialHomeserver;
  final bool allowBiometricLogin;
  const LoginPage({
    super.key,
    this.initialUsername,
    this.initialHomeserver,
    this.allowBiometricLogin = true,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _homeserverController = TextEditingController(
    text: N42Chat.config?.defaultHomeserver ?? AppConstants.defaultHomeserver,
  );
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _biometricService = BiometricService();
  final _secureStorage = SecureStorageDataSource();
  final _termsRecognizer = TapGestureRecognizer()
    ..onTap = () => _openLink('https://www.n42.world/static/terms_of_use.html');
  final _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => _openLink('https://www.n42.world/static/terms_of_use.html');

  static Future<void> _openLink(String link) async {
    final url = Uri.parse(link);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  bool _isBiometricAvailable = false;
  bool _isBiometricEnabled = false;
  bool _hasCredentials = false;
  bool _hasSession = false;
  String _biometricTypeDescription = '';
  // 微信策略：同一设备登录一次后自动保持登录状态，无需用户选择
  // 登出时才会清除登录凭据

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.initialUsername ?? '';
    if (widget.initialHomeserver != null) {
      _homeserverController.text = widget.initialHomeserver!;
    }
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    if (!widget.allowBiometricLogin) return;
    final isAvailable = await _biometricService.isAvailable();
    final isEnabled = await _secureStorage.isBiometricEnabled();
    final hasCredentials = await _secureStorage.hasCredentials();
    final hasSession = await _secureStorage.hasSession();
    final typeDescription = isAvailable
        ? await _biometricService.getBiometricTypeDescription()
        : '';

    // 调试日志
    debugLog(
      'LoginPage: Biometric check - available: $isAvailable, enabled: $isEnabled, hasCredentials: $hasCredentials',
    );

    if (mounted) {
      setState(() {
        _isBiometricAvailable = isAvailable;
        _isBiometricEnabled = isEnabled;
        _hasCredentials = hasCredentials;
        _hasSession = hasSession;
        _biometricTypeDescription = typeDescription;
      });

      // 如果生物识别已启用且有保存的凭据，自动触发生物识别
      if (isAvailable && isEnabled && hasCredentials && hasSession) {
        // 延迟一点再触发，让UI先渲染
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            _loginWithBiometric();
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _homeserverController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _handleAuthSuccess() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(true);
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(Routes.conversationList);
      return;
    }

    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<AuthBloc>(),
          child: ChatMainPage(
            onBackToMain: () => N42Chat.popOrBackToHost(context),
          ),
        ),
      ),
    );
  }

  void _onLogin() {
    if (_formKey.currentState?.validate() ?? false) {
      // 微信策略：始终保持登录状态
      context.read<AuthBloc>().add(
        AuthLoginRequested(
          homeserver: _homeserverController.text.trim(),
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          rememberMe: true, // 始终记住登录
        ),
      );
    }
  }

  void _checkHomeserver() {
    final homeserver = _homeserverController.text.trim();
    if (homeserver.isNotEmpty) {
      context.read<AuthBloc>().add(AuthHomeserverCheckRequested(homeserver));
    }
  }

  void _showForgotPasswordHelp() {
    final homeserver = _homeserverController.text.trim();
    if (homeserver.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.authEnterServerAddressFirst ??
                'Please enter server address first',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // 跳转到重置密码页面
    final authBloc = context.read<AuthBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: authBloc,
          child: ResetPasswordPage(homeserver: homeserver),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.navBarColor;
    final textColor = context.textPrimary;

    return Scaffold(
      key: const ValueKey<String>('chat_login_page'),
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.close, color: textColor, size: 22),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => N42Chat.popOrBackToHost(context),
        ),
        title: Text(
          S.of(context)?.authLogin ?? 'Log In',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.headlineSmall.copyWith(color: textColor),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: AuthFormFooter(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              N42Button.primary(
                key: const ValueKey<String>('chat_login_submit'),
                text: S.of(context)?.authLogin ?? 'Log In',
                isLoading: state.isLoading,
                onPressed: _onLogin,
              ),
              const SizedBox(height: AppDimensions.spacingM),
              _buildAgreement(),
            ],
          ),
        ),
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.hasError) {
            final message = state.errorMessage != null
                ? resolveBlocMessage(context, state.errorMessage!)
                : (S.of(context)?.authLoginFailed('') ?? 'Login failed');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: AppColors.error,
              ),
            );
          }

          if (state.isAuthenticated) {
            _handleAuthSuccess();
          }
        },
        builder: (context, state) {
          return AuthFormBody(
            formKey: _formKey,
            children: [
              _buildCompactLogo(context),
              const SizedBox(height: AppDimensions.spacingXL),
              AuthServerField(
                fieldKey: const ValueKey<String>('chat_login_server'),
                controller: _homeserverController,
                state: state,
                onCheck: _checkHomeserver,
                fallbackHint:
                    N42Chat.config?.defaultHomeserver ??
                    AppConstants.defaultHomeserver,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return S.of(context)?.authEnterServerAddress ??
                        'Please enter server address';
                  }
                  if (!value.startsWith('http://') &&
                      !value.startsWith('https://')) {
                    return S.of(context)?.authEnterValidServerAddress ??
                        'Please enter a valid server address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.spacing),
              _buildUsernameInput(context),
              const SizedBox(height: AppDimensions.spacing),
              AuthPasswordField(
                fieldKey: const ValueKey<String>('chat_login_password'),
                label: S.of(context)?.authPassword ?? 'Password',
                controller: _passwordController,
                hint: S.of(context)?.authEnterPassword ?? 'Enter password',
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _onLogin(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return S.of(context)?.authEnterPassword ??
                        'Please enter password';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.spacingS),
              _buildQuickLinks(),

              // 生物识别快捷登录（如果已启用且有凭据）
              if (_isBiometricAvailable &&
                  _isBiometricEnabled &&
                  _hasCredentials &&
                  _hasSession) ...[
                const SizedBox(height: AppDimensions.spacingS),
                _buildBiometricQuickLogin(),
              ],

              if (_isBiometricEnabled && !_hasSession) ...[
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  S.of(context)?.blocAuthSessionExpired ??
                      'Session expired, please login again',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],

              // 第三方登录
              SocialLoginButtons(
                isAgreedToTerms: true,
                homeserverBuilder: () => _homeserverController.text.trim(),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 紧凑版 Logo
  Widget _buildCompactLogo(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.primaryFillOf(context),
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          ),
          child: const Icon(
            Icons.chat_bubble_rounded,
            color: Colors.white,
            size: AppDimensions.iconSize,
          ),
        ),
        const SizedBox(width: AppDimensions.spacing),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'N42 Chat',
                style: AppTextStyles.headlineLarge.copyWith(
                  color: context.textPrimary,
                ),
              ),
              Text(
                S.of(context)?.authSecureDecentralizedChat ??
                    'Secure, decentralized messaging',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 快速链接（注册和忘记密码）
  Widget _buildQuickLinks() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: () {
            final authBloc = context.read<AuthBloc>();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider.value(
                  value: authBloc,
                  child: const RegisterPage(),
                ),
              ),
            );
          },
          child: Text(S.of(context)?.authRegisterAccount ?? 'Sign Up'),
        ),
        TextButton(
          onPressed: _showForgotPasswordHelp,
          child: Text(S.of(context)?.authForgotPassword ?? 'Forgot Password'),
        ),
      ],
    );
  }

  Widget _buildUsernameInput(BuildContext context) {
    return AuthFormField(
      fieldKey: const ValueKey<String>('chat_login_username'),
      label: S.of(context)?.authUsernameOrEmail ?? 'Username or Email',
      controller: _usernameController,
      hint:
          S.of(context)?.authEnterUsernameOrEmail ?? 'Enter username or email',
      prefixIcon: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _usernameController,
        builder: (context, value, _) => Icon(
          value.text.contains('@')
              ? Icons.email_outlined
              : Icons.person_outline,
          color: context.textSecondary,
        ),
      ),
      keyboardType: TextInputType.emailAddress,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return S.of(context)?.authEnterUsernameOrEmail ??
              'Please enter username or email';
        }
        return null;
      },
    );
  }

  /// 生物识别快捷登录按钮（显示在登录按钮上方）
  Widget _buildBiometricQuickLogin() {
    // 根据生物识别类型选择图标
    IconData biometricIcon;
    if (_biometricTypeDescription.contains('Face')) {
      biometricIcon = Icons.face;
    } else if (_biometricTypeDescription.contains('Touch') ||
        _biometricTypeDescription.contains('Fingerprint')) {
      biometricIcon = Icons.fingerprint;
    } else {
      biometricIcon = Icons.security;
    }

    return N42Button.secondary(
      onPressed: _loginWithBiometric,
      icon: biometricIcon,
      text:
          S.of(context)?.authLoginWithBiometric(_biometricTypeDescription) ??
          'Login with $_biometricTypeDescription',
    );
  }

  void _loginWithBiometric() async {
    final bloc = context.read<AuthBloc>();
    if (bloc.state.isLoading || bloc.state.isAuthenticated) return;
    bloc.add(const AuthBiometricLoginRequested());
  }

  Widget _buildAgreement() {
    final linkStyle = TextStyle(color: AppColors.primaryOnTintOf(context));
    return Text.rich(
      TextSpan(
        text:
            S.of(context)?.authLoginAgreement ?? 'By logging in, you agree to ',
        children: [
          TextSpan(
            text: S.of(context)?.authTermsOfService ?? 'Terms of Service',
            style: linkStyle,
            recognizer: _termsRecognizer,
          ),
          TextSpan(text: S.of(context)?.authAnd ?? ' and '),
          TextSpan(
            text: S.of(context)?.authPrivacyPolicy ?? 'Privacy Policy',
            style: linkStyle,
            recognizer: _privacyRecognizer,
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
    );
  }
}
