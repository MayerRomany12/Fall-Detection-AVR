import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/healthcare_card.dart';

// Reference-matched Change Password screen with curved Navy header, 3 clean password
// inputs with show/hide controls, live Password Requirements card, Save Changes button,
// and bottom security padlock-shield botanical illustration.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({
    super.key,
    this.onChangePassword,
  });

  // Separated callback for Firebase Auth or backend password update logic.
  // When null, validation runs without pretending the password was changed.
  final Future<void> Function(String currentPassword, String newPassword)?
      onChangePassword;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;
  bool _isSuccess = false;
  String? _statusMessage;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveChanges() async {
    if (_isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final Future<void> Function(String currentPassword, String newPassword)?
        handler = widget.onChangePassword;

    if (handler == null) {
      setState(() {
        _isLoading = false;
        _isSuccess = false;
        _statusMessage = AppStrings.changePasswordNotConfiguredMessage;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _isSuccess = false;
      _statusMessage = null;
    });

    try {
      await handler(
        _currentPasswordController.text,
        _newPasswordController.text,
      );
      if (!mounted) {
        return;
      }
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() {
        _isLoading = false;
        _isSuccess = true;
        _statusMessage = AppStrings.changePasswordSuccessMessage;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      final String raw =
          error.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _isLoading = false;
        _isSuccess = false;
        _statusMessage =
            raw.isEmpty ? AppStrings.changePasswordFailedMessage : raw;
      });
    }
  }

  void _onFieldUpdated(String _) {
    setState(() {
      if (_statusMessage != null) {
        _statusMessage = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool hasStatusMessage =
        _statusMessage != null && _statusMessage!.isNotEmpty;
    final bool isNotConfigured = widget.onChangePassword == null && !_isSuccess;

    final String currentText = _currentPasswordController.text;
    final String newText = _newPasswordController.text;
    final String confirmText = _confirmPasswordController.text;

    final bool meetsLength = newText.length >= 6;
    final bool isDifferent = newText.isNotEmpty && newText != currentText;
    final bool matchesConfirm = newText.isNotEmpty && newText == confirmText;

    return Scaffold(
      body: LightWaveBackdrop(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppConstants.paddingLarge),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 24).clamp(0.0, 4000.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const NavyCurvedHeader(
                          title: AppStrings.changePasswordTitle,
                          bottomPadding: 20,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.paddingMedium,
                            12,
                            AppConstants.paddingMedium,
                            0,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    CustomTextField(
                                      controller: _currentPasswordController,
                                      hintText: AppStrings.currentPassword,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      prefixIconColor: AppColors.navy,
                                      isPassword: true,
                                      textInputAction: TextInputAction.next,
                                      onChanged: _onFieldUpdated,
                                      validator: (String? value) =>
                                          AppValidators.validateRequired(
                                        value,
                                        fieldName: AppStrings.currentPassword,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    CustomTextField(
                                      controller: _newPasswordController,
                                      hintText: AppStrings.newPassword,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      prefixIconColor: AppColors.primaryBlue,
                                      isPassword: true,
                                      textInputAction: TextInputAction.next,
                                      onChanged: _onFieldUpdated,
                                      validator: (String? value) =>
                                          AppValidators.validateNewPassword(
                                        value,
                                        _currentPasswordController.text,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    CustomTextField(
                                      controller: _confirmPasswordController,
                                      hintText: AppStrings.confirmNewPassword,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      prefixIconColor: AppColors.teal,
                                      isPassword: true,
                                      textInputAction: TextInputAction.done,
                                      onChanged: _onFieldUpdated,
                                      onFieldSubmitted: (_) =>
                                          _handleSaveChanges(),
                                      validator: (String? value) =>
                                          AppValidators.validateConfirmPassword(
                                        value,
                                        _newPasswordController.text,
                                        fieldName:
                                            AppStrings.confirmNewPassword,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    _PasswordRequirementsCard(
                                      textTheme: textTheme,
                                      meetsLength: meetsLength,
                                      isDifferent: isDifferent,
                                      matchesConfirm: matchesConfirm,
                                    ),
                                    if (hasStatusMessage) ...<Widget>[
                                      const SizedBox(height: 14),
                                      _StatusNoticeBanner(
                                        message: _statusMessage!,
                                        isSuccess: _isSuccess,
                                        isWarning: isNotConfigured,
                                      ),
                                    ],
                                    const SizedBox(height: 18),
                                    CustomButton(
                                      label: AppStrings.saveChanges,
                                      isLoading: _isLoading,
                                      onPressed: _handleSaveChanges,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 18, bottom: 4),
                      child: _SecurityShieldIllustration(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PasswordRequirementsCard extends StatelessWidget {
  const _PasswordRequirementsCard({
    required this.textTheme,
    required this.meetsLength,
    required this.isDifferent,
    required this.matchesConfirm,
  });

  final TextTheme textTheme;
  final bool meetsLength;
  final bool isDifferent;
  final bool matchesConfirm;

  @override
  Widget build(BuildContext context) {
    return HealthcareCard(
      borderRadius: AppConstants.radiusLarge,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          const Color(0xFFE9F8F5),
          AppColors.teal.withValues(alpha: 0.14),
        ],
      ),
      borderColor: AppColors.teal.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            AppStrings.passwordRequirementsTitle,
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.navy,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _RequirementItem(
            label: AppStrings.reqMinLength,
            satisfied: meetsLength,
          ),
          const SizedBox(height: 6),
          _RequirementItem(
            label: AppStrings.reqDifferentPassword,
            satisfied: isDifferent,
          ),
          const SizedBox(height: 6),
          _RequirementItem(
            label: AppStrings.reqConfirmMatch,
            satisfied: matchesConfirm,
          ),
        ],
      ),
    );
  }
}

class _RequirementItem extends StatelessWidget {
  const _RequirementItem({
    required this.label,
    required this.satisfied,
  });

  final String label;
  final bool satisfied;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          satisfied
              ? Icons.check_circle_rounded
              : Icons.check_circle_outline_rounded,
          color: satisfied ? AppColors.success : AppColors.neutral,
          size: 18,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: satisfied ? AppColors.primaryText : AppColors.secondaryText,
              fontSize: 12.8,
              fontWeight: satisfied ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusNoticeBanner extends StatelessWidget {
  const _StatusNoticeBanner({
    required this.message,
    required this.isSuccess,
    required this.isWarning,
  });

  final String message;
  final bool isSuccess;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final Color foreground = isSuccess
        ? AppColors.success
        : (isWarning ? AppColors.warning : AppColors.danger);
    final Color background = isSuccess
        ? AppColors.successBackground
        : (isWarning ? AppColors.warningBackground : AppColors.dangerBackground);
    final IconData icon = isSuccess
        ? Icons.check_circle_outline_rounded
        : (isWarning ? Icons.info_outline_rounded : Icons.error_outline_rounded);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        border: Border.all(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: foreground,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Reference bottom padlock-and-shield security illustration with soft leaves.
class _SecurityShieldIllustration extends StatelessWidget {
  const _SecurityShieldIllustration();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 170,
        height: 86,
        child: CustomPaint(
          painter: const _SecurityBotanicalPainter(),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Icon(
                  Icons.shield_rounded,
                  size: 62,
                  color: AppColors.primaryBlue.withValues(alpha: 0.85),
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Icon(
                    Icons.lock_rounded,
                    size: 24,
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecurityBotanicalPainter extends CustomPainter {
  const _SecurityBotanicalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 + 4;

    final Paint halo = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(cx, cy), 40, halo);

    final Paint leafTeal = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.25);
    final Paint leafBlue = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.16);

    void drawLeaf(Offset anchor, double angle, Size leafSize, Paint paint) {
      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.rotate(angle);
      final Rect rect = Rect.fromCenter(
        center: Offset.zero,
        width: leafSize.width,
        height: leafSize.height,
      );
      canvas.drawOval(rect, paint);
      canvas.restore();
    }

    drawLeaf(Offset(cx - 46, cy + 16), -0.55, const Size(16, 34), leafTeal);
    drawLeaf(Offset(cx - 58, cy + 24), -0.85, const Size(13, 26), leafBlue);
    drawLeaf(Offset(cx + 46, cy + 16), 0.55, const Size(16, 34), leafTeal);
    drawLeaf(Offset(cx + 58, cy + 24), 0.85, const Size(13, 26), leafBlue);
  }

  @override
  bool shouldRepaint(covariant _SecurityBotanicalPainter oldDelegate) => false;
}
