import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/username_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/username_validator.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

/// 设置用户名页面
class SetUsernamePage extends StatefulWidget {
  const SetUsernamePage({super.key});

  @override
  State<SetUsernamePage> createState() => _SetUsernamePageState();
}

class _SetUsernamePageState extends State<SetUsernamePage> {
  final _controller = TextEditingController();
  final _usernameService = getIt<UsernameService>();

  String? _currentUsername;
  String? _errorMessage;
  bool _isAvailable = false;
  bool _isChecking = false;
  bool _isSaving = false;
  Timer? _debounce;
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _loadCurrentUsername();
    _controller.addListener(_onUsernameChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUsername() async {
    final username = await _usernameService.getMyUsername();
    if (mounted) {
      setState(() {
        _currentUsername = username;
        if (username != null) {
          _controller.text = username;
        }
      });
    }
  }

  void _onUsernameChanged() {
    final text = _controller.text.trim();
    // The controller also notifies about cursor moves.
    if (text == _lastText) return;
    _lastText = text;
    _debounce?.cancel();

    if (text.isEmpty) {
      setState(() {
        _errorMessage = null;
        _isAvailable = false;
        _isChecking = false;
      });
      return;
    }

    // 先做本地格式验证
    final validation = UsernameValidator.validate(text);
    if (!validation.isValid) {
      setState(() {
        _errorMessage = validation.errorMessage;
        _isAvailable = false;
        _isChecking = false;
      });
      return;
    }

    setState(() {
      _isChecking = true;
      _isAvailable = false;
      _errorMessage = null;
    });

    // 防抖检查可用性
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      bool? available;
      try {
        available = await _usernameService.isAvailable(text);
      } catch (_) {
        // Reported below as a failed check.
      }
      if (!mounted || _controller.text.trim() != text) return;
      final s = S.of(context);
      setState(() {
        _isChecking = false;
        _isAvailable = available ?? false;
        _errorMessage = switch (available) {
          true => null,
          false => s?.usernameUnavailable ?? 'Username already taken',
          null => s?.commonLoadFailed ?? 'Failed to load',
        };
      });
    });
  }

  Future<void> _saveUsername() async {
    final username = _controller.text.trim();
    // Keyboard submit bypasses the disabled Save button.
    if (username.isEmpty || !_isAvailable || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      final success = await _usernameService.claimUsername(username);

      if (!mounted) return;

      setState(() => _isSaving = false);
      if (success) {
        final s = S.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s?.usernameSaved ?? 'Username saved')),
        );
        Navigator.of(context).pop(username);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonSaveFailed ?? 'Save failed'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${S.of(context)?.commonSaveFailed ?? 'Save failed'}: $e',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: _currentUsername != null
            ? (s?.usernameChange ?? 'Change Username')
            : (s?.usernameSet ?? 'Set Username'),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          minimum: const EdgeInsets.all(AppDimensions.spacing),
          child: N42Button.primary(
            text: s?.commonSave ?? 'Save',
            isLoading: _isSaving,
            onPressed: _isAvailable ? _saveUsername : null,
          ),
        ),
      ),
      body: ListView(
        padding: mePagePadding,
        children: [
          Text(
            s?.usernameTitle ?? 'Username',
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          TextField(
            style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
            controller: _controller,
            decoration: InputDecoration(
              prefixText: '@',
              hintText: s?.usernamePlaceholder ?? 'Enter username',
              filled: true,
              fillColor: context.surfaceColor,
              contentPadding: const EdgeInsets.all(AppDimensions.spacing),
              errorMaxLines: 3,
              suffixIcon: _isChecking
                  ? const Padding(
                      padding: EdgeInsets.all(AppDimensions.spacingM),
                      child: SizedBox(
                        width: AppDimensions.spacingL,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : _isAvailable && _controller.text.trim().isNotEmpty
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                    )
                  : _errorMessage != null
                  ? const Icon(Icons.error_outline, color: AppColors.error)
                  : null,
              errorText: _errorMessage,
              errorStyle: AppTextStyles.bodySmall.copyWith(
                color: AppColors.errorTextOf(context),
              ),
            ),
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (_isAvailable) _saveUsername();
            },
          ),
          const SizedBox(height: AppDimensions.spacingS),
          if (_isAvailable)
            Text(
              s?.usernameAvailable ?? 'Username available',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: ChatContrast.onTint(
                  AppColors.success,
                  [context.pageBackground],
                  dark: context.isDarkMode,
                  alpha: 0,
                ),
              ),
            ),
          Text(
            s?.usernameInvalid ?? '3-30 characters, lowercase letters, numbers, underscore. Must start with a letter.',
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
