/// تنسيق التاريخ والوقت بالعربية (Arabic date/day formatting helpers).
///
/// المرحلة الأولى: دوال بسيطة بأسماء أيام وشهور عربية مكتوبة يدويًا، حتى
/// تعمل بدون الحاجة إلى تحميل بيانات اللغة (initializeDateFormatting).
/// في مرحلة لاحقة يمكن استبدال التنفيذ الداخلي باستخدام حزمة intl
/// دون تغيير توقيعات الدوال المستخدمة في الشاشات.
class DateFormatter {
  const DateFormatter._();

  /// أسماء أيام الأسبوع بالعربية، مرتّبة من السبت (index 0).
  static const List<String> arabicWeekDays = <String>[
    'السبت',
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];

  /// أسماء الشهور الميلادية بالعربية (يناير .. ديسمبر).
  static const List<String> arabicMonths = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// يعيد اسم اليوم العربي لتاريخ معيّن (مثال: الأحد).
  static String dayName(DateTime date) {
    // DateTime.weekday: الإثنين = 1 ... الأحد = 7
    // نحوّله إلى فهرس يبدأ من السبت = 0.
    final int index = (date.weekday + 1) % 7;
    return arabicWeekDays[index];
  }

  /// يعيد التاريخ بصيغة `dd/MM/yyyy`.
  static String formatDate(DateTime date) {
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
  }

  /// يعيد التاريخ بصيغة عربية مقروءة: `الأحد 24/05/2026`.
  static String formatDateWithDay(DateTime date) {
    return '${dayName(date)} ${formatDate(date)}';
  }

  /// يعيد الوقت بنظام 12 ساعة: `02:35 م`.
  static String formatTime(DateTime date) {
    final int hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final String period = date.hour < 12 ? 'ص' : 'م';
    return '${_twoDigits(hour12)}:${_twoDigits(date.minute)} $period';
  }

  /// يعيد التاريخ والوقت معًا: `الأحد 24/05/2026 - 02:35 م`.
  static String formatDateTime(DateTime date) {
    return '${formatDateWithDay(date)} - ${formatTime(date)}';
  }

  /// يعيد اسم الشهر العربي لرقم شهر (1 .. 12).
  static String monthName(int month) {
    if (month < 1 || month > 12) {
      return '';
    }
    return arabicMonths[month - 1];
  }

  /// يضيف صفرًا بادئًا للأرقام الأصغر من 10.
  static String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }
}
