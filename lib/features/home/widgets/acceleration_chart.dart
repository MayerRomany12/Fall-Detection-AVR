import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../models/sensor_model.dart';

// Separate white Acceleration Over Time card matching the reference light grid,
// Last 30s / Last 60s pill selector, and smooth teal curve with light filled area.
class AccelerationChart extends StatefulWidget {
  const AccelerationChart({
    super.key,
    required this.samples,
    this.hasRecentData = true,
  });

  final List<AccelerationSample> samples;
  final bool hasRecentData;

  @override
  State<AccelerationChart> createState() => _AccelerationChartState();
}

class _AccelerationChartState extends State<AccelerationChart> {
  int _windowSeconds = 30;

  void _toggleWindow() {
    setState(() {
      _windowSeconds = _windowSeconds == 30 ? 60 : 30;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<AccelerationSample> filtered = widget.samples
        .where((AccelerationSample s) => s.secondsAgo <= _windowSeconds)
        .toList()
      ..sort(
        (AccelerationSample a, AccelerationSample b) =>
            b.secondsAgo.compareTo(a.secondsAgo),
      );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.055),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.show_chart_rounded,
                color: AppColors.primaryBlue,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  AppStrings.accelerationOverTimeTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _toggleWindow,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Last ${_windowSeconds}s',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: AppColors.secondaryText,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 138,
            width: double.infinity,
            child: !widget.hasRecentData || filtered.length < 2
                ? const Center(
                    child: Text(
                      AppStrings.sensorReadingsUnavailable,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                  )
                : CustomPaint(
                    size: Size.infinite,
                    painter: _LightAccelerationChartPainter(
                      samples: filtered,
                      windowSeconds: _windowSeconds,
                      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LightAccelerationChartPainter extends CustomPainter {
  const _LightAccelerationChartPainter({
    required this.samples,
    required this.windowSeconds,
    this.fontFamily,
  });

  final List<AccelerationSample> samples;
  final int windowSeconds;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.length < 2 || size.width <= 0 || size.height <= 0) {
      return;
    }

    const double leftGutter = 28.0;
    const double rightPadding = 8.0;
    const double topPadding = 8.0;
    const double bottomGutter = 22.0;

    final double plotWidth =
        math.max(1.0, size.width - leftGutter - rightPadding);
    final double plotHeight =
        math.max(1.0, size.height - topPadding - bottomGutter);

    final double maxObserved = samples
        .map((AccelerationSample s) => s.magnitude)
        .reduce(math.max);
    final double maxY = maxObserved > 15.0
        ? (maxObserved / 5.0).ceilToDouble() * 5.0
        : 15.0;
    const double minY = 0.0;

    final Paint gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.0;

    final TextPainter textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // Horizontal grid lines + Y-axis labels (0, 5, 10, 15).
    const int ySteps = 3;
    for (int i = 0; i <= ySteps; i++) {
      final double fraction = i / ySteps;
      final double y = topPadding + plotHeight * (1.0 - fraction);
      canvas.drawLine(
        Offset(leftGutter, y),
        Offset(leftGutter + plotWidth, y),
        gridPaint,
      );

      final int tickValue = (minY + (maxY - minY) * fraction).round();
      textPainter.text = TextSpan(
        text: '$tickValue',
        style: TextStyle(
          color: AppColors.primaryText,
          fontFamily: fontFamily,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          leftGutter - textPainter.width - 7,
          y - textPainter.height / 2,
        ),
      );
    }

    // Vertical grid lines + X-axis labels (0s, 5s, 10s, ..., 30s).
    const int xSteps = 6;
    for (int i = 0; i <= xSteps; i++) {
      final double fraction = i / xSteps;
      final double x = leftGutter + plotWidth * fraction;
      canvas.drawLine(
        Offset(x, topPadding),
        Offset(x, topPadding + plotHeight),
        gridPaint..color = AppColors.border.withValues(alpha: 0.65),
      );

      final int secLabel = (windowSeconds * fraction).round();
      textPainter.text = TextSpan(
        text: '${secLabel}s',
        style: TextStyle(
          color: AppColors.primaryText,
          fontFamily: fontFamily,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
        ),
      );
      textPainter.layout();
      final double dx = (x - textPainter.width / 2)
          .clamp(leftGutter - 6, size.width - textPainter.width);
      textPainter.paint(
        canvas,
        Offset(dx, topPadding + plotHeight + 6),
      );
    }

    final List<Offset> points = <Offset>[];
    for (final AccelerationSample sample in samples) {
      final double xRatio =
          1.0 - (sample.secondsAgo.clamp(0, windowSeconds) / windowSeconds);
      final double yRatio =
          ((sample.magnitude - minY) / (maxY - minY)).clamp(0.0, 1.0);
      final double x = leftGutter + plotWidth * xRatio;
      final double y = topPadding + plotHeight * (1.0 - yRatio);
      points.add(Offset(x, y));
    }

    final Path linePath = _buildSmoothPath(points);

    final Path fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, topPadding + plotHeight)
      ..lineTo(points.first.dx, topPadding + plotHeight)
      ..close();

    final Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.teal.withValues(alpha: 0.25),
          AppColors.teal.withValues(alpha: 0.03),
        ],
      ).createShader(
        Rect.fromLTWH(leftGutter, topPadding, plotWidth, plotHeight),
      );
    canvas.drawPath(fillPath, fillPaint);

    final Paint linePaint = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    final Paint dotHalo = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill;
    final Paint dotFill = Paint()
      ..color = AppColors.primaryBlue
      ..style = PaintingStyle.fill;

    canvas.drawCircle(points.last, 5.5, dotHalo);
    canvas.drawCircle(points.last, 3.8, dotFill);
  }

  Path _buildSmoothPath(List<Offset> points) {
    final Path path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final Offset current = points[i];
      final Offset next = points[i + 1];
      final double midX = (current.dx + next.dx) / 2;
      path.cubicTo(midX, current.dy, midX, next.dy, next.dx, next.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _LightAccelerationChartPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.windowSeconds != windowSeconds ||
        oldDelegate.fontFamily != fontFamily;
  }
}
