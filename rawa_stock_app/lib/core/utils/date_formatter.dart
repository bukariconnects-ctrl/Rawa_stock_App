/// تنسيق التاريخ والوقت بالعربية (Arabic date/time formatting and storage).
///
/// يحتوي على:
/// - أسماء الأيام والشهور العربية (بدون الحاجة لتحميل بيانات `intl`).
/// - دوال عرض جاهزة للواجهات.
/// - دوال تخزين موحّدة في قاعدة البيانات بصيغة ISO 8601 ثابتة الطول
///   (`yyyy-MM-ddTHH:mm:ss`) حتى تكون المقارنات النصية في SQL صحيحة
///   ومرتّبة زمنيًا دون أخطاء.
class DateFormatter {
  const DateFormatter._();

  /// أسماء أيام الأسبوع بالعربية، مرتّبة من السبت (index 0).
  static const List<String> arabicWeekDays = <String>[
    'السبت',
    'الأحد',
    'الاثنين',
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

  // ---------------------------------------------------------------------------
  // العرض — Display
  // ---------------------------------------------------------------------------

  /// يعيد اسم اليوم العربي لتاريخ معيّن (مثال: الأحد).
  static String dayName(DateTime date) {
    // DateTime.weekday: الاثنين = 1 ... الأحد = 7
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

  // ---------------------------------------------------------------------------
  // التخزين — Storage (ISO 8601)
  // ---------------------------------------------------------------------------

  /// يحوّل التاريخ إلى نص ISO 8601 ثابت الطول للتخزين في SQLite:
  /// `2026-12-08T14:35:00` (بالتوقيت المحلي، بدون كسور ثانية).
  ///
  /// ثبات الطول مهم لأن المقارنات (`>=`, `<=`) والترتيب في SQL تصبح
  /// صحيحة نصيًا.
  static String toStorage(DateTime value) {
    final DateTime d = value.toLocal();
    return '${d.year.toString().padLeft(4, '0')}-${_twoDigits(d.month)}-'
        '${_twoDigits(d.day)}T${_twoDigits(d.hour)}:'
        '${_twoDigits(d.minute)}:${_twoDigits(d.second)}';
  }

  /// يقرأ تاريخًا مخزّنًا بصيغة ISO 8601 (يقبل أيضًا صيغ `DateTime.parse`).
  /// يعيد وقت الآن إذا كان النص فارغًا أو غير صالح.
  static DateTime fromStorage(String? value) {
    if (value == null || value.isEmpty) {
      return DateTime.now();
    }
    return DateTime.tryParse(value) ?? DateTime.now();
  }

  /// بداية اليوم (00:00:00) — تُستخدم في تصفية «من تاريخ».
  static DateTime startOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  /// نهاية اليوم (23:59:59.999) — تُستخدم في تصفية «إلى تاريخ».
  static DateTime endOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day, 23, 59, 59, 999);
  }

  /// يضيف صفرًا بادئًا للأرقام الأصغر من 10.
  static String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }
}
