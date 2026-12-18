import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/validators.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../widgets/auth_background.dart';

// Sign Up Screen matching the exact Fall Detection Login visual language.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    this.onSignUp,
  });

  // Optional registration callback for connecting Firebase Auth later.
  final Future<bool> Function(String fullName, String email, String password)?
      onSignUp;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearErrorOnEdit(String _) {
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleSignUp() async {
    if (_isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final Future<bool> Function(String fullName, String email, String password)?
        signUpHandler = widget.onSignUp;

    if (signUpHandler == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(AppStrings.signUpValidatedMessage),
          ),
        );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final bool success = await signUpHandler(
        _fullNameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) {
        return;
      }
      if (!success) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to create your account. Please try again.';
        });
        return;
      }
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home,
        (Route<dynamic> route) => false,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      final String raw =
          error.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _isLoading = false;
        _errorMessage =
            raw.isEmpty ? 'Unable to create your account. Please try again.' : raw;
      });
    }
  }

  void _navigateToLogin() {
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
      heading: AppStrings.createAccount,
      subtitle: AppStrings.signUpSubtitle,
      topSpacing: 8,
      headerBottomSpacing: 20,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CustomTextField(
              controller: _fullNameController,
              hintText: AppStrings.fullName,
              prefixIcon: Icons.person,
              prefixIconColor: AppColors.primaryBlue,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.name],
              onChanged: _clearErrorOnEdit,
              validator: AppValidators.validateFullName,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _emailController,
              hintText: AppStrings.emailAddress,
              prefixIcon: Icons.email_rounded,
              prefixIconColor: AppColors.primaryBlue,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.email],
              onChanged: _clearErrorOnEdit,
              validator: AppValidators.validateEmail,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _passwordController,
              hintText: AppStrings.password,
              prefixIcon: Icons.lock,
              prefixIconColor: AppColors.navy,
              isPassword: true,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.newPassword],
              onChanged: _clearErrorOnEdit,
              validator: AppValidators.validatePassword,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _confirmPasswordController,
              hintText: AppStrings.confirmPassword,
              prefixIcon: Icons.lock_outline_rounded,
              prefixIconColor: AppColors.navy,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.newPassword],
              onChanged: _clearErrorOnEdit,
              validator: (String? value) =>
                  AppValidators.validateConfirmPassword(
                value,
                _passwordController.text,
              ),
              onFieldSubmitted: (_) => _handleSignUp(),
            ),
            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 14),
              _SignUpErrorBanner(message: _errorMessage!),
            ],
            const SizedBox(height: 22),
            CustomButton(
              label: AppStrings.createAccount,
              icon: Icons.person_add_alt_1_rounded,
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _handleSignUp,
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  AppStrings.alreadyHaveAccount,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryText,
                    fontSize: 13.5,
                  ),
                ),
                GestureDetector(
                  onTap: _navigateToLogin,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                    child: Text(
                      AppStrings.login,
                      style: TextStyle(
                        color: AppColors.teal,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SignUpErrorBanner extends StatelessWidget {
  const _SignUpErrorBanner({required this.message});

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
