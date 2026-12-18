import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/validators.dart';
import '../../../data/dummy_data.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../widgets/auth_background.dart';

// Pixel-accurate Login Screen matching the approved Fall Detection UI reference.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLogin,
  });

  // Optional authentication callback for connecting Firebase Auth later.
  final Future<bool> Function(String email, String password, bool rememberMe)?
      onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _rememberMe = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearErrorOnEdit(String _) {
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleLogin() async {
    if (_isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final String email = _emailController.text.trim();
    final Future<bool> Function(String email, String password, bool rememberMe)?
        loginHandler = widget.onLogin;

    if (loginHandler != null) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final bool success = await loginHandler(
          email,
          _passwordController.text,
          _rememberMe,
        );
        if (!mounted) {
          return;
        }
        if (!success) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Incorrect email address or password. Please try again.';
          });
          return;
        }
      } catch (error) {
        if (!mounted) {
          return;
        }
        final String raw =
            error.toString().replaceFirst('Exception: ', '').trim();
        setState(() {
          _isLoading = false;
          _errorMessage =
              raw.isEmpty ? 'Unable to sign in. Please try again.' : raw;
        });
        return;
      }
    } else {
      DummyData.store.completePreviewSignIn(email: email);
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _isLoading = false;
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  void _navigateToForgotPassword() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.pushNamed(context, AppRoutes.forgotPassword);
  }

  void _navigateToSignUp() {
    FocusScope.of(context).unfocus();
    Navigator.pushNamed(context, AppRoutes.signup);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AuthBackground(
      heading: AppStrings.welcomeBack,
      subtitle: AppStrings.loginSubtitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CustomTextField(
              controller: _emailController,
              hintText: AppStrings.emailAddress,
              prefixIcon: Icons.person,
              prefixIconColor: AppColors.primaryBlue,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.email],
              onChanged: _clearErrorOnEdit,
              validator: AppValidators.validateEmail,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _passwordController,
              hintText: AppStrings.password,
              prefixIcon: Icons.lock,
              prefixIconColor: AppColors.navy,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.password],
              onChanged: _clearErrorOnEdit,
              validator: AppValidators.validatePassword,
              onFieldSubmitted: (_) => _handleLogin(),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Flexible(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() {
                        _rememberMe = !_rememberMe;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: _rememberMe
                                  ? AppColors.teal
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: _rememberMe
                                    ? AppColors.teal
                                    : AppColors.border,
                                width: 1.4,
                              ),
                            ),
                            child: _rememberMe
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: AppColors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              AppStrings.rememberMe,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.primaryText,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _navigateToForgotPassword,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.teal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    AppStrings.forgotPassword,
                    style: TextStyle(
                      color: AppColors.teal,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (_errorMessage != null) ...<Widget>[
              const SizedBox(height: 14),
              _AuthErrorBanner(message: _errorMessage!),
            ],
            const SizedBox(height: 22),
            CustomButton(
              label: AppStrings.login,
              icon: Icons.login_rounded,
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _handleLogin,
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  AppStrings.dontHaveAccount,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryText,
                    fontSize: 13.5,
                  ),
                ),
                GestureDetector(
                  onTap: _navigateToSignUp,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                    child: Text(
                      AppStrings.signUp,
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

class _AuthErrorBanner extends StatelessWidget {
  const _AuthErrorBanner({required this.message});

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
