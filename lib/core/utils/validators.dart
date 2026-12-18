// Form input validation helpers for authentication and profile forms.
abstract final class AppValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  static String? validateRequired(
    String? value, {
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? validateFullName(String? value) {
    return _validatePersonName(
      value,
      fieldName: 'Full Name',
      invalidMessage: 'Please enter a valid full name',
    );
  }

  static String? validateContactName(String? value) {
    return _validatePersonName(
      value,
      fieldName: 'Contact Name',
      invalidMessage: 'Please enter a valid contact name',
    );
  }

  static String? _validatePersonName(
    String? value, {
    required String fieldName,
    required String invalidMessage,
  }) {
    final String? requiredError = validateRequired(value, fieldName: fieldName);
    if (requiredError != null) {
      return requiredError;
    }
    if (value!.trim().length < 2) {
      return invalidMessage;
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final String? requiredError = validateRequired(
      value,
      fieldName: 'Email Address',
    );
    if (requiredError != null) {
      return requiredError;
    }
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(
    String? value, {
    int minLength = 6,
    String fieldName = 'Password',
  }) {
    final String? requiredError = validateRequired(value, fieldName: fieldName);
    if (requiredError != null) {
      return requiredError;
    }
    if (value!.length < minLength) {
      return '$fieldName must be at least $minLength characters';
    }
    return null;
  }

  static String? validateNewPassword(
    String? value,
    String currentPassword, {
    int minLength = 6,
  }) {
    final String? baseError = validatePassword(
      value,
      minLength: minLength,
      fieldName: 'New Password',
    );
    if (baseError != null) {
      return baseError;
    }
    if (currentPassword.isNotEmpty && value == currentPassword) {
      return 'New Password must be different from Current Password';
    }
    return null;
  }

  static String? validateConfirmPassword(
    String? value,
    String password, {
    String fieldName = 'Confirm Password',
  }) {
    final String? requiredError = validateRequired(
      value,
      fieldName: fieldName,
    );
    if (requiredError != null) {
      return requiredError;
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }
}
