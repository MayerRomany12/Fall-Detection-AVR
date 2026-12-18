import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_strings.dart';

// Soft light page backdrop with subtle curved bottom teal/blue waves
// matching Contacts, Add/Edit Contact, Alerts, Event History, and Change Password.
class LightWaveBackdrop extends StatelessWidget {
  const LightWaveBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Widget content = Stack(
          children: <Widget>[
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LightWavePainter(),
                ),
              ),
            ),
            child,
          ],
        );
        if (constraints.hasBoundedWidth && constraints.hasBoundedHeight) {
          return SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: content,
          );
        }
        return content;
      },
    );
  }
}

class _LightWavePainter extends CustomPainter {
  const _LightWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint wash = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: <double>[0.0, 0.35, 1.0],
        colors: <Color>[
          AppColors.surface,
          AppColors.background,
          AppColors.background,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), wash);

    final Paint backWave = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.11)
      ..style = PaintingStyle.fill;
    final Path backPath = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.28, h * 0.77, w * 0.68, h * 0.90, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backPath, backWave);

    final Paint frontWave = Paint()
      ..color = AppColors.primaryBlue.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final Path frontPath = Path()
      ..moveTo(0, h * 0.90)
      ..cubicTo(w * 0.36, h * 0.96, w * 0.66, h * 0.84, w, h * 0.90)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(frontPath, frontWave);
  }

  @override
  bool shouldRepaint(covariant _LightWavePainter oldDelegate) => false;
}

// Clean light top bar with centered bold Navy title and optional back/trailing icons.
class CleanPageHeader extends StatelessWidget {
  const CleanPageHeader({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final bool canPop = ModalRoute.of(context)?.canPop ?? false;
    final bool showBack = onBack != null || canPop;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: SizedBox(
          height: 44,
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 42,
                child: showBack
                    ? IconButton(
                        tooltip: AppStrings.backAction,
                        onPressed:
                            onBack ?? () => Navigator.maybePop(context),
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.navy,
                          size: 28,
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 19.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              SizedBox(
                width: 42,
                child: trailing,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Deep Navy-to-PrimaryBlue curved top header used on Alert Details, Settings,
// and Change Password screens, matching the reference visual composition.
class NavyCurvedHeader extends StatelessWidget {
  const NavyCurvedHeader({
    super.key,
    required this.title,
    this.onBack,
    this.bottomPadding = 28.0,
  });

  final String title;
  final VoidCallback? onBack;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final bool canPop = ModalRoute.of(context)?.canPop ?? false;
    final bool showBack = onBack != null || canPop;

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: CustomPaint(
            painter: const _NavyHeaderPainter(),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, bottomPadding),
            child: SizedBox(
              height: 44,
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 42,
                    child: showBack
                        ? IconButton(
                            tooltip: AppStrings.backAction,
                            onPressed:
                                onBack ?? () => Navigator.maybePop(context),
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.white,
                              size: 28,
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 19.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavyHeaderPainter extends CustomPainter {
  const _NavyHeaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint tealRim = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final Path rimPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - 4)
      ..cubicTo(w * 0.65, h + 6, w * 0.32, h - 18, 0, h - 6)
      ..close();
    canvas.drawPath(rimPath, tealRim);

    final Paint navyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[AppColors.navy, AppColors.primaryBlue],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final Path navyPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - 10)
      ..cubicTo(w * 0.64, h + 2, w * 0.32, h - 22, 0, h - 10)
      ..close();
    canvas.drawPath(navyPath, navyPaint);
  }

  @override
  bool shouldRepaint(covariant _NavyHeaderPainter oldDelegate) => false;
}

// Reusable white elevated surface matching the clean rounded cards across the reference.
class HealthcareCard extends StatelessWidget {
  const HealthcareCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppConstants.paddingMedium),
    this.borderRadius = AppConstants.radiusLarge,
    this.borderColor,
    this.backgroundColor = AppColors.surface,
    this.gradient,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final Color backgroundColor;
  final Gradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(borderRadius);

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? AppColors.border,
          width: AppConstants.borderWidth,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.055),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Container(
          decoration: gradient != null ? BoxDecoration(gradient: gradient) : null,
          child: Material(
            color: AppColors.transparent,
            borderRadius: radius,
            child: onTap != null
                ? InkWell(
                    onTap: onTap,
                    borderRadius: radius,
                    child: Padding(padding: padding, child: child),
                  )
                : Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

// Teal heart-with-plus healthcare emblem shown at the bottom of Add/Edit Contact.
class SoftTealHeartEmblem extends StatelessWidget {
  const SoftTealHeartEmblem({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.teal.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Icon(
            Icons.favorite_rounded,
            size: 34,
            color: AppColors.teal.withValues(alpha: 0.78),
          ),
          const Icon(
            Icons.add_rounded,
            size: 16,
            color: AppColors.white,
          ),
        ],
      ),
    );
  }
}
