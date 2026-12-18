import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../data/dummy_data.dart';
import '../../models/user_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/healthcare_card.dart';

// Reference-matched Settings screen featuring curved Navy header,
// Account Information card, Security card with Change Password navigation,
// Log Out action card with confirmation dialog, and BottomNavBar.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.user,
    this.onChangePassword,
    this.onLogOut,
    this.onTabSelected,
  });

  final UserModel? user;
  final VoidCallback? onChangePassword;
  final VoidCallback? onLogOut;
  final ValueChanged<int>? onTabSelected;

  static const List<String> _tabRoutes = <String>[
    AppRoutes.home,
    AppRoutes.contacts,
    AppRoutes.alerts,
    AppRoutes.history,
  ];

  @override
  Widget build(BuildContext context) {
    if (user != null) {
      return _buildScaffold(
        context,
        activeUser: user!,
        alertCount: DummyData.store.attentionAlerts.length,
      );
    }

    return ListenableBuilder(
      listenable: DummyData.store,
      builder: (BuildContext context, _) {
        return _buildScaffold(
          context,
          activeUser: DummyData.store.user,
          alertCount: DummyData.store.attentionAlerts.length,
        );
      },
    );
  }

  Future<void> _handleLogOut(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.logOutConfirmTitle),
          content: const Text(AppStrings.logOutConfirmMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
              ),
              child: const Text(AppStrings.logOut),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    if (onLogOut != null) {
      onLogOut!();
      return;
    }

    DummyData.store.logOutPreview();
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (Route<dynamic> route) => false,
    );
  }

  void _handleBottomTabTap(BuildContext context, int index) {
    if (onTabSelected != null) {
      onTabSelected!(index);
      return;
    }
    if (index < 0 || index >= _tabRoutes.length) {
      return;
    }
    Navigator.pushNamedAndRemoveUntil(
      context,
      _tabRoutes[index],
      (Route<dynamic> route) => false,
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required UserModel activeUser,
    required int alertCount,
  }) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: LightWaveBackdrop(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppConstants.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const NavyCurvedHeader(
                title: AppStrings.settingsTitle,
                bottomPadding: 20,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.paddingMedium,
                  10,
                  AppConstants.paddingMedium,
                  0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _SectionLabel(
                          title: AppStrings.accountInformationTitle,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 10),
                        HealthcareCard(
                          borderRadius: AppConstants.radiusLarge,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Column(
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: <Color>[
                                          AppColors.primaryBlue,
                                          AppColors.navy,
                                        ],
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.person_rounded,
                                      color: AppColors.white,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          AppStrings.fullName,
                                          style:
                                              textTheme.titleSmall?.copyWith(
                                            color: AppColors.navy,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          activeUser.fullName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              textTheme.bodyMedium?.copyWith(
                                            color: AppColors.secondaryText,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 22,
                                color: AppColors.border,
                              ),
                              Row(
                                children: <Widget>[
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryBlue
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Icon(
                                      Icons.mail_rounded,
                                      color: AppColors.primaryBlue,
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          AppStrings.emailAddress,
                                          style:
                                              textTheme.titleSmall?.copyWith(
                                            color: AppColors.navy,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          activeUser.email,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              textTheme.bodyMedium?.copyWith(
                                            color: AppColors.secondaryText,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        _SectionLabel(
                          title: AppStrings.securityTitle,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 10),
                        HealthcareCard(
                          borderRadius: AppConstants.radiusLarge,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          onTap: () {
                            if (onChangePassword != null) {
                              onChangePassword!();
                            } else {
                              Navigator.pushNamed(
                                context,
                                AppRoutes.changePassword,
                              );
                            }
                          },
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.navy.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.lock_rounded,
                                  color: AppColors.navy,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  AppStrings.changePasswordTitle,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: AppColors.navy,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.secondaryText,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        _SectionLabel(
                          title: AppStrings.accountActionsTitle,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 10),
                        HealthcareCard(
                          borderRadius: AppConstants.radiusLarge,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: <Color>[
                              AppColors.surface,
                              Color(0xFFFDF2F2),
                            ],
                          ),
                          borderColor: AppColors.danger.withValues(alpha: 0.18),
                          onTap: () => _handleLogOut(context),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.dangerBackground,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.logout_rounded,
                                  color: AppColors.danger,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  AppStrings.logOut,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: AppColors.danger,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: -1,
        alertCount: alertCount,
        onTap: (int index) => _handleBottomTabTap(context, index),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.textTheme,
  });

  final String title;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: textTheme.titleMedium?.copyWith(
        color: AppColors.navy,
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
