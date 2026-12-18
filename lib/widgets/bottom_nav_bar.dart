import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/routes/app_routes.dart';

// Reference-matched 4-tab rounded bottom navigation bar with teal active icon,
// label, bottom indicator bar, and red badge count on Alerts.
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    this.alertCount = 0,
    this.onTap,
  });

  final int currentIndex;
  final int alertCount;
  final ValueChanged<int>? onTap;

  static const List<String> _tabRoutes = <String>[
    AppRoutes.home,
    AppRoutes.contacts,
    AppRoutes.alerts,
    AppRoutes.history,
  ];

  void _handleDefaultNavigation(BuildContext context, int index) {
    if (index == currentIndex || index < 0 || index >= _tabRoutes.length) {
      return;
    }
    Navigator.pushReplacementNamed(context, _tabRoutes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final int activeIndex = currentIndex.clamp(0, _tabRoutes.length - 1);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: const Border(
          top: BorderSide(
            color: AppColors.border,
            width: 0.8,
          ),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: <Widget>[
              _NavTabItem(
                label: AppStrings.navHome,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                isSelected: activeIndex == 0,
                onTap: () => _dispatchTap(context, 0),
              ),
              _NavTabItem(
                label: AppStrings.navContacts,
                icon: Icons.group_outlined,
                activeIcon: Icons.group_rounded,
                isSelected: activeIndex == 1,
                onTap: () => _dispatchTap(context, 1),
              ),
              _NavTabItem(
                label: AppStrings.navAlerts,
                icon: Icons.notifications_rounded,
                activeIcon: Icons.notifications_rounded,
                isSelected: activeIndex == 2,
                badgeCount: alertCount,
                onTap: () => _dispatchTap(context, 2),
              ),
              _NavTabItem(
                label: AppStrings.navHistory,
                icon: Icons.history_rounded,
                activeIcon: Icons.history_rounded,
                isSelected: activeIndex == 3,
                onTap: () => _dispatchTap(context, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dispatchTap(BuildContext context, int index) {
    if (onTap != null) {
      onTap!(index);
    } else {
      _handleDefaultNavigation(context, index);
    }
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final Color iconColor = isSelected ? AppColors.teal : const Color(0xFF4F647B);
    final Color labelColor = isSelected ? AppColors.teal : AppColors.primaryText;

    Widget iconWidget = Icon(
      isSelected ? activeIcon : icon,
      size: 24,
      color: iconColor,
    );

    if (badgeCount > 0) {
      iconWidget = Badge(
        backgroundColor: AppColors.danger,
        textColor: AppColors.white,
        label: Text(
          badgeCount > 9 ? '9+' : '$badgeCount',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        ),
        child: iconWidget,
      );
    }

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                iconWidget,
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: isSelected ? 26 : 0,
                  height: 3,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.teal : AppColors.transparent,
                    borderRadius: BorderRadius.circular(2),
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
