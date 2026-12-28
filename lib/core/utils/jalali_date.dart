/// Pure-Dart Gregorian to Jalali (Persian) date & time formatter.
abstract final class JalaliDateFormatter {
  static const List<String> _monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static const List<String> _persianDigits = [
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];

  static String toPersianDigits(String input) {
    var result = input;
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(i.toString(), _persianDigits[i]);
    }
    return result;
  }

  static ({int year, int month, int day}) toJalali(DateTime date) {
    final gy = date.year;
    final gm = date.month;
    final gd = date.day;

    const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    final gy2 = (gm > 2) ? (gy + 1) : gy;
    var days = 355666 +
        (365 * gy) +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) +
        gd +
        gdm[gm - 1];

    var jy = -1595 + (33 * (days ~/ 12053));
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }

    final int jm;
    final int jd;
    if (days < 186) {
      jm = 1 + (days ~/ 31);
      jd = 1 + (days % 31);
    } else {
      jm = 7 + ((days - 186) ~/ 30);
      jd = 1 + ((days - 186) % 30);
    }

    return (year: jy, month: jm, day: jd);
  }

  /// Formats as `۱۸:۳۰:۴۸  ۲ اردیبهشت ۱۴۰۵` matching the reference design.
  static String formatFull(DateTime date) {
    final j = toJalali(date);
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    final ss = date.second.toString().padLeft(2, '0');
    final monthName = _monthNames[j.month - 1];
    return toPersianDigits('$hh:$mm:$ss   ${j.day} $monthName ${j.year}');
  }
}
