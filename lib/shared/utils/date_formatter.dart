class DateFormatter {
  const DateFormatter._();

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

  static String compact(DateTime date) {
    final DateTime now = DateTime.now();
    if (date.year == now.year) {
      return '${_months[date.month - 1]} ${date.day}';
    }
    return full(date);
  }

  static String full(DateTime date) {
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  /// "Just now", "5m ago", "3h ago", "Yesterday", "4d ago", then [compact].
  static String relative(DateTime date, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final Duration diff = reference.difference(date);
    if (diff.isNegative || diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    }
    final DateTime today = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    final DateTime day = DateTime(date.year, date.month, date.day);
    final int days = today.difference(day).inDays;
    if (days == 0) {
      return '${diff.inHours}h ago';
    }
    if (days == 1) {
      return 'Yesterday';
    }
    if (days < 7) {
      return '${days}d ago';
    }
    return compact(date);
  }
}
