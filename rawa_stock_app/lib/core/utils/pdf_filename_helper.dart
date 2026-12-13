/// أسماء ملفات PDF العربية (Arabic PDF file names).
///
/// يبني اسمًا وصفيًا ينتهي بـ `.pdf`، يناسب المشاركة والحفظ على أندرويد:
/// - تُزال الأحرف غير الصالحة في أنظمة الملفات (`/ \ : * ? " < > |`).
/// - تُستبدل المسافات بشرطة سفلية `_`.
/// - تُختصر الشرطات السفلية المتكررة، ولا يبقى اسم فارغ.
class PdfFilenameHelper {
  const PdfFilenameHelper._();

  /// الأحرف الممنوعة في أسماء الملفات + محارف التحكم.
  static final RegExp _unsafe = RegExp(r'[/\\:*?"<>|\n\r\t]');

  /// الاسم البديل عند فراغ الاسم بعد التنقية.
  static const String _fallback = 'مستند';

  /// ينظّف نصًا ليصلح جزءًا من اسم ملف.
  static String sanitize(String value) {
    final String withoutUnsafe = value.replaceAll(_unsafe, ' ').trim();
    final String underscored = withoutUnsafe.replaceAll(RegExp(r'\s+'), '_');
    final String collapsed = underscored.replaceAll(RegExp(r'_+'), '_');
    final String trimmed = collapsed.replaceAll(RegExp(r'^_+|_+$'), '');
    return trimmed.isEmpty ? _fallback : trimmed;
  }

  /// التاريخ بصيغة `yyyy-MM-dd`.
  static String date(DateTime value) {
    return '${value.year}-${_two(value.month)}-${_two(value.day)}';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _file(List<String> parts) {
    return '${sanitize(parts.join('_'))}.pdf';
  }

  /// `سند_استلام_<الصنف>_<التاريخ>.pdf`
  static String inboundVoucher({
    required String itemName,
    required DateTime date,
  }) {
    return _file(<String>['سند', 'استلام', itemName, PdfFilenameHelper.date(date)]);
  }

  /// `سند_صرف_<الصنف>_<المندوب>_<التاريخ>.pdf`
  static String outboundVoucher({
    required String itemName,
    required String repName,
    required DateTime date,
  }) {
    return _file(<String>[
      'سند',
      'صرف',
      itemName,
      repName,
      PdfFilenameHelper.date(date),
    ]);
  }

  /// `تقرير_الحركة_اليومي_<الصنف>_<التاريخ>.pdf`
  static String dailyReport({String? itemName, required DateTime date}) {
    return _file(<String>[
      'تقرير',
      'الحركة',
      'اليومي',
      itemName ?? 'جميع_الأصناف',
      PdfFilenameHelper.date(date),
    ]);
  }

  /// `التقرير_الشهري_<الصنف>_<السنة>-<الشهر>.pdf`
  static String monthlyReport({
    String? itemName,
    required int year,
    required int month,
  }) {
    return _file(<String>[
      'التقرير',
      'الشهري',
      itemName ?? 'جميع_الأصناف',
      '$year-${_two(month)}',
    ]);
  }

  /// `تقرير_فترة_<الصنف>_<من>_إلى_<إلى>.pdf`
  static String periodReport({
    String? itemName,
    required DateTime fromDate,
    required DateTime toDate,
  }) {
    return _file(<String>[
      'تقرير',
      'فترة',
      itemName ?? 'جميع_الأصناف',
      PdfFilenameHelper.date(fromDate),
      'إلى',
      PdfFilenameHelper.date(toDate),
    ]);
  }

  /// `كشف_مسحوبات_المندوب_<المندوب>_<الصنف>.pdf`
  static String representativeStatement({
    required String repName,
    String? itemName,
  }) {
    return _file(<String>[
      'كشف',
      'مسحوبات',
      'المندوب',
      repName,
      itemName ?? 'جميع_الأصناف',
    ]);
  }
}
