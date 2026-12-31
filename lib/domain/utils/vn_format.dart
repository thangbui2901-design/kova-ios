/// Pure Vietnamese currency and editorial date formatting helpers.
class VnFormat {
  VnFormat._();

  static String vnd(int amount) {
    final abs = amount.abs().toString();
    final buffer = StringBuffer();
    final len = abs.length;
    for (var i = 0; i < len; i++) {
      buffer.write(abs[i]);
      final remaining = len - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  static String signedVnd(int amount, {bool forcePlus = false}) {
    final prefix = amount < 0
        ? '−'
        : (forcePlus && amount > 0 ? '+' : '');
    return '$prefix${vnd(amount)} ₫';
  }

  static String shortVnd(int amount) {
    final a = amount.abs();
    if (a >= 1000000) {
      final raw = (a / 1000000).toStringAsFixed(2);
      final trimmed = raw
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '')
          .replaceAll('.', ',');
      return '$trimmed tr';
    }
    if (a >= 1000) {
      return '${(a / 1000).round()}k';
    }
    return '$a';
  }

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning,';
    if (hour < 18) return 'Good afternoon,';
    return 'Good evening,';
  }

  static (String weekday, String dayMonth) editorialDate(DateTime dt) {
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return (
      weekdays[dt.weekday - 1],
      '${dt.day} ${months[dt.month - 1]}',
    );
  }
}
