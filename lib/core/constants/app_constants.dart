// Centralized spacing, shape, and timing constants for the design system.
abstract final class AppConstants {
  // Spacing
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;

  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 20.0;
  static const double radiusCard = 22.0;
  static const double radiusPill = 28.0;

  // Borders & Elevation
  static const double borderWidth = 1.0;
  static const double focusedBorderWidth = 1.5;
  static const double cardElevation = 0.0;

  // Splash timing
  static const Duration splashDuration = Duration(seconds: 2);

  // Domain limits
  static const int maxEmergencyContacts = 3;
}
