import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../data/dummy_data.dart';
import '../../models/fall_event_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/healthcare_card.dart';
import 'widgets/alert_card.dart';

// Reference-matched Alerts screen featuring branded top header bar, active fall alert cards
// needing attention, bell + botanical illustration with Stay Safe tagline, and BottomNavBar.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({
    super.key,
    this.alerts,
    this.onOpenAlertDetails,
    this.onTabSelected,
  });

  final List<FallEventModel>? alerts;
  final ValueChanged<FallEventModel>? onOpenAlertDetails;
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    if (alerts != null) {
      return _buildScaffold(context, eventList: alerts!);
    }

    return ListenableBuilder(
      listenable: DummyData.store,
      builder: (BuildContext context, _) {
        return _buildScaffold(
          context,
          eventList: DummyData.store.attentionAlerts,
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required List<FallEventModel> eventList,
  }) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    // Strictly show only Fall Detected events needing attention.
    final List<FallEventModel> attentionEvents = eventList
        .where(
          (FallEventModel e) =>
              e.eventType == 'Fall Detected' &&
              e.status == FallEventStatus.needsAttention,
        )
        .toList(growable: false)
      ..sort(
        (FallEventModel a, FallEventModel b) =>
            b.timestamp.compareTo(a.timestamp),
      );

    return Scaffold(
      body: LightWaveBackdrop(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.paddingMedium,
                  10,
                  AppConstants.paddingMedium,
                  AppConstants.paddingMedium,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 640,
                      minHeight: (constraints.maxHeight - 26).clamp(0.0, 4000.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _AlertsBrandHeader(
                              hasUnreadAlerts: attentionEvents.isNotEmpty,
                              onSettingsTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.settings,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              AppStrings.alertsTitle,
                              style: textTheme.headlineSmall?.copyWith(
                                color: AppColors.navy,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.alertsSubtitle,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.secondaryText,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (attentionEvents.isEmpty)
                              _EmptyAlertsCard(textTheme: textTheme)
                            else
                              Column(
                                children: attentionEvents
                                    .map(
                                      (FallEventModel event) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: AlertCard(
                                          event: event,
                                          onTap: () {
                                            if (onOpenAlertDetails != null) {
                                              onOpenAlertDetails!(event);
                                            } else {
                                              Navigator.pushNamed(
                                                context,
                                                AppRoutes.alertDetails,
                                                arguments: event,
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    )
                                    .toList(growable: false),
                              ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 20, bottom: 8),
                          child: _AlertsBellIllustration(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 2,
        alertCount: attentionEvents.length,
        onTap: onTabSelected,
      ),
    );
  }
}

class _AlertsBrandHeader extends StatelessWidget {
  const _AlertsBrandHeader({
    required this.hasUnreadAlerts,
    required this.onSettingsTap,
  });

  final bool hasUnreadAlerts;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            AppAssets.appLogo,
            width: 42,
            height: 42,
            fit: BoxFit.contain,
            semanticLabel: AppStrings.logoSemanticLabel,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                AppStrings.appNameUppercase,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                  height: 1.05,
                ),
              ),
              SizedBox(height: 2),
              Text(
                AppStrings.appTagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _HeaderCircleAction(
          icon: Icons.notifications_none_rounded,
          tooltip: AppStrings.notificationsTooltip,
          showDot: hasUnreadAlerts,
          onTap: () {},
        ),
        const SizedBox(width: 8),
        _HeaderCircleAction(
          icon: Icons.settings_outlined,
          tooltip: AppStrings.settingsTooltip,
          onTap: onSettingsTap,
        ),
      ],
    );
  }
}

class _HeaderCircleAction extends StatelessWidget {
  const _HeaderCircleAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Icon(icon, color: AppColors.navy, size: 20),
                if (showDot)
                  const Positioned(
                    top: 8,
                    right: 9,
                    child: SizedBox(
                      width: 8,
                      height: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          shape: BoxShape.circle,
                        ),
                      ),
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

class _EmptyAlertsCard extends StatelessWidget {
  const _EmptyAlertsCard({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return HealthcareCard(
      borderRadius: AppConstants.radiusXLarge,
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.surface,
          AppColors.successBackground,
        ],
      ),
      borderColor: AppColors.success.withValues(alpha: 0.25),
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Column(
        children: <Widget>[
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.success,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.noAlertsYet,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.noAlertsSubtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

// Reference bell-and-botanical illustration with "Stay Safe & Be Well" label.
class _AlertsBellIllustration extends StatelessWidget {
  const _AlertsBellIllustration();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 170,
          height: 92,
          child: CustomPaint(
            painter: const _BellBotanicalPainter(),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Icon(
                  Icons.notifications_rounded,
                  size: 62,
                  color: AppColors.navy.withValues(alpha: 0.90),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          AppStrings.staySafeAndBeWell,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BellBotanicalPainter extends CustomPainter {
  const _BellBotanicalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 + 4;

    final Paint halo = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.08);
    canvas.drawCircle(Offset(cx, cy), 42, halo);

    final Paint leafTeal = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.24);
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

    drawLeaf(Offset(cx - 46, cy + 16), -0.55, const Size(18, 36), leafTeal);
    drawLeaf(Offset(cx - 60, cy + 26), -0.85, const Size(14, 28), leafBlue);
    drawLeaf(Offset(cx + 46, cy + 16), 0.55, const Size(18, 36), leafTeal);
    drawLeaf(Offset(cx + 60, cy + 26), 0.85, const Size(14, 28), leafBlue);
  }

  @override
  bool shouldRepaint(covariant _BellBotanicalPainter oldDelegate) => false;
}
