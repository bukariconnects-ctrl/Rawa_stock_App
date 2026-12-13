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
  static const String petrolLitersLabel = 'الكمية (باللتر)';
  static const String issuedPetrolLitersLabel = 'الكمية المصروفة (باللتر)';
  static const String petrolQuantityLabel = 'الكمية (لتر)';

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
      'احفظ نسخة احتياطية دوريًا على Google Drive أو واتساب حتى لا تفقد '
      'بياناتك عند تغيير الجهاز أو حذف التطبيق.';
  static const String saved = 'تم الحفظ بنجاح.';

  // ---------------------------------------------------------------------------
  // المرحلة الخامسة (Phase 5 — inbound/outbound forms & signatures)
  // ---------------------------------------------------------------------------

  // العناوين (Titles)
  static const String inboundFormTitle = 'سند وارد جديد';
  static const String outboundFormTitle = 'سند صرف جديد';
  static const String inboundFormSubtitle = 'استلام أصناف من الإدارة';
  static const String outboundFormSubtitle = 'صرف أصناف إلى مندوب';
  static const String transactionDetails = 'تفاصيل الحركة';
  static const String signaturesOptional = 'التوقيعات (اختيارية)';

  // الطابع الزمني (Timestamp)
  static const String transactionTime = 'بيانات الحركة';
  static const String dateLabel = 'التاريخ';
  static const String timeLabel = 'الوقت';
  static const String dayLabel = 'اليوم';
  static const String autoCapturedNote =
      'يُسجَّل التاريخ والوقت واليوم تلقائيًا عند فتح السند.';

  // الأصناف والكميات (Items & quantities)
  static const String selectItem = 'الصنف';
  static const String currentBalance = 'الرصيد الحالي';
  static const String availableBalance = 'المتاح';
  static const String bookQuantityLabel = 'الكمية (عدد الدفاتر)';
  static const String receivedPetrolTotal = 'إجمالي البترول المستلم';
  static const String issuedPetrolTotal = 'إجمالي البترول المنصرف';
  static const String serialFromLabel = 'من رقم';
  static const String serialToLabel = 'إلى رقم';
  static const String serialToInvalid =
      '«إلى رقم» يجب أن يكون أكبر من أو يساوي «من رقم».';
  static const String serialNote =
      'يُدخَل نطاق أرقام الصفحات، ويُحسب عدد الدفاتر تلقائيًا'
      ' (دفاتر كاملة فقط).';
  static const String validForIssue = 'صالح للصرف';
  static const String sheetUnit = 'ورقة';

  // الأطراف والملاحظات (Parties & notes)
  static const String delivererFromAdmin = 'اسم المُسلِّم (من الإدارة)';
  static const String receiverKeeper = 'اسم المستلم (أمين المخزن)';
  static const String delivererKeeper = 'اسم المُسلِّم (أمين المخزن)';
  static const String representativeLabel = 'المندوب';
  static const String selectRepresentative = 'اختر المندوب';
  static const String extraNotes = 'ملاحظات إضافية';
  static const String partiesAndNotes = 'الأطراف والملاحظات';
  static const String extraNotesHint = 'ملاحظات اختيارية (اختياري)';
  static const String noActiveRepresentatives =
      'لا يوجد مندوبون نشطون. أضف مندوبًا أولًا لتسجيل الصرف.';
  static const String openRepresentativesScreen = 'فتح شاشة المناديب';
  static const String representativeRequired = 'اختر المندوب أولًا.';

  // التوقيعات (Signatures)
  static const String signatureOptionalNote =
      'التوقيع اختياري — في حال عدم التوقيع تُترك الخانة فارغة للتوقيع '
      'اليدوي بعد الطباعة';
  static const String drawSignatureAction = 'رسم التوقيع';
  static const String clearSignatureAction = 'مسح';
  static const String useDefaultSignature = 'استخدام التوقيع الافتراضي';
  static const String unsignedBox = 'غير موقّع';
  static const String delivererSignatureLabel = 'توقيع المُسلِّم';
  static const String receiverSignatureLabel = 'توقيع المستلم';
  static const String delivererKeeperSignatureLabel =
      'توقيع أمين المخزن (المُسلِّم)';
  static const String receiverRepresentativeSignatureLabel =
      'توقيع المندوب (المستلم)';
  static const String receiverKeeperSignatureLabel =
      'توقيع أمين المخزن (المستلم)';

  // الحفظ والتأكيد (Submit & confirmation)
  static const String saveInbound = 'حفظ سند الوارد';
  static const String saveOutbound = 'حفظ سند الصرف';
  static const String saving = 'جارٍ الحفظ...';
  static const String inboundSaved = 'تم تسجيل سند الوارد بنجاح.';
  static const String outboundSaved = 'تم تسجيل سند الصرف بنجاح.';
  static const String recordAnother = 'تسجيل سند آخر';
  static const String backToHome = 'العودة للرئيسية';
  static const String printPdfA5 = 'طباعة / مشاركة سند PDF (A5)';
  static const String updateBalances = 'الأرصدة الحالية';

  // رسائل التحقق (Validation messages)
  static const String requiredField = 'هذا الحقل مطلوب.';
  static const String invalidInteger = 'أدخل عددًا صحيحًا صحيحًا.';
  static const String invalidDecimal = 'أدخل رقمًا صحيحًا (مثال: 7 أو 7.5).';
  static const String quantityPositive = 'يجب أن تكون الكمية أكبر من صفر.';
  static const String quantityNegative = 'الكمية لا يمكن أن تكون سالبة.';
  static const String petrolTotalPositive =
      'يجب إدخال كمية بترول أكبر من صفر (باللتر).';

  // ---------------------------------------------------------------------------
  // المرحلة السادسة (Phase 6 — PDF vouchers & consolidated reports)
  // ---------------------------------------------------------------------------

  // مركز التقارير (Reports hub)
  static const String reportsHubSubtitle =
      'معاينة وطباعة ومشاركة القسائم والتقارير';
  static const String dailyReportSection = 'تقرير الحركة اليومي';
  static const String dailyReportHint =
      'حركة الوارد والمنصرف في يوم واحد مع ملخص الأرصدة الحالية.';
  static const String monthlyReportSection =
      'التقرير الشهري للوارد والمنصرف';
  static const String monthlyReportHint =
      'إجماليات شهر أو فترة مخصصة مع تفاصيل الحركات.';
  static const String statementReportSection = 'كشف مسحوبات مندوب';
  static const String statementReportHint =
      'إجماليات المندوب مع تفصيل مسحوباته من الدفاتر والبترول.';
  static const String reportDateLabel = 'تاريخ التقرير';
  static const String chooseDate = 'اختر التاريخ';
  static const String monthLabel = 'الشهر';
  static const String yearLabel = 'السنة';
  static const String customPeriod = 'فترة مخصصة';
  static const String customPeriodHint = 'استخدام فترة مخصصة بدل الشهر';
  static const String choosePeriod = 'اختر الفترة';
  static const String periodLabel = 'الفترة';
  static const String allPeriods = 'كل الفترات';
  static const String previewPrintDaily = 'معاينة وطباعة التقرير اليومي';
  static const String previewPrintMonthly = 'معاينة وطباعة التقرير الشهري';
  static const String previewPrintStatement = 'معاينة وطباعة كشف المندوب';
  static const String noRepresentativesAvailable =
      'لا يوجد مناديب مسجّلون بعد. أضف مندوبًا أولًا.';

  // عناوين مستندات PDF (PDF document titles)
  static const String inboundVoucherTitle = 'سند استلام مخزني (وارد)';
  static const String outboundVoucherTitle = 'سند صرف مخزني (منصرف)';
  static const String dailyReportTitle = 'تقرير حركة المخزن اليومي';
  static const String monthlyReportTitle = 'التقرير الشهري للوارد والمنصرف';
  static const String representativeStatementTitle = 'كشف مسحوبات المندوب';

  // ترويسة PDF (PDF letterhead)
  static const String pdfTelePhone = 'Tele No.';
  static const String pdfMobilePhone = 'Mob No.';
  static const String pdfPoBox = 'P.O.Box';

  // جداول PDF (PDF tables)
  static const String quantityDetails = 'تفاصيل الكمية';
  static const String unitLabel = 'الوحدة';
  static const String totalBooksLabel = 'إجمالي الدفاتر';
  static const String summaryColumn = 'البيان';
  static const String valueColumn = 'القيمة';
  static const String itemColumn = 'الصنف';
  static const String totalInboundColumn = 'إجمالي الوارد';
  static const String totalOutboundColumn = 'إجمالي المنصرف';
  static const String remainingColumn = 'الرصيد الحالي';
  static const String thresholdColumn = 'الحد الأدنى';
  static const String timeColumn = 'الوقت';
  static const String quantityColumn = 'الكمية';
  static const String notesColumn = 'ملاحظات';
  static const String stockSummarySection = 'ملخص الأرصدة الحالية';
  static const String periodTotalsSection = 'إجماليات الفترة حسب الصنف';
  static const String inboundSection = 'حركات الوارد';
  static const String outboundSection = 'حركات المنصرف';
  static const String noDailyInbound = 'لا توجد حركات وارد في هذا اليوم';
  static const String noDailyOutbound = 'لا توجد حركات منصرف في هذا اليوم';
  static const String noPeriodInbound = 'لا توجد حركات وارد في هذه الفترة';
  static const String noPeriodOutbound = 'لا توجد حركات منصرف في هذه الفترة';
  static const String noStatementOutbound = 'لا توجد حركات منصرف لهذا المندوب';
  static const String receiptBooksShort = 'دفاتر سندات القبض';
  static const String invoiceBooksShort = 'دفاتر فواتير البيع الآجل';
  static const String petrolLitersShort = 'البترول (لتر)';
  static const String pdfPage = 'صفحة';
  static const String pdfOf = 'من';

  // المعاينة والمشاركة (Preview & sharing)
  static const String pdfGenerating = 'جارٍ إنشاء ملف PDF...';
  static const String pdfError = 'تعذّر إنشاء ملف PDF. حاول مرة أخرى.';
  static const String sharePdf = 'مشاركة';
  static const String pdfPreviewTitle = 'معاينة المستند';
  static const String generatedBy = 'أُصدر بواسطة';

  // ---------------------------------------------------------------------------
  // المرحلة السابعة (Phase 7 — audit log, backup & restore)
  // ---------------------------------------------------------------------------

  // النسخ الاحتياطي والاستعادة (Backup & restore)
  static const String backupSection = 'النسخ الاحتياطي والاستعادة';
  static const String shareBackup = 'مشاركة نسخة احتياطية';
  static const String saveBackupToDevice = 'حفظ نسخة احتياطية في الجهاز';
  static const String restoreFromBackup = 'استعادة من نسخة احتياطية';
  static const String backupShareSubject = 'نسخة احتياطية — مخزن مصنع رواء';
  static const String backupShareText =
      'نسخة احتياطية من قاعدة بيانات مخزن مصنع رواء.';
  static const String backupSaveDialogTitle = 'حفظ النسخة الاحتياطية';
  static const String backupSaved = 'تم حفظ النسخة الاحتياطية في الجهاز.';
  static const String backupSaveCancelled = 'أُلغي حفظ النسخة الاحتياطية.';
  static const String backupRestoreTitle = 'تأكيد الاستعادة';
  static const String backupRestoreWarning =
      'سيتم استبدال جميع البيانات الحالية بالنسخة المختارة، هل تريد المتابعة؟';
  static const String backupRestoreConfirm = 'استعادة الآن';
  static const String backupRestored = 'تمت استعادة النسخة الاحتياطية بنجاح.';
  static const String backupRestoreFailed =
      'تعذّرت استعادة النسخة الاحتياطية. لم تتغير بياناتك الحالية.';
  static const String backupCreateFailed =
      'تعذّر إنشاء النسخة الاحتياطية. حاول مرة أخرى.';
  static const String backupFileNotFound = 'ملف النسخة الاحتياطية غير موجود.';
  static const String backupFileTooSmall =
      'الملف صغير جدًا ولا يصلح كنسخة احتياطية.';
  static const String backupFileNotSqlite =
      'الملف ليس قاعدة بيانات SQLite صالحة.';
  static const String backupFileCorrupted =
      'تعذّر فتح الملف: قد يكون تالفًا أو غير مكتمل.';
  static const String backupMissingTables =
      'الملف لا يحتوي جداول النظام المطلوبة';
  static const String backupInvalidFile = 'النسخة الاحتياطية غير صالحة.';
  static const String backupDatabaseMissing =
      'ملف قاعدة البيانات غير موجود على الجهاز.';
  static const String backupPickFileTitle = 'اختر ملف النسخة الاحتياطية';
  static const String backupRestoreWorking = 'جارٍ استعادة النسخة...';
  static const String backupWorking = 'جارٍ إنشاء النسخة...';

  // سجل الحركات (Movement log)
  static const String movementLogTitle = 'سجل الحركات';
  static const String searchMovementsHint =
      'بحث باسم المندوب أو رقم أمر الصرف أو الملاحظات';
  static const String allMovements = 'الكل';
  static const String allItems = 'جميع الأصناف';
  static const String resetFilters = 'إعادة ضبط الفلاتر';
  static const String movementsCount = 'عدد العمليات';
  static const String noMovementsFound =
      'لا توجد حركات مطابقة للفلاتر الحالية.';
  static const String signedDocument = 'موقّع';
  static const String filtersTitle = 'الفلاتر';

  // ---------------------------------------------------------------------------
  // المرحلة التاسعة (Phase 9 — accounting PDF, per-item filters, Arabic names)
  // ---------------------------------------------------------------------------

  // فلاتر الأصناف (Per-item filters)
  static const String itemFilterLabel = 'تصفية حسب الصنف';
  static const String allItemsOption = 'جميع الأصناف';
  static const String statementItemFilter = 'عرض الكشف حسب الصنف';

  // جداول PDF المحاسبية (Accounting PDF tables)
  static const String totalRow = 'الإجمالي';
  static const String totalBooksRow = 'إجمالي الدفاتر';
  static const String totalLitersRow = 'إجمالي اللترات';
  static const String serialNumberColumn = 'م';
  static const String dateAndDayColumn = 'التاريخ واليوم';
  static const String booksCountColumn = 'عدد الدفاتر';
  static const String summaryTotalsSection = 'ملخص الفترة';

  // تذييل المستند (Page footer)
  static const String printedBySystem =
      'طُبع بواسطة نظام مخزن مصنع رواء';
  static const String printDateLabel = 'تاريخ الطباعة';
}
