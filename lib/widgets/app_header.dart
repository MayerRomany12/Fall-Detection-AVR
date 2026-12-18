import 'package:material_ui/material_ui.dart';

import '../core/constants/app_assets.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_strings.dart';

// Reusable branded application header displaying the official logo and page title
// in a clean Light Modern Healthcare style consistent with the auth screens.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.title,
    this.subtitle,
    this.actions,
    this.leading,
    this.showLogo = true,
    this.automaticallyImplyLeading = true,
  });

  final String? title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showLogo;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 10);

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final bool hasTitle = title != null && title!.trim().isNotEmpty;
    final bool hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final bool canPop = ModalRoute.of(context)?.canPop ?? false;
    final bool showDefaultBack =
        leading == null && automaticallyImplyLeading && canPop;

    return AppBar(
      automaticallyImplyLeading: false,
      leading: leading ??
          (showDefaultBack
              ? Center(
                  child: IconButton(
                    tooltip: AppStrings.backAction,
                    onPressed: () => Navigator.maybePop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.background,
                      foregroundColor: AppColors.navy,
                      minimumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  ),
                )
              : null),
      toolbarHeight: preferredSize.height,
      titleSpacing: (leading == null && !showDefaultBack)
          ? AppConstants.paddingMedium
          : AppConstants.paddingSmall,
      title: Row(
        children: <Widget>[
          if (showLogo) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Image.asset(
                AppAssets.appLogo,
                height: hasTitle ? 32 : 38,
                fit: BoxFit.contain,
                semanticLabel: AppStrings.logoSemanticLabel,
              ),
            ),
            if (hasTitle) ...<Widget>[
              const SizedBox(width: 12),
              Container(
                width: 1,
                height: 24,
                color: AppColors.border,
              ),
              const SizedBox(width: 12),
            ],
          ],
          if (hasTitle)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.navy,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (hasSubtitle)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      actions: actions,
    );
  }
}
