import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';

// Shared auth scaffold reproducing the reference decorative blobs, bottom wave,
// brand lockup, and responsive scrollable form container.
class AuthBackground extends StatelessWidget {
  const AuthBackground({
    super.key,
    required this.heading,
    required this.subtitle,
    required this.child,
    this.headerBadge,
    this.topSpacing,
    this.headerBottomSpacing,
  });

  final String heading;
  final String subtitle;
  final Widget child;
  final Widget? headerBadge;
  final double? topSpacing;
  final double? headerBottomSpacing;

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final bool isCompactHeight = screenSize.height < 680;
    final double effectiveTopSpacing = topSpacing ?? (isCompactHeight ? 6.0 : 12.0);
    final double effectiveHeaderGap =
        headerBottomSpacing ?? (isCompactHeight ? 18.0 : 24.0);
    final double logoMaxHeight = (screenSize.height * 0.20).clamp(112.0, 162.0);
    final double waveClearance = (screenSize.height * 0.13).clamp(84.0, 122.0);
    final double horizontalPadding = screenSize.width < 360 ? 20.0 : 28.0;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.surface,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AuthDecorPainter(),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    effectiveTopSpacing,
                    horizontalPadding,
                    waveClearance + keyboardInset,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        0,
                        constraints.maxHeight -
                            effectiveTopSpacing -
                            waveClearance -
                            keyboardInset,
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Center(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: 250,
                                  maxHeight: logoMaxHeight,
                                ),
                                child: Image.asset(
                                  AppAssets.appLogo,
                                  fit: BoxFit.contain,
                                  semanticLabel: AppStrings.logoSemanticLabel,
                                ),
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 6 : 10),
                            if (headerBadge != null) ...<Widget>[
                              Center(child: headerBadge!),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              heading,
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium?.copyWith(
                                color: AppColors.navy,
                                fontSize: isCompactHeight ? 24 : 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.secondaryText,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            SizedBox(height: effectiveHeaderGap),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthDecorPainter extends CustomPainter {
  const _AuthDecorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    _paintTopBlobs(canvas, w, h);
    _paintBottomWaves(canvas, w, h);
  }

  void _paintTopBlobs(Canvas canvas, double w, double h) {
    final Paint outerTopLeft = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final Path topLeftOuter = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.30, 0)
      ..cubicTo(
        w * 0.27,
        h * 0.09,
        w * 0.14,
        h * 0.16,
        0,
        h * 0.21,
      )
      ..close();
    canvas.drawPath(topLeftOuter, outerTopLeft);

    final Paint innerTopLeft = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.09)
      ..style = PaintingStyle.fill;
    final Path topLeftInner = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.20, 0)
      ..cubicTo(
        w * 0.16,
        h * 0.07,
        w * 0.08,
        h * 0.12,
        0,
        h * 0.145,
      )
      ..close();
    canvas.drawPath(topLeftInner, innerTopLeft);

    final Paint outerTopRight = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.09)
      ..style = PaintingStyle.fill;
    final Path topRightOuter = Path()
      ..moveTo(w * 0.75, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.26)
      ..cubicTo(
        w * 0.78,
        h * 0.20,
        w * 0.69,
        h * 0.08,
        w * 0.75,
        0,
      )
      ..close();
    canvas.drawPath(topRightOuter, outerTopRight);

    final Paint innerTopRight = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final Path topRightInner = Path()
      ..moveTo(w, h * 0.06)
      ..lineTo(w, h * 0.33)
      ..cubicTo(
        w * 0.87,
        h * 0.28,
        w * 0.87,
        h * 0.12,
        w,
        h * 0.06,
      )
      ..close();
    canvas.drawPath(topRightInner, innerTopRight);
  }

  void _paintBottomWaves(Canvas canvas, double w, double h) {
    final double waveHeight = (h * 0.145).clamp(80.0, 134.0);

    // Subtle elderly walking silhouette resting above the left teal wave.
    _paintCareSilhouette(canvas, waveHeight, h);

    // Back translucent light-teal swell rising on the right.
    final Paint softWavePaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final Path softWavePath = Path()
      ..moveTo(w * 0.56, h)
      ..cubicTo(
        w * 0.70,
        h - waveHeight * 0.42,
        w * 0.84,
        h - waveHeight * 0.92,
        w,
        h - waveHeight * 1.12,
      )
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(softWavePath, softWavePaint);

    // Middle vibrant teal wave band.
    final Paint tealWavePaint = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.fill;
    final Path tealWavePath = Path()
      ..moveTo(0, h - waveHeight * 0.62)
      ..cubicTo(
        w * 0.24,
        h - waveHeight * 0.20,
        w * 0.60,
        h - waveHeight * 0.18,
        w,
        h - waveHeight * 0.86,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(tealWavePath, tealWavePaint);

    // Foreground deep navy-to-primaryBlue wave.
    final Paint navyWavePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[
          AppColors.primaryBlue,
          AppColors.navy,
        ],
      ).createShader(Rect.fromLTWH(0, h - waveHeight, w, waveHeight));
    final Path navyWavePath = Path()
      ..moveTo(0, h - waveHeight * 0.26)
      ..cubicTo(
        w * 0.25,
        h - waveHeight * 0.04,
        w * 0.62,
        h - waveHeight * 0.28,
        w,
        h - waveHeight * 0.76,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(navyWavePath, navyWavePaint);

    // Bottom-right translucent heart with ECG pulse inside the navy wave.
    _paintHeartPulse(canvas, w, h, waveHeight);
  }

  void _paintCareSilhouette(Canvas canvas, double waveHeight, double h) {
    final Paint silhouettePaint = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.17)
      ..style = PaintingStyle.fill;

    final double baseY = h - waveHeight * 0.45;
    const double leftX = 24.0;

    // Taller companion figure (left)
    canvas.drawCircle(Offset(leftX + 14, baseY - 56), 4.8, silhouettePaint);
    final Path figure1 = Path()
      ..moveTo(leftX + 8, baseY - 49)
      ..quadraticBezierTo(leftX + 14, baseY - 51, leftX + 21, baseY - 47)
      ..lineTo(leftX + 24, baseY - 26)
      ..lineTo(leftX + 20, baseY - 2)
      ..lineTo(leftX + 15, baseY - 2)
      ..lineTo(leftX + 14, baseY - 22)
      ..lineTo(leftX + 10, baseY - 2)
      ..lineTo(leftX + 5, baseY - 2)
      ..lineTo(leftX + 7, baseY - 28)
      ..close();
    canvas.drawPath(figure1, silhouettePaint);

    // Companion figure with cane (right)
    canvas.drawCircle(Offset(leftX + 35, baseY - 48), 4.4, silhouettePaint);
    final Path figure2 = Path()
      ..moveTo(leftX + 29, baseY - 42)
      ..quadraticBezierTo(leftX + 35, baseY - 44, leftX + 41, baseY - 39)
      ..lineTo(leftX + 44, baseY - 20)
      ..lineTo(leftX + 41, baseY + 1)
      ..lineTo(leftX + 36, baseY + 1)
      ..lineTo(leftX + 35, baseY - 17)
      ..lineTo(leftX + 31, baseY + 1)
      ..lineTo(leftX + 27, baseY + 1)
      ..lineTo(leftX + 28, baseY - 22)
      ..close();
    canvas.drawPath(figure2, silhouettePaint);

    final Paint canePaint = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.17)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(leftX + 45, baseY - 26),
      Offset(leftX + 48, baseY + 3),
      canePaint,
    );
  }

  void _paintHeartPulse(Canvas canvas, double w, double h, double waveHeight) {
    final double cx = w - 42;
    final double cy = h - math.min(waveHeight * 0.34, 40.0);
    const double hw = 21.0;
    const double hh = 18.0;

    final Path heartPath = Path()
      ..moveTo(cx, cy + hh * 0.95)
      ..cubicTo(
        cx - hw * 1.15,
        cy + hh * 0.30,
        cx - hw * 1.10,
        cy - hh * 0.85,
        cx,
        cy - hh * 0.28,
      )
      ..cubicTo(
        cx + hw * 1.10,
        cy - hh * 0.85,
        cx + hw * 1.15,
        cy + hh * 0.30,
        cx,
        cy + hh * 0.95,
      )
      ..close();

    final Paint heartFill = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final Paint heartBorder = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawPath(heartPath, heartFill);
    canvas.drawPath(heartPath, heartBorder);

    final Paint ecgPaint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Path ecgPath = Path()
      ..moveTo(cx - hw * 0.82, cy + 1)
      ..lineTo(cx - hw * 0.38, cy + 1)
      ..lineTo(cx - hw * 0.22, cy - 6)
      ..lineTo(cx - hw * 0.04, cy + 7)
      ..lineTo(cx + hw * 0.16, cy - 9)
      ..lineTo(cx + hw * 0.34, cy + 3)
      ..lineTo(cx + hw * 0.48, cy + 1)
      ..lineTo(cx + hw * 0.82, cy + 1);
    canvas.drawPath(ecgPath, ecgPaint);
  }

  @override
  bool shouldRepaint(covariant _AuthDecorPainter oldDelegate) => false;
}
