import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/validators.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../widgets/auth_background.dart';

// Forgot Password Screen matching the Fall Detection auth design system.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.onSendResetLink,
  });

  // Clearly separated callback for connecting Firebase Auth or backend reset logic.
  // When null, the screen keeps authentication unimplemented rather than faking delivery.
  final Future<void> Function(String email)? onSendResetLink;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();

  bool _isLoading = false;
  bool _isSuccess = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendResetLink() async {
    if (_isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final String email = _emailController.text.trim();
    final Future<void> Function(String email)? resetHandler =
        widget.onSendResetLink;

    if (resetHandler == null) {
      _handlePlaceholderReset(email);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await resetHandler(email);
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _isSuccess = true;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = _formatErrorMessage(error);
      });
    }
  }

  // Separated placeholder handler used when no auth service is configured yet.
  void _handlePlaceholderReset(String email) {
    setState(() {
      _isLoading = false;
      _isSuccess = false;
      _errorMessage = AppStrings.resetServiceNotConfiguredMessage;
    });
  }

  String _formatErrorMessage(Object error) {
    final String raw = error.toString().replaceFirst('Exception: ', '').trim();
    if (raw.isEmpty) {
      return AppStrings.resetRequestFailedMessage;
    }
    return raw;
  }

  void _navigateBackToLogin() {
    FocusScope.of(context).unfocus();
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AuthBackground(
      heading:
          _isSuccess ? AppStrings.checkYourEmail : AppStrings.forgotPassword,
      subtitle: _isSuccess
          ? AppStrings.checkYourEmailMessage
          : AppStrings.forgotPasswordDescription,
      headerBadge: _isSuccess ? const _SuccessStatusIcon() : null,
      child: _isSuccess
          ? _buildSuccessActions()
          : _buildResetForm(textTheme),
    );
  }

  Widget _buildResetForm(TextTheme textTheme) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(
              AppStrings.emailAddress,
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          CustomTextField(
            controller: _emailController,
            hintText: AppStrings.enterYourEmail,
            prefixIcon: Icons.email_rounded,
            prefixIconColor: AppColors.primaryBlue,
            enabled: !_isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.email],
            validator: AppValidators.validateEmail,
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() {
                  _errorMessage = null;
                });
              }
            },
            onFieldSubmitted: (_) => _handleSendResetLink(),
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 14),
            _ResetErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 22),
          CustomButton(
            label: AppStrings.sendResetLink,
            icon: Icons.send_rounded,
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _handleSendResetLink,
          ),
          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: _isLoading ? null : _navigateBackToLogin,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                disabledForegroundColor: AppColors.disabledText,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 18,
              ),
              label: const Text(
                AppStrings.backToLogin,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CustomButton(
          label: AppStrings.backToLogin,
          icon: Icons.arrow_back_rounded,
          onPressed: _navigateBackToLogin,
        ),
      ],
    );
  }
}

class _SuccessStatusIcon extends StatelessWidget {
  const _SuccessStatusIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.successBackground,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: const Icon(
        Icons.mark_email_read_rounded,
        color: AppColors.success,
        size: 32,
      ),
    );
  }
}

class _ResetErrorBanner extends StatelessWidget {
  const _ResetErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              color: AppColors.danger,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.danger,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
