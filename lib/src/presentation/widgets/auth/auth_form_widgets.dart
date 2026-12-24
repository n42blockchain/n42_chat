import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../blocs/auth/auth_state.dart';

/// Shared scrolling body of the sign-in pages.
class AuthFormBody extends StatelessWidget {
  const AuthFormBody({
    super.key,
    required this.formKey,
    required this.children,
  });

  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.spacing,
          AppDimensions.spacingS,
          AppDimensions.spacing,
          AppDimensions.spacingXL,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// Primary action pinned above the safe area and the keyboard. Used as the
/// Scaffold's bottomNavigationBar so that snack bars never cover it.
class AuthFormFooter extends StatelessWidget {
  const AuthFormFooter({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppDimensions.spacing,
          AppDimensions.spacingS,
          AppDimensions.spacing,
          AppDimensions.spacingM,
        ),
        child: child,
      ),
    );
  }
}

/// Labelled text field on the page background.
class AuthFormField extends StatelessWidget {
  const AuthFormField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hint,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.helper,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.onEditingComplete,
    this.onSubmitted,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  /// Shown under the field, for example the result of the server check.
  final Widget? helper;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          key: fieldKey,
          controller: controller,
          style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: context.textSecondary,
            ),
            errorStyle: AppTextStyles.errorText.copyWith(
              color: AppColors.errorTextOf(context),
            ),
            errorMaxLines: 3,
            filled: true,
            // The page itself uses the theme's field color.
            fillColor: context.surfaceColor,
            contentPadding: const EdgeInsets.all(AppDimensions.spacing),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            counterText: '',
          ),
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onEditingComplete: onEditingComplete,
          onFieldSubmitted: onSubmitted,
          maxLength: maxLength,
          validator: validator,
        ),
        ?helper,
      ],
    );
  }
}

/// [AuthFormField] that keeps its own show/hide state, so toggling it does not
/// rebuild the page.
class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hint,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return AuthFormField(
      label: widget.label,
      controller: widget.controller,
      fieldKey: widget.fieldKey,
      hint: widget.hint,
      validator: widget.validator,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      obscureText: _obscure,
      prefixIcon: Icon(Icons.lock_outline, color: context.textSecondary),
      suffixIcon: IconButton(
        icon: Icon(
          _obscure ? Icons.visibility_off : Icons.visibility,
          color: context.textSecondary,
        ),
        tooltip: _obscure
            ? (l10n?.a11yShowPassword ?? 'Show password')
            : (l10n?.a11yHidePassword ?? 'Hide password'),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}

/// Server address field with its check button and result. The result is only
/// shown for the address that was actually checked.
class AuthServerField extends StatelessWidget {
  const AuthServerField({
    super.key,
    required this.controller,
    required this.state,
    required this.onCheck,
    required this.fallbackHint,
    required this.validator,
    this.fieldKey,
  });

  final TextEditingController controller;
  final AuthState state;
  final VoidCallback onCheck;
  final String fallbackHint;
  final FormFieldValidator<String> validator;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final isValid =
            state.isHomeserverValid &&
            (state.lastCheckedHomeserver == null ||
                state.lastCheckedHomeserver == value.text.trim());
        final info = state.homeserverInfo;
        return AuthFormField(
          label: l10n?.authServerAddress ?? 'Server Address',
          controller: controller,
          fieldKey: fieldKey,
          hint: l10n?.authServerAddressHint ?? fallbackHint,
          keyboardType: TextInputType.url,
          onEditingComplete: () {
            onCheck();
            FocusScope.of(context).nextFocus();
          },
          validator: validator,
          prefixIcon: Icon(Icons.dns_outlined, color: context.textSecondary),
          suffixIcon: state.isCheckingHomeserver
              ? const Padding(
                  padding: EdgeInsets.all(AppDimensions.spacing),
                  child: SizedBox.square(
                    dimension: AppDimensions.iconSizeXSmall,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : isValid
              ? const Icon(Icons.check_circle, color: AppColors.success)
              : IconButton(
                  icon: Icon(Icons.refresh, color: context.textSecondary),
                  tooltip: l10n?.a11yCheckServer ?? 'Check server',
                  onPressed: onCheck,
                ),
          helper: isValid && info != null
              ? Padding(
                  padding: const EdgeInsets.only(top: AppDimensions.spacingXS),
                  child: Text(
                    l10n?.authConnectedTo(info.serverName) ??
                        'Connected to ${info.serverName}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}
