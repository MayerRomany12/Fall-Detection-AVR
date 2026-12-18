// Official Fall Detection – Smart Wearable Safety System string constants.
abstract final class AppStrings {
  static const String appName = 'Fall Detection';
  static const String appNameUppercase = 'FALL DETECTION';
  static const String appTagline = 'Smart Wearable Safety System';
  static const String appFullTitle = 'Fall Detection – Smart Wearable Safety System';
  static const String logoSemanticLabel = 'FALL DETECTION – Smart Wearable Safety System logo';

  // Branded shell messages
  static const String initializingSystem = 'Initializing safety monitoring...';
  static const String systemStatusLabel = 'Wearable Safety Monitor';

  // Login screen
  static const String welcomeBack = 'Welcome Back!';
  static const String loginSubtitle = 'Sign in to keep monitoring your safety';
  static const String emailAddress = 'Email Address';
  static const String password = 'Password';
  static const String rememberMe = 'Remember Me';
  static const String forgotPassword = 'Forgot Password?';
  static const String login = 'Login';
  static const String dontHaveAccount = "Don't have an account? ";
  static const String signUp = 'Sign Up';

  // Sign Up screen
  static const String createAccount = 'Create Account';
  static const String signUpSubtitle = 'Create your account to get started';
  static const String fullName = 'Full Name';
  static const String confirmPassword = 'Confirm Password';
  static const String alreadyHaveAccount = 'Already have an account? ';

  // Forgot Password screen
  static const String forgotPasswordDescription =
      "Don't worry! Enter your email address and we'll send you a link to reset your password.";
  static const String enterYourEmail = 'Enter your email address';
  static const String sendResetLink = 'Send Reset Link';
  static const String backToLogin = 'Back to Login';
  static const String checkYourEmail = 'Check Your Email';
  static const String checkYourEmailMessage =
      'If an account exists with this email address, you will receive a password reset link.';
  static const String resetServiceNotConfiguredMessage =
      'Password reset service is not connected yet. Authentication integration is required before reset links can be sent.';
  static const String resetRequestFailedMessage =
      'Unable to process your reset request right now. Please try again.';

  // UI feedback placeholders (frontend-only phase)
  static const String loginValidatedMessage =
      'Login details validated. Dashboard integration will be connected next.';
  static const String signUpValidatedMessage =
      'Account details validated. Registration integration will be connected next.';

  // Bottom navigation
  static const String navHome = 'Home';
  static const String navContacts = 'Contacts';
  static const String navAlerts = 'Alerts';
  static const String navHistory = 'History';

  // Home Dashboard
  static const String homeGreetingPrefix = 'Hello, ';
  static const String homeDashboardSubtitle = 'Your safety monitoring dashboard.';
  static const String notificationsTooltip = 'Alerts';
  static const String settingsTooltip = 'Settings';
  static const String previewBannerNotice =
      'Frontend preview mode • Displaying sample data until gateway & Firebase are connected.';

  // System Status Card
  static const String systemStatusTitle = 'System Status';
  static const String currentStatusLabel = 'Current Status';
  static const String deviceLabel = 'Device';
  static const String lastDataReceivedLabel = 'Last Data Received';
  static const String statusNormal = 'Normal';
  static const String statusFallDetected = 'Fall Detected';
  static const String statusNoRecentData = 'No Recent Data';
  static const String deviceConnected = 'Connected';
  static const String deviceDisconnected = 'Disconnected';

  // Sensor Readings Card
  static const String sensorReadingsTitle = 'Sensor Readings';
  static const String sensorNameAdxl345 = 'ADXL345';
  static const String accelerationUnit = 'm/s²';
  static const String xAxisLabel = 'X-Axis';
  static const String yAxisLabel = 'Y-Axis';
  static const String zAxisLabel = 'Z-Axis';
  static const String accelerationOverTimeTitle = 'Acceleration Over Time';
  static const String accelerationChartRangeHint = 'Last 60s';
  static const String sensorReadingsUnavailable =
      'Recent ADXL345 readings are unavailable.';

  // Last Fall Event Card
  static const String lastFallEventTitle = 'Last Fall Event';
  static const String noFallEventsRecorded = 'No Fall Events Recorded';
  static const String statusNeedsAttention = 'Needs Attention';
  static const String tapForDetailsHint = 'Tap to view alert details';

  // Emergency Contacts Summary & Contacts Screens
  static const String emergencyContactsTitle = 'Emergency Contacts';
  static const String emergencyContactsSummaryTitle = 'Emergency Contacts';
  static const String manageContacts = 'Manage Contacts';
  static const String emergencyContactsDescription =
      'These people receive email alerts automatically when a fall is detected.';
  static const String addContact = 'Add Contact';
  static const String editContact = 'Edit Contact';
  static const String contactName = 'Contact Name';
  static const String enterContactName = 'Enter contact full name';
  static const String enterContactEmail = 'Enter contact email address';
  static const String saveContact = 'Save Contact';
  static const String saveChanges = 'Save Changes';
  static const String cancel = 'Cancel';
  static const String deleteContact = 'Delete Contact';
  static const String deleteContactConfirmTitle = 'Delete Contact';
  static const String deleteContactConfirmMessage =
      'Are you sure you want to remove this emergency contact? They will no longer receive fall alert emails.';
  static const String deleteAction = 'Delete';
  static const String noContactsYet = 'No Emergency Contacts Added';
  static const String noContactsSubtitle =
      'Add trusted family members or caregivers to notify by email if a fall is detected.';
  static const String maxContactsReachedMessage =
      'You can register up to 3 emergency contacts.';

  // Alerts & Alert Details
  static const String alertsTitle = 'Alerts';
  static const String alertsSubtitle = 'Fall detection alerts requiring your attention.';
  static const String noAlertsYet = 'No Alerts Yet';
  static const String noAlertsSubtitle =
      'All recorded fall events have been reviewed or none have occurred.';
  static const String alertDetailsTitle = 'Alert Details';
  static const String eventTypeLabel = 'Event Type';
  static const String dateAndTimeLabel = 'Date and Time';
  static const String eventStatusLabel = 'Event Status';
  static const String deviceInformationLabel = 'Device Information';
  static const String sensorDataAtEventLabel = 'Sensor Data at Event Time';
  static const String sensorDataUnavailableAtEvent =
      'Sensor readings were not attached to this event record.';

  // Event History
  static const String historyTitle = 'Event History';
  static const String historySubtitle = 'Chronological log of detected fall events.';
  static const String filterAll = 'All';
  static const String filterToday = 'Today';
  static const String filterThisWeek = 'This Week';
  static const String filterThisMonth = 'This Month';
  static const String noFallEventsRecordedYet = 'No Fall Events Recorded Yet';
  static const String noFallEventsForFilter =
      'No fall events match the selected time filter.';

  // Settings & Change Password
  static const String settingsTitle = 'Settings';
  static const String accountInformationTitle = 'Account Information';
  static const String securityTitle = 'Security';
  static const String changePasswordTitle = 'Change Password';
  static const String changePasswordSubtitle =
      'Update your password to keep your safety monitoring account secure.';
  static const String accountActionsTitle = 'Account Actions';
  static const String logOut = 'Log Out';
  static const String logOutConfirmTitle = 'Log Out';
  static const String logOutConfirmMessage =
      'Are you sure you want to log out of your Fall Detection account?';
  static const String currentPassword = 'Current Password';
  static const String newPassword = 'New Password';
  static const String confirmNewPassword = 'Confirm New Password';
  static const String backAction = 'Back';
  static const String changePasswordNotConfiguredMessage =
      'Password update service is not connected yet. Authentication integration is required before passwords can be changed.';
  static const String changePasswordSuccessMessage =
      'Your password has been updated successfully.';
  static const String changePasswordFailedMessage =
      'Unable to update your password right now. Please try again.';
  static const String passwordRequirementsTitle = 'Password Requirements:';
  static const String reqMinLength = 'At least 6 characters';
  static const String reqDifferentPassword =
      'Different from current password';
  static const String reqConfirmMatch = 'Matches confirmation password';
  static const String alertWarningBannerMessage =
      'Please check the user and ensure they are safe.';
  static const String markAsReviewed = 'Mark as Reviewed';
  static const String alertMarkedReviewedNotice =
      'Event marked as reviewed in preview mode.';
  static const String staySafeAndBeWell = 'Stay Safe & Be Well';
}
