import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/fall_event_model.dart';

// Reference-matched Last Fall Event card featuring a soft coral-pink gradient,
// solid red warning icon, event date/time, Needs Attention pill, decorative fall
// silhouette, and circular white chevron button.
class LastFallCard extends StatelessWidget {
  const LastFallCard({
    super.key,
    required this.lastEvent,
    this.onTap,
  });

  final FallEventModel? lastEvent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final FallEventModel? event = lastEvent;

    if (event == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              Color(0xFFF3FBF7),
              AppColors.successBackground,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.success.withValues(alpha: 0.22),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Row(
          children: <Widget>[
            Icon(
              Icons.verified_user_rounded,
              color: AppColors.success,
              size: 36,
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    AppStrings.lastFallEventTitle,
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    AppStrings.noFallEventsRecorded,
                    style: TextStyle(
                      color: AppColors.success,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final bool needsAttention = event.status == FallEventStatus.needsAttention;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            Color(0xFFFFF5F5),
            Color(0xFFFCDDDD),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.18),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.danger.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              const Positioned(
                right: 52,
                top: 0,
                bottom: 0,
                width: 88,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _FallWatermarkPainter(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.warning_rounded,
                      color: AppColors.danger,
                      size: 40,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            AppStrings.lastFallEventTitle,
                            style: TextStyle(
                              color: AppColors.navy,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 13.5,
                                    color: AppColors.primaryBlue,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    DateFormatter.formatDate(event.timestamp),
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.access_time_rounded,
                                    size: 14,
                                    color: AppColors.primaryBlue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormatter.formatTime(event.timestamp),
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: needsAttention
                                  ? const Color(0xFFF4B9BB)
                                  : AppColors.neutralBackground,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              event.status.label,
                              style: TextStyle(
                                color: needsAttention
                                    ? const Color(0xFFA62025)
                                    : AppColors.navy,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: AppColors.navy.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.navy,
                        size: 21,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallWatermarkPainter extends CustomPainter {
  const _FallWatermarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint softBg = Paint()
      ..color = AppColors.danger.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.55, size.height * 0.50), 38, softBg);

    final Paint silhouette = Paint()
      ..color = AppColors.danger.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    final Paint limb = Paint()
      ..color = AppColors.danger.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double cx = size.width * 0.36;
    final double cy = size.height * 0.44;

    canvas.drawCircle(Offset(cx - 10, cy - 12), 6.0, silhouette);

    final Path body = Path()
      ..moveTo(cx - 4, cy - 4)
      ..lineTo(cx + 12, cy + 12)
      ..lineTo(cx + 28, cy + 4)
      ..lineTo(cx + 34, cy + 20);
    canvas.drawPath(body, limb);

    canvas.drawLine(
      Offset(cx - 2, cy),
      Offset(cx - 16, cy + 14),
      limb..strokeWidth = 4.5,
    );
    canvas.drawLine(
      Offset(cx + 6, cy + 8),
      Offset(cx + 18, cy + 24),
      limb,
    );

    final Paint motion = Paint()
      ..color = AppColors.danger.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx - 2, cy + 18), width: 22, height: 12),
      0.3,
      math.pi * 0.75,
      false,
      motion,
    );
  }

  @override
  bool shouldRepaint(covariant _FallWatermarkPainter oldDelegate) => false;
}
