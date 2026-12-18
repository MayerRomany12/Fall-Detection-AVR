import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../data/dummy_data.dart';
import '../../models/fall_event_model.dart';
import '../../models/sensor_model.dart';
import '../../models/user_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import 'widgets/acceleration_chart.dart';
import 'widgets/contacts_summary_card.dart';
import 'widgets/last_fall_card.dart';
import 'widgets/sensor_readings_card.dart';
import 'widgets/system_status_card.dart';

// Exact reference-matched Home Dashboard displaying branded header, welcome
// banner with wearable-safety illustration, dark System Status card, separate
// Sensor Readings and Acceleration Over Time cards, Last Fall Event, and
// Emergency Contacts summary over a layered curved healthcare backdrop.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.user,
    this.sensor,
    this.fallEvents,
    this.contactsCount,
    this.referenceTime,
    this.onManageContacts,
    this.onOpenAlerts,
    this.onOpenSettings,
    this.onOpenAlertDetails,
    this.onTabSelected,
  });

  final UserModel? user;
  final SensorModel? sensor;
  final List<FallEventModel>? fallEvents;
  final int? contactsCount;
  final DateTime? referenceTime;
  final VoidCallback? onManageContacts;
  final VoidCallback? onOpenAlerts;
  final VoidCallback? onOpenSettings;
  final ValueChanged<FallEventModel>? onOpenAlertDetails;
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context) {
    final bool usesPreviewStore = user == null &&
        sensor == null &&
        fallEvents == null &&
        contactsCount == null;

    if (!usesPreviewStore) {
      final List<FallEventModel> events =
          fallEvents ?? const <FallEventModel>[];
      return _buildScaffold(
        context,
        activeUser: user ?? DummyData.previewUser,
        activeSensor: sensor ?? const SensorModel(),
        events: events,
        totalContacts: contactsCount ?? 0,
      );
    }

    return ListenableBuilder(
      listenable: DummyData.store,
      builder: (BuildContext context, _) {
        final AppPreviewStore store = DummyData.store;
        return _buildScaffold(
          context,
          activeUser: store.user,
          activeSensor: store.sensor,
          events: store.fallEvents,
          totalContacts: store.contacts.length,
        );
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required UserModel activeUser,
    required SensorModel activeSensor,
    required List<FallEventModel> events,
    required int totalContacts,
  }) {
    final List<FallEventModel> sortedEvents = events
        .where((FallEventModel e) => e.eventType == 'Fall Detected')
        .toList()
      ..sort(
        (FallEventModel a, FallEventModel b) =>
            b.timestamp.compareTo(a.timestamp),
      );
    final FallEventModel? lastEvent =
        sortedEvents.isEmpty ? null : sortedEvents.first;
    final int attentionCount = sortedEvents
        .where((FallEventModel e) => e.status == FallEventStatus.needsAttention)
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _HomeReferenceBackgroundPainter(),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 98),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _TopBrandHeader(
                        attentionCount: attentionCount,
                        onOpenAlerts: onOpenAlerts ??
                            () => Navigator.pushReplacementNamed(
                                  context,
                                  AppRoutes.alerts,
                                ),
                        onOpenSettings: onOpenSettings ??
                            () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.settings,
                                ),
                      ),
                      const SizedBox(height: 12),
                      _WelcomeSection(fullName: activeUser.fullName),
                      SystemStatusCard(
                        sensor: activeSensor,
                        referenceTime: referenceTime,
                      ),
                      const SizedBox(height: 14),
                      SensorReadingsCard(
                        sensor: activeSensor,
                        referenceTime: referenceTime,
                      ),
                      const SizedBox(height: 14),
                      AccelerationChart(
                        samples: activeSensor.recentSamples,
                        hasRecentData: activeSensor.hasRecentData(
                          referenceTime: referenceTime,
                        ),
                      ),
                      const SizedBox(height: 14),
                      LastFallCard(
                        lastEvent: lastEvent,
                        onTap: lastEvent == null
                            ? null
                            : () {
                                if (onOpenAlertDetails != null) {
                                  onOpenAlertDetails!(lastEvent);
                                } else {
                                  Navigator.pushNamed(
                                    context,
                                    AppRoutes.alertDetails,
                                    arguments: lastEvent,
                                  );
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      ContactsSummaryCard(
                        contactCount: totalContacts,
                        onManageContacts: onManageContacts ??
                            () => Navigator.pushReplacementNamed(
                                  context,
                                  AppRoutes.contacts,
                                ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        alertCount: attentionCount,
        onTap: onTabSelected,
      ),
    );
  }
}

class _TopBrandHeader extends StatelessWidget {
  const _TopBrandHeader({
    required this.attentionCount,
    required this.onOpenAlerts,
    required this.onOpenSettings,
  });

  final int attentionCount;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 64,
            height: 44,
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Image.asset(
              AppAssets.appLogo,
              width: 56,
              height: 40,
              fit: BoxFit.contain,
              semanticLabel: AppStrings.logoSemanticLabel,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'FALL\nDETECTION',
                maxLines: 2,
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.04,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: 2),
              Text(
                AppStrings.appTagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 9.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _CircularHeaderButton(
          tooltip: AppStrings.notificationsTooltip,
          onPressed: onOpenAlerts,
          icon: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.navy,
                size: 22,
              ),
              if (attentionCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 8.5,
                    height: 8.5,
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surface,
                        width: 1.3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _CircularHeaderButton(
          tooltip: AppStrings.settingsTooltip,
          onPressed: onOpenSettings,
          icon: const Icon(
            Icons.settings_outlined,
            color: AppColors.navy,
            size: 22,
          ),
        ),
      ],
    );
  }
}

class _CircularHeaderButton extends StatelessWidget {
  const _CircularHeaderButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        icon: icon,
      ),
    );
  }
}

class _WelcomeSection extends StatelessWidget {
  const _WelcomeSection({required this.fullName});

  final String fullName;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14, right: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${AppStrings.homeGreetingPrefix}$fullName!',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  AppStrings.homeDashboardSubtitle,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(
          width: 112,
          height: 86,
          child: CustomPaint(
            painter: _ElderlySafetyIllustrationPainter(),
          ),
        ),
      ],
    );
  }
}

// Recreates the exact decorative top-right Navy/Teal curved blobs and subtle
// bottom corner waves seen in the reference Home Dashboard.
class _HomeReferenceBackgroundPainter extends CustomPainter {
  const _HomeReferenceBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Soft top gradient base from pure white into background #F4F7FA.
    final Paint baseWash = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: <double>[0.0, 0.28, 1.0],
        colors: <Color>[
          AppColors.surface,
          AppColors.background,
          AppColors.background,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), baseWash);

    // Subtle top-left curved wash behind logo.
    final Paint topLeftWash = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.045)
      ..style = PaintingStyle.fill;
    final Path topLeftPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.42, 0)
      ..cubicTo(w * 0.34, h * 0.09, w * 0.14, h * 0.12, 0, h * 0.14)
      ..close();
    canvas.drawPath(topLeftPath, topLeftWash);

    // Back vibrant teal curved rim on the top-right.
    final Paint topRightTeal = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          AppColors.teal.withValues(alpha: 0.45),
          AppColors.teal.withValues(alpha: 0.72),
        ],
      ).createShader(Rect.fromLTWH(w * 0.45, 0, w * 0.55, h * 0.28));
    final Path topTealPath = Path()
      ..moveTo(w * 0.50, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.25)
      ..cubicTo(w * 0.62, h * 0.24, w * 0.46, h * 0.11, w * 0.50, 0)
      ..close();
    canvas.drawPath(topTealPath, topRightTeal);

    // Foreground deep Navy -> Primary Blue curved blob on top-right.
    final Paint topRightNavy = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[
          AppColors.navy,
          AppColors.primaryBlue,
        ],
      ).createShader(Rect.fromLTWH(w * 0.52, 0, w * 0.48, h * 0.25));
    final Path topNavyPath = Path()
      ..moveTo(w * 0.58, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.23)
      ..cubicTo(w * 0.68, h * 0.21, w * 0.53, h * 0.09, w * 0.58, 0)
      ..close();
    canvas.drawPath(topNavyPath, topRightNavy);

    // Bottom corner waves peeking neatly behind the rounded BottomNavBar.
    final Paint bottomLeftTeal = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    final Path bottomLeftPath = Path()
      ..moveTo(0, h - 108)
      ..cubicTo(w * 0.18, h - 84, w * 0.28, h - 38, w * 0.36, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomLeftPath, bottomLeftTeal);

    final Paint bottomRightTeal = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final Path bottomRightTealPath = Path()
      ..moveTo(w * 0.72, h)
      ..cubicTo(w * 0.80, h - 42, w * 0.90, h - 84, w, h - 106)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(bottomRightTealPath, bottomRightTeal);

    final Paint bottomRightNavy = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[AppColors.primaryBlue, AppColors.navy],
      ).createShader(Rect.fromLTWH(w * 0.74, h - 94, w * 0.26, 94));
    final Path bottomRightNavyPath = Path()
      ..moveTo(w * 0.78, h)
      ..cubicTo(w * 0.85, h - 32, w * 0.92, h - 66, w, h - 86)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(bottomRightNavyPath, bottomRightNavy);
  }

  @override
  bool shouldRepaint(covariant _HomeReferenceBackgroundPainter oldDelegate) =>
      false;
}

// Vector illustration of an elderly person wearing a lanyard safety pendant
// with a teal-navy checkmark shield sitting above the System Status card.
class _ElderlySafetyIllustrationPainter extends CustomPainter {
  const _ElderlySafetyIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Soft pale-blue botanical leaf silhouettes behind the character.
    final Paint leafPaint = Paint()
      ..color = const Color(0xFFD6E5EE).withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;
    final Path leaf1 = Path()
      ..moveTo(w * 0.14, h)
      ..quadraticBezierTo(w * 0.02, h * 0.62, w * 0.18, h * 0.50)
      ..quadraticBezierTo(w * 0.32, h * 0.64, w * 0.28, h)
      ..close();
    canvas.drawPath(leaf1, leafPaint);

    final Path leaf2 = Path()
      ..moveTo(w * 0.26, h)
      ..quadraticBezierTo(w * 0.22, h * 0.44, w * 0.36, h * 0.36)
      ..quadraticBezierTo(w * 0.44, h * 0.56, w * 0.38, h)
      ..close();
    canvas.drawPath(leaf2, leafPaint);

    // Navy sweater torso resting flush on the bottom edge (SystemStatusCard top).
    final double cx = w * 0.48;
    final Paint sweaterPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFF23476B), AppColors.navy],
      ).createShader(Rect.fromLTWH(cx - 28, h * 0.58, 56, h * 0.42));
    final Path torsoPath = Path()
      ..moveTo(cx - 27, h)
      ..cubicTo(cx - 27, h * 0.66, cx - 14, h * 0.61, cx, h * 0.61)
      ..cubicTo(cx + 14, h * 0.61, cx + 27, h * 0.66, cx + 27, h)
      ..close();
    canvas.drawPath(torsoPath, sweaterPaint);

    // White collar + lanyard cord + wearable pendant on chest.
    final Paint collarPaint = Paint()
      ..color = const Color(0xFFE6EEF4)
      ..style = PaintingStyle.fill;
    final Path collarPath = Path()
      ..moveTo(cx - 10, h * 0.61)
      ..lineTo(cx, h * 0.72)
      ..lineTo(cx + 10, h * 0.61)
      ..close();
    canvas.drawPath(collarPath, collarPaint);

    final Paint cordPaint = Paint()
      ..color = const Color(0xFF0E2038)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final Path cordPath = Path()
      ..moveTo(cx - 9, h * 0.62)
      ..lineTo(cx, h * 0.80)
      ..lineTo(cx + 9, h * 0.62);
    canvas.drawPath(cordPath, cordPaint);

    final RRect pendantRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, h * 0.85), width: 10, height: 12),
      const Radius.circular(3),
    );
    canvas.drawRRect(pendantRect, Paint()..color = AppColors.surface);
    canvas.drawCircle(
      Offset(cx, h * 0.85),
      2.2,
      Paint()..color = AppColors.teal,
    );

    // Neck & face.
    final Paint skinPaint = Paint()
      ..color = const Color(0xFFF6C7B3)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, h * 0.59), width: 10, height: 10),
      skinPaint,
    );

    // Fluffy white hair back + head.
    final Paint hairPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx - 10, h * 0.34), 9.5, hairPaint);
    canvas.drawCircle(Offset(cx + 10, h * 0.34), 9.5, hairPaint);
    canvas.drawCircle(Offset(cx, h * 0.28), 12.5, hairPaint);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.42), width: 25, height: 28),
      skinPaint,
    );

    // Top hair wave.
    final Path hairTop = Path()
      ..moveTo(cx - 13, h * 0.37)
      ..cubicTo(cx - 12, h * 0.21, cx + 12, h * 0.21, cx + 13, h * 0.37)
      ..quadraticBezierTo(cx, h * 0.30, cx - 13, h * 0.37)
      ..close();
    canvas.drawPath(hairTop, hairPaint);

    // Rosy cheeks + round glasses + gentle smile.
    final Paint cheekPaint = Paint()
      ..color = const Color(0xFFEE9E93).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(cx - 7, h * 0.46), 2.8, cheekPaint);
    canvas.drawCircle(Offset(cx + 7, h * 0.46), 2.8, cheekPaint);

    final Paint glassesPaint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawCircle(Offset(cx - 5, h * 0.41), 4.0, glassesPaint);
    canvas.drawCircle(Offset(cx + 5, h * 0.41), 4.0, glassesPaint);
    canvas.drawLine(
      Offset(cx - 1, h * 0.41),
      Offset(cx + 1, h * 0.41),
      glassesPaint,
    );

    final Paint eyePaint = Paint()..color = AppColors.navy;
    canvas.drawCircle(Offset(cx - 5, h * 0.41), 1.1, eyePaint);
    canvas.drawCircle(Offset(cx + 5, h * 0.41), 1.1, eyePaint);

    final Paint smilePaint = Paint()
      ..color = const Color(0xFFB56A5C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, h * 0.49), width: 7, height: 4),
      0.15,
      2.84,
      false,
      smilePaint,
    );

    // Teal-to-Navy safety shield badge floating beside the shoulder.
    final double sx = w * 0.82;
    final double sy = h * 0.47;
    final Path shieldPath = Path()
      ..moveTo(sx, sy - 16)
      ..lineTo(sx + 13, sy - 11)
      ..lineTo(sx + 13, sy - 1)
      ..cubicTo(sx + 13, sy + 9, sx + 5, sy + 15, sx, sy + 18)
      ..cubicTo(sx - 5, sy + 15, sx - 13, sy + 9, sx - 13, sy - 1)
      ..lineTo(sx - 13, sy - 11)
      ..close();
    final Paint shieldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[AppColors.teal, Color(0xFF157B7B)],
      ).createShader(Rect.fromCenter(center: Offset(sx, sy), width: 26, height: 34));
    canvas.drawPath(shieldPath, shieldPaint);

    final Paint checkPaint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Path checkPath = Path()
      ..moveTo(sx - 5, sy + 1)
      ..lineTo(sx - 1.5, sy + 5)
      ..lineTo(sx + 6, sy - 4);
    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _ElderlySafetyIllustrationPainter oldDelegate) =>
      false;
}
