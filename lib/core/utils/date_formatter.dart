// Date and time formatting utilities without external dependencies.
abstract final class DateFormatter {
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  // Formats a DateTime as e.g. "Dec 15, 2026".
  static String formatDate(DateTime dateTime) {
    final String month = _months[dateTime.month - 1];
    return '$month ${dateTime.day}, ${dateTime.year}';
  }

  // Formats a DateTime as e.g. "03:42 PM".
  static String formatTime(DateTime dateTime) {
    final int hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final String hour = hour12.toString().padLeft(2, '0');
    final String minute = dateTime.minute.toString().padLeft(2, '0');
    final String period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  // Formats both date and time as e.g. "Dec 15, 2026 • 03:42 PM".
  static String formatDateTime(DateTime dateTime) {
    return '${formatDate(dateTime)} • ${formatTime(dateTime)}';
  }

  // Formats recency of gateway UART telemetry cleanly.
  static String formatLastReceived(
    DateTime? dateTime, {
    DateTime? referenceTime,
  }) {
    if (dateTime == null) {
      return 'No data received';
    }
    final DateTime now = referenceTime ?? DateTime.now();
    final Duration diff = now.difference(dateTime);

    if (diff.isNegative || diff.inSeconds < 5) {
      return 'Just now • ${formatTime(dateTime)}';
    }
    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s ago • ${formatTime(dateTime)}';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago • ${formatTime(dateTime)}';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago • ${formatTime(dateTime)}';
    }
    return formatDateTime(dateTime);
  }

  // Concise relative timestamp used in the System Status hero card.
  static String formatShortRelative(
    DateTime? dateTime, {
    DateTime? referenceTime,
  }) {
    if (dateTime == null) {
      return 'No data';
    }
    final DateTime now = referenceTime ?? DateTime.now();
    final Duration diff = now.difference(dateTime);

    if (diff.isNegative || diff.inSeconds < 15) {
      return 'Just now';
    }
    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s ago';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    return formatDate(dateTime);
  }
}
