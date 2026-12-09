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

  // ---------------------------------------------------------------------------
  // المرحلة الرابعة (Phase 4 — dashboard, representatives, settings)
  // ---------------------------------------------------------------------------

  static const String home = 'الرئيسية';
  static const String movementLog = 'سجل الحركات';
  static const String liveBalances = 'الأرصدة الحالية';
  static const String quickActions = 'إجراءات سريعة';
  static const String registerInbound = 'تسجيل وارد';
  static const String registerOutbound = 'تسجيل صرف';
  static const String latestMovements = 'آخر الحركات';
  static const String latestInbound = 'آخر الوارد';
  static const String latestOutbound = 'آخر المنصرف';
  static const String noMovements = 'لا توجد حركات مسجّلة بعد.';
  static const String lowStockAlerts = 'تنبيه: أرصدة منخفضة';
  static const String minimumThreshold = 'الحد الأدنى';
  static const String keeperLabel = 'أمين المخزن';
  static const String bookUnit = 'دفتر';
  static const String literUnit = 'لتر';
  static const String canUnit = 'دبة';

  // المناديب (Representatives)
  static const String addRepresentative = 'إضافة مندوب';
  static const String editRepresentative = 'تعديل مندوب';
  static const String activeOnly = 'النشطون فقط';
  static const String all = 'الكل';
  static const String activeStatus = 'نشط';
  static const String inactiveStatus = 'معطّل';
  static const String representativeStatement = 'كشف المسحوبات';
  static const String searchRepresentativeHint =
      'ابحث بالاسم أو الهاتف أو الخط';
  static const String noRepresentatives = 'لا يوجد مناديب مطابقون.';
  static const String representativeName = 'اسم المندوب';
  static const String phone = 'الهاتف';
  static const String routeOrVehicle = 'الخط / المركبة';
  static const String nameRequired = 'الاسم مطلوب.';
  static const String representativeSaved = 'تم حفظ بيانات المندوب.';
  static const String addFirstRepresentative =
      'أضف أول مندوب من الزر بالأسفل.';

  // كشف المندوب (Statement)
  static const String fromDate = 'من تاريخ';
  static const String toDate = 'إلى تاريخ';
  static const String clearFilter = 'إلغاء التصفية';
  static const String exportPdfA4 = 'استخراج كشف PDF (A4)';
  static const String statementMovements = 'حركات المنصرف';
  static const String noStatementMovements =
      'لا توجد حركات منصرف لهذا المندوب في الفترة المحددة.';
  static const String adminOrderNumber = 'رقم أمر الصرف';
  static const String netCans20L = 'دبب 20 لتر (صافي)';
  static const String netCans15L = 'دبب 15 لتر (صافي)';
  static const String looseLiters = 'لترات مباشرة';

  // الإعدادات (Settings)
  static const String keeperAndSignature = 'أمين المخزن والتوقيع الافتراضي';
  static const String saveName = 'حفظ الاسم';
  static const String drawSignature = 'رسم / تغيير التوقيع';
  static const String deleteSignature = 'حذف التوقيع';
  static const String noSignature = 'لا يوجد توقيع محفوظ';
  static const String signaturePadTitle = 'توقيع أمين المخزن';
  static const String itemSettings = 'إعدادات الأصناف وحدود التنبيه';
  static const String minStockThreshold = 'الحد الأدنى للمخزون';
  static const String sheetsPerBook = 'صفحات الدفتر';
  static const String factoryHeader = 'بيانات ترويسة مصنع رواء';
  static const String factoryNameAr = 'اسم المصنع (عربي)';
  static const String factoryBranchAr = 'الفرع';
  static const String factoryAddressAr = 'العنوان (عربي)';
  static const String factoryAddressEn = 'العنوان (إنجليزي)';
  static const String factoryPhone = 'هاتف';
  static const String factoryMobile = 'موبايل';
  static const String factoryPoBox = 'صندوق البريد';
  static const String saveHeader = 'حفظ الترويسة';
  static const String backupNote =
      'النسخ الاحتياطي والاستعادة سيتم تفعيلها في المرحلة 7';
  static const String saved = 'تم الحفظ بنجاح.';
}
