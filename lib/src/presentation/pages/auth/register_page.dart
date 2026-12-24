import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../n42_chat.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_event.dart';
import '../../blocs/auth/auth_state.dart';
import '../main/chat_main_page.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import '../../widgets/common/n42_button.dart';
import '../../widgets/common/n42_tap_area.dart';
import '../../helpers/bloc_message_helper.dart';

/// 注册页面
///
/// 微信风格的注册界面
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static final _usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');

  final _formKey = GlobalKey<FormState>();
  final _homeserverController = TextEditingController(
    text: N42Chat.config?.defaultHomeserver ?? AppConstants.defaultHomeserver,
  );
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _agreeToTerms = false;
  bool _anonymousMode = false;

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () async {
        final url = Uri.parse('https://www.n42.world/static/terms_of_use.html');
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        }
      };
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () async {
        final url = Uri.parse('https://www.n42.world/static/terms_of_use.html');
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        }
      };
  }

  @override
  void dispose() {
    _homeserverController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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

  void _onRegister() {
    if (context.read<AuthBloc>().state.isLoading) return;
    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.authPleaseAgreeToTerms ?? 'Please read and agree to the Terms of Service and Privacy Policy',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_formKey.currentState?.validate() ?? false) {
      if (_anonymousMode) {
        context.read<AuthBloc>().add(
          AuthAnonymousRegisterRequested(
            homeserver: _homeserverController.text.trim(),
            password: _passwordController.text,
          ),
        );
      } else {
        context.read<AuthBloc>().add(
          AuthRegisterRequested(
            homeserver: _homeserverController.text.trim(),
            username: _usernameController.text.trim(),
            password: _passwordController.text,
          ),
        );
      }
    }
  }

  void _checkHomeserver() {
    final homeserver = _homeserverController.text.trim();
    if (homeserver.isNotEmpty) {
      context.read<AuthBloc>().add(AuthHomeserverCheckRequested(homeserver));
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
          onPressed: () => N42Chat.popOrBackToHost(context),
        ),
        title: Text(
          S.of(context)?.authRegister ?? 'Sign Up',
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
                text: S.of(context)?.authRegister ?? 'Sign Up',
                isLoading: state.isLoading,
                onPressed: _agreeToTerms ? _onRegister : null,
              ),
              _buildLoginLink(context),
            ],
          ),
        ),
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.hasError) {
            final message =
                state.errorType == AuthErrorType.registrationDisabled
                ? (S.of(context)?.authRegistrationDisabled ??
                      'This server has disabled registration. Contact its administrator to enable it.')
                : state.errorMessage != null
                ? resolveBlocMessage(context, state.errorMessage!)
                : (S.of(context)?.authRegisterFailed ?? 'Registration failed');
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
              AuthServerField(
                controller: _homeserverController,
                state: state,
                onCheck: _checkHomeserver,
                fallbackHint:
                    N42Chat.config?.defaultHomeserver ??
                    AppConstants.defaultHomeserver,
                validator: (value) {
                  final server = value?.trim() ?? '';
                  if (server.isEmpty) {
                    return S.of(context)?.authEnterServerAddress ??
                        'Please enter server address';
                  }
                  if (!server.startsWith('http://') &&
                      !server.startsWith('https://')) {
                    return S.of(context)?.authEnterValidServerAddress ??
                        'Please enter a valid server address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.spacing),
              _buildAnonymousModeToggle(context),
              const SizedBox(height: AppDimensions.spacing),
              if (!_anonymousMode) ...[
                _buildUsernameInput(context),
                const SizedBox(height: AppDimensions.spacing),
              ],
              AuthPasswordField(
                key: const ValueKey<String>('register_password'),
                label: S.of(context)?.authPassword ?? 'Password',
                controller: _passwordController,
                hint: S.of(context)?.authPasswordHint ?? 'Min 8 characters',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return S.of(context)?.authEnterPassword ??
                        'Please enter password';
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
                key: const ValueKey<String>('register_confirm_password'),
                label: S.of(context)?.authConfirmPassword ?? 'Confirm Password',
                controller: _confirmPasswordController,
                hint:
                    S.of(context)?.commonReenterPassword ?? 'Re-enter password',
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _onRegister(),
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
              const SizedBox(height: AppDimensions.spacingS),
              _buildAgreementCheckbox(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAnonymousModeToggle(BuildContext context) {
    final titleStyle = AppTextStyles.bodyLarge.copyWith(
      color: context.textPrimary,
    );
    final detailStyle = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );
    return Material(
      color: context.surfaceColor,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            value: _anonymousMode,
            onChanged: (value) {
              setState(() {
                _anonymousMode = value;
              });
            },
            tileColor: Colors.transparent,
            title: Text(
              S.of(context)?.ui3AuthAnonymousRegistration ??
                  'Anonymous Registration',
              style: titleStyle,
            ),
            subtitle: Text(
              S.of(context)?.ui3AuthAnonymousRegistrationDesc ?? 'Create an account without binding phone or email. A username will be generated automatically.',
              style: detailStyle,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingXS,
            ),
          ),
          if (_anonymousMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                0,
                AppDimensions.spacing,
                AppDimensions.spacing,
              ),
              child: Text(
                '${S.of(context)?.ui3AuthAnonymousModeOn ?? 'Anonymous mode is on'}\n'
                '${S.of(context)?.ui3AuthAnonymousModeOnDesc ?? 'The app will create a random Matrix username for you. You can still sign in later with your generated account and password.'}',
                style: detailStyle.copyWith(color: context.textPrimary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUsernameInput(BuildContext context) {
    return AuthFormField(
      label: S.of(context)?.authUsername ?? 'Username',
      controller: _usernameController,
      maxLength: 20,
      hint: S.of(context)?.authUsernameHint ?? '3-20 chars, letters/numbers/_',
      prefixIcon: Icon(Icons.person_outline, color: context.textSecondary),
      validator: (value) {
        if (_anonymousMode) {
          return null;
        }
        if (value == null || value.isEmpty) {
          return S.of(context)?.authEnterUsername ?? 'Please enter username';
        }
        if (value.length < 3) {
          return S.of(context)?.authUsernameMinLength ??
              'Username must be at least 3 characters';
        }
        if (value.length > 20) {
          return S.of(context)?.authUsernameMaxLength ??
              'Username must be at most 20 characters';
        }
        if (!_usernameRegex.hasMatch(value)) {
          return S.of(context)?.authUsernameFormat ??
              'Username can only contain letters, numbers, and underscores';
        }
        return null;
      },
    );
  }

  Widget _buildAgreementCheckbox(BuildContext context) {
    final textColor = context.textSecondary;
    final linkStyle = TextStyle(color: AppColors.primaryOnTintOf(context));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 44pt hit area around the unchanged 24pt checkbox; the checkbox's
        // own onChanged serves screen-reader activation.
        N42TapArea(
          onTap: () {
            setState(() {
              _agreeToTerms = !_agreeToTerms;
            });
          },
          child: AbsorbPointer(
            child: SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: _agreeToTerms,
                onChanged: (value) {
                  setState(() {
                    _agreeToTerms = value ?? false;
                  });
                },
                activeColor: AppColors.primaryOf(context),
                checkColor: Colors.white,
                side: BorderSide(color: textColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          // Keeps the first text line centered on the checkbox, which now
          // sits inside a 44pt tap area.
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text.rich(
              TextSpan(
                text:
                    S.of(context)?.authIHaveReadAndAgree ??
                    'I have read and agree to ',
                style: AppTextStyles.bodySmall.copyWith(color: textColor),
                children: [
                  TextSpan(
                    text:
                        S.of(context)?.authTermsOfService ?? 'Terms of Service',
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
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoginLink(BuildContext context) {
    final textColor = context.textSecondary;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          S.of(context)?.authAlreadyHaveAccount ?? 'Already have an account?',
          style: AppTextStyles.bodyMedium.copyWith(color: textColor),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text(S.of(context)?.authLoginNow ?? 'Log In Now'),
        ),
      ],
    );
  }
}
