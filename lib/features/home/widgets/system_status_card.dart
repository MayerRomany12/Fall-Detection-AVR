import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/sensor_model.dart';

// Exact reference-matched dark Navy-to-Teal gradient System Status hero card.
// Displays Current Status (Normal / Fall Detected / No Recent Data),
// Device connection state (Connected / Disconnected), and Last Data Received.
class SystemStatusCard extends StatelessWidget {
  const SystemStatusCard({
    super.key,
    required this.sensor,
    this.referenceTime,
  });

  final SensorModel sensor;
  final DateTime? referenceTime;

  @override
  Widget build(BuildContext context) {
    final SystemMonitoringStatus status = sensor.resolveStatus(
      referenceTime: referenceTime,
    );
    final _SystemStatusAppearance appearance =
        _SystemStatusAppearance.fromStatus(status);
    final bool isConnected = sensor.isConnected;
    final String lastDataShort = DateFormatter.formatShortRelative(
      sensor.lastDataReceived,
      referenceTime: referenceTime,
    );

    return Container(
      decoration: BoxDecoration(
        gradient: appearance.cardGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: appearance.shadowColor.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _StatusEcgWatermarkPainter(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    _StatusCircleOrb(
                      icon: appearance.icon,
                      gradientColors: appearance.orbGradient,
                      ringColor: appearance.orbRingColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 10,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            AppStrings.systemStatusTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              appearance.statusLabel,
                              maxLines: 1,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                height: 1.08,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            appearance.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.78),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      color: AppColors.white.withValues(alpha: 0.18),
                    ),
                    Expanded(
                      flex: 11,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _RightStatusRow(
                            icon: isConnected
                                ? Icons.sensors_rounded
                                : Icons.sensors_off_rounded,
                            iconBg: isConnected
                                ? const Color(0xFF2876A3)
                                : AppColors.neutral.withValues(alpha: 0.45),
                            label: AppStrings.deviceLabel,
                            value: isConnected
                                ? AppStrings.deviceConnected
                                : AppStrings.deviceDisconnected,
                            trailingDotColor:
                                isConnected ? const Color(0xFF34D399) : null,
                          ),
                          const SizedBox(height: 11),
                          _RightStatusRow(
                            icon: Icons.schedule_rounded,
                            iconBg: AppColors.teal.withValues(alpha: 0.35),
                            label: '${AppStrings.lastDataReceivedLabel}:',
                            shortLabel: 'Last Data:',
                            value: lastDataShort,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SystemStatusAppearance {
  const _SystemStatusAppearance({
    required this.statusLabel,
    required this.subtitle,
    required this.icon,
    required this.cardGradient,
    required this.orbGradient,
    required this.orbRingColor,
    required this.shadowColor,
  });

  final String statusLabel;
  final String subtitle;
  final IconData icon;
  final Gradient cardGradient;
  final List<Color> orbGradient;
  final Color orbRingColor;
  final Color shadowColor;

  static _SystemStatusAppearance fromStatus(SystemMonitoringStatus status) {
    switch (status) {
      case SystemMonitoringStatus.normal:
        return const _SystemStatusAppearance(
          statusLabel: AppStrings.statusNormal,
          subtitle: 'Everything is working properly',
          icon: Icons.check_rounded,
          cardGradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            stops: <double>[0.0, 0.48, 0.84, 1.0],
            colors: <Color>[
              AppColors.navy,
              Color(0xFF1F6B7E),
              Color(0xFF2B8D8D),
              AppColors.primaryBlue,
            ],
          ),
          orbGradient: <Color>[Color(0xFF4ADE80), AppColors.success],
          orbRingColor: Color(0xFF86EFAC),
          shadowColor: AppColors.navy,
        );
      case SystemMonitoringStatus.fallDetected:
        return const _SystemStatusAppearance(
          statusLabel: AppStrings.statusFallDetected,
          subtitle: 'Immediate attention required',
          icon: Icons.warning_amber_rounded,
          cardGradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            stops: <double>[0.0, 0.55, 1.0],
            colors: <Color>[
              Color(0xFF641822),
              Color(0xFFB3262E),
              AppColors.danger,
            ],
          ),
          orbGradient: <Color>[Color(0xFFFF7A7E), AppColors.danger],
          orbRingColor: Color(0xFFFCA5A5),
          shadowColor: AppColors.danger,
        );
      case SystemMonitoringStatus.noRecentData:
        return const _SystemStatusAppearance(
          statusLabel: AppStrings.statusNoRecentData,
          subtitle: 'Waiting for recent UART data',
          icon: Icons.sensors_off_rounded,
          cardGradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: <Color>[
              AppColors.navy,
              AppColors.primaryBlue,
              Color(0xFF3A6A84),
            ],
          ),
          orbGradient: <Color>[Color(0xFFA0AEC0), AppColors.neutral],
          orbRingColor: Color(0xFFCBD5E1),
          shadowColor: AppColors.navy,
        );
    }
  }
}

class _StatusCircleOrb extends StatelessWidget {
  const _StatusCircleOrb({
    required this.icon,
    required this.gradientColors,
    required this.ringColor,
  });

  final IconData icon;
  final List<Color> gradientColors;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ringColor.withValues(alpha: 0.35),
        border: Border.all(
          color: ringColor.withValues(alpha: 0.72),
          width: 2.5,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: gradientColors.last.withValues(alpha: 0.40),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
        ),
        child: Icon(
          icon,
          color: AppColors.white,
          size: 28,
        ),
      ),
    );
  }
}

class _RightStatusRow extends StatelessWidget {
  const _RightStatusRow({
    required this.icon,
    required this.iconBg,
    required this.label,
    required this.value,
    this.shortLabel,
    this.trailingDotColor,
  });

  final IconData icon;
  final Color iconBg;
  final String label;
  final String? shortLabel;
  final String value;
  final Color? trailingDotColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 23,
          height: 23,
          decoration: BoxDecoration(
            color: iconBg,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Icon(icon, size: 13, color: AppColors.white),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                shortLabel ?? label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.75),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                children: <Widget>[
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (trailingDotColor != null) ...<Widget>[
                    const SizedBox(width: 4),
                    Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: BoxDecoration(
                        color: trailingDotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusEcgWatermarkPainter extends CustomPainter {
  const _StatusEcgWatermarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint glowPaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.56, h * 0.20), h * 0.52, glowPaint);

    final Paint ecgPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double y = h * 0.64;
    final Path path = Path()
      ..moveTo(0, y)
      ..lineTo(w * 0.14, y)
      ..lineTo(w * 0.18, y - 10)
      ..lineTo(w * 0.22, y + 12)
      ..lineTo(w * 0.26, y - 16)
      ..lineTo(w * 0.30, y + 8)
      ..lineTo(w * 0.34, y)
      ..lineTo(w * 0.58, y);
    canvas.drawPath(path, ecgPaint);
  }

  @override
  bool shouldRepaint(covariant _StatusEcgWatermarkPainter oldDelegate) => false;
}
