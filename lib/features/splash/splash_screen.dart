import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../data/dummy_data.dart';
import '../../widgets/healthcare_card.dart';

// Branded splash screen styled identically to the Fall Detection auth screens,
// displaying the official logo, app name, tagline, and simple loading indicator.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.isAuthenticated,
    this.checkAuthenticated,
  });

  // Optional auth status override for testing or future Firebase Auth hookup.
  final bool? isAuthenticated;
  final FutureOr<bool> Function()? checkAuthenticated;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(AppConstants.splashDuration, _navigateNext);
  }

  Future<void> _navigateNext() async {
    if (!mounted) {
      return;
    }
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return;
    }

    bool authenticated;
    if (widget.isAuthenticated != null) {
      authenticated = widget.isAuthenticated!;
    } else if (widget.checkAuthenticated != null) {
      authenticated = await widget.checkAuthenticated!();
    } else {
      authenticated = DummyData.store.isAuthenticated;
    }

    if (!mounted) {
      return;
    }

    Navigator.pushReplacementNamed(
      context,
      authenticated ? AppRoutes.home : AppRoutes.login,
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double waveClearance = (screenSize.height * 0.11).clamp(72.0, 110.0);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SplashDecorPainter(),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppConstants.paddingLarge,
                  AppConstants.paddingLarge,
                  AppConstants.paddingLarge,
                  waveClearance,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      HealthcareCard(
                        borderRadius: 26,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingLarge,
                          vertical: AppConstants.paddingXLarge,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 240,
                                maxHeight: 155,
                              ),
                              child: Image.asset(
                                AppAssets.appLogo,
                                fit: BoxFit.contain,
                                semanticLabel: AppStrings.logoSemanticLabel,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Divider(),
                            const SizedBox(height: 18),
                            Text(
                              AppStrings.appNameUppercase,
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge?.copyWith(
                                color: AppColors.navy,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.appTagline,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.paddingXLarge),
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: AppColors.teal,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppStrings.initializingSystem,
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                          fontWeight: FontWeight.w500,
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
    );
  }
}

// Reproduces the soft top blobs and bottom teal/navy waves of AuthBackground cleanly.
class _SplashDecorPainter extends CustomPainter {
  const _SplashDecorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint topBlob = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final Path topLeft = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.30, 0)
      ..cubicTo(w * 0.25, h * 0.09, w * 0.13, h * 0.16, 0, h * 0.20)
      ..close();
    canvas.drawPath(topLeft, topBlob);

    final Path topRight = Path()
      ..moveTo(w * 0.74, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.25)
      ..cubicTo(w * 0.78, h * 0.19, w * 0.69, h * 0.08, w * 0.74, 0)
      ..close();
    canvas.drawPath(topRight, topBlob);

    final double waveHeight = (h * 0.125).clamp(72.0, 118.0);

    final Paint tealWave = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.fill;
    final Path tealPath = Path()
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
    canvas.drawPath(tealPath, tealWave);

    final Paint navyWave = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[
          AppColors.primaryBlue,
          AppColors.navy,
        ],
      ).createShader(Rect.fromLTWH(0, h - waveHeight, w, waveHeight));
    final Path navyPath = Path()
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
    canvas.drawPath(navyPath, navyWave);
  }

  @override
  bool shouldRepaint(covariant _SplashDecorPainter oldDelegate) => false;
}
