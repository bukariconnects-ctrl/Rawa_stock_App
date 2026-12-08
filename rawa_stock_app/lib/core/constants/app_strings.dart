/// النصوص العربية المركزية للتطبيق (centralized Arabic UI strings).
///
/// تُجمع النصوص هنا بدل كتابتها داخل الواجهات، ليسهل تعديلها أو إضافة
/// لغة أخرى لاحقًا. المرحلة الأولى تحتوي على النصوص الأساسية فقط.
class AppStrings {
  const AppStrings._();

  // ---------------------------------------------------------------------------
  // هوية التطبيق (App identity)
  // ---------------------------------------------------------------------------

  /// اسم التطبيق المختصر.
  static const String appName = 'مخزن مصنع رواء';

  /// título الواجهة الرئيسية المطلوب في المرحلة الأولى.
  static const String appTitle = 'مصنع رواء - نظام إدارة المخزن';

  /// اسم أمين المخزن الافتراضي (يمكن تغييره من الإعدادات لاحقًا).
  static const String warehouseKeeper = 'أمين المخزن';

  // ---------------------------------------------------------------------------
  // المرحلة الأولى (Phase 1 shell)
  // ---------------------------------------------------------------------------

  static const String phase1Ready = 'المرحلة الأولى جاهزة';
  static const String phase1ReadyMessage =
      'تم تهيئة هيكل المشروع، والثيم العربي (RTL)، وقاعدة البيانات المحلية '
      'في المراحل القادمة.';
  static const String version = 'الإصدار 1.0.0';
  static const String loading = 'جارٍ التحميل...';
  static const String confirm = 'تأكيد';
  static const String cancel = 'إلغاء';
  static const String save = 'حفظ';
  static const String close = 'إغلاق';
  static const String search = 'بحث';
  static const String notes = 'ملاحظات';

  // ---------------------------------------------------------------------------
  // عناصر المخزن الثلاثة (The three managed items)
  // ---------------------------------------------------------------------------

  static const String receiptBooks = 'دفاتر سندات قبض';
  static const String creditInvoiceBooks = 'دفاتر فواتير بيع آجل';
  static const String petrol = 'بترول';

  // ---------------------------------------------------------------------------
  // حركات المخزن (Movements)
  // ---------------------------------------------------------------------------

  static const String inbound = 'الوارد';
  static const String outbound = 'المنصرف';
  static const String stockBalance = 'الرصيد الحالي';
  static const String lowStock = 'رصيد منخفض';
  static const String totalLiters = 'إجمالي اللترات';

  // ---------------------------------------------------------------------------
  // عناوين الشاشات المستقبلية (Future screen titles)
  // ---------------------------------------------------------------------------

  static const String dashboard = 'لوحة التحكم';
  static const String representatives = 'المناديب';
  static const String reports = 'التقارير';
  static const String settings = 'الإعدادات';
  static const String backupRestore = 'النسخ الاحتياطي والاستعادة';
}
