# سجل التغييرات — Change Log

> ## ⚠️ تعليمات إلزامية
> **يجب تحديث هذا الملف (إضافة قسم جديد) في نهاية كل مرحلة تطوير وبعد أي تغيير جوهري في المشروع.**
> كل إضافة يجب أن تتضمن: **التاريخ، رقم المرحلة، ملخص ما تم إنشاؤه/تعديله، هيكل المجلدات، الحزم والإصدارات، نتيجة `flutter analyze`، وأي ملاحظات على الأصول اليدوية.**
> لا تُعتبر أي مرحلة مكتملة قبل تحديث هذا السجل.

---

## [المرحلة 1] — 2026-12-08 — التأسيس والتوثيق

### 1. الملخص — Summary

تم تأسيس المشروع بالكامل ضمن نطاق المرحلة الأولى فقط:

- إنشاء ملف المواصفات الفنية والوظيفية `system_overview.md` (عربي/إنجليزي) مع القرارات المعمارية وهيكل المجلدات وخارطة المراحل.
- إنشاء هذا الملف `system_change_log.md` مع تعليمات التحديث الإلزامية.
- بناء هيكل `lib/` المنظَّم حسب الطبقات (core / models / database / providers / services / screens / widgets).
- تهيئة الثيم: Material 3 بالهوية الزرقاء لمياه رواء + خط Cairo + دعم عربي RTL كامل.
- إضافة جميع الاعتماديات الأساسية وتسجيل مجلدات الأصول والخط في `pubspec.yaml`.
- إنشاء شاشة تهيئة أولية `InitialSetupScreen` تعرض اسم المصنع وترويسته وتؤكد جاهزية المرحلة الأولى.
- استبدال تطبيق العدّاد الافتراضي واختباره باختبار دخاني عربي.

**لم يتم** (حسب النطاق المطلوب): إنشاء أي جداول SQLite، أو نماذج بيانات، أو شاشات وظيفية، أو مولّدات PDF.

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `system_overview.md` | جديد | المواصفات الكاملة + القرارات المعمارية + خارطة المراحل |
| `system_change_log.md` | جديد | هذا السجل |
| `pubspec.yaml` | معدّل | الاعتماديات + الأصول + خط Cairo + الوصف |
| `lib/main.dart` | معدّل | نقطة الدخول: `ar` + RTL + الثيم + الشاشة الأولية |
| `lib/core/constants/app_colors.dart` | جديد | لوحة ألوان الهوية |
| `lib/core/constants/app_strings.dart` | جديد | النصوص العربية المركزية |
| `lib/core/constants/factory_info.dart` | جديد | ترويسة المصنع الرسمية ومسارات الشعار |
| `lib/core/theme/app_theme.dart` | جديد | ثيم Material 3 + Cairo |
| `lib/core/utils/date_formatter.dart` | جديد | تنسيق التاريخ/الوقت/اليوم بالعربية (placeholder) |
| `lib/screens/initial_setup_screen.dart` | جديد | شاشة تهيئة المرحلة الأولى |
| `test/widget_test.dart` | معدّل | اختبار دخاني عربي بدل اختبار العدّاد |
| `lib/models/.gitkeep` … | جديد | مجلدات فارغة محجوزة للمراحل القادمة |

### 3. هيكل المجلدات — Folder Structure

```
rawa_stock_app/
├── system_overview.md
├── system_change_log.md
├── pubspec.yaml
├── assets/
│   ├── images/           # rawaa_logo.png — rawaa_header.png (جاهزة)
│   └── fonts/            # Cairo-Regular.ttf (جاهز)
└── lib/
    ├── main.dart
    ├── core/
    │   ├── constants/{app_colors,app_strings,factory_info}.dart
    │   ├── theme/app_theme.dart
    │   └── utils/date_formatter.dart
    ├── models/           # فارغ (المرحلة 2)
    ├── database/         # فارغ (المرحلة 2)
    ├── providers/        # فارغ (المرحلة 3)
    ├── services/         # فارغ (المراحل 4+)
    ├── screens/initial_setup_screen.dart
    └── widgets/          # فارغ
```

### 4. الحزم المضافة — Dependencies (الإصدارات الفعلية من `pubspec.lock`)

| الحزمة | القيد في `pubspec.yaml` | الإصدار المستقر |
| --- | --- | --- |
| `flutter_localizations` | SDK | من Flutter SDK (Flutter 3.32.0) |
| `sqflite` | `^2.4.2` | 2.4.2 |
| `path` | `^1.9.1` | 1.9.1 |
| `path_provider` | `^2.1.5` | 2.1.5 |
| `provider` | `^6.1.5+1` | 6.1.5+1 |
| `intl` | `^0.20.2` | 0.20.2 |
| `pdf` | `^3.11.3` | 3.11.3 |
| `printing` | `^5.14.3` | 5.14.3 |
| `signature` | `^6.4.0` | 6.4.0 |
| `share_plus` | `^12.0.2` | 12.0.2 |
| `file_picker` | `^11.0.3` | 11.0.3 |

- `flutter_lints` (dev): `^5.0.0` — 5.0.0
- بيئة SDK: `^3.8.0` (Flutter 3.32.0 / Dart 3.8.0)

### 5. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter pub get` | ✅ نجح (`Got dependencies!`، exit 0) |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ اختبار المرحلة الأولى نجح (`All tests passed!`) |

### 6. ملاحظات الأصول اليدوية — Manual Asset Notes

- **الشعار:** `assets/images/rawaa_logo.png` — موجود ويعرض في شاشة التهيئة (مع أيقونة مائية بديلة عند غيابه).
- **الترويسة:** `assets/images/rawaa_header.png` — موجودة ومُسجَّلة، وستُستخدم في ترويسة PDF لاحقًا.
- **الخط:** `assets/fonts/Cairo-Regular.ttf` مسجَّل باسم العائلة `Cairo` (الترخيص في `assets/fonts/OFL.txt`).
- لإضافة أوزان جديدة (Bold/SemiBold) لاحقًا: ضع الملف في `assets/fonts/` وأضف سطرًا تحت نفس العائلة في `pubspec.yaml` مع `weight`.

### 7. ملاحظات بيئة — Environment Notes

- تشغيل الأوامر يتم من داخل مجلد `rawa_stock_app/`.
- عند تشغيل التطبيق على Windows مع إضافات (plugins) قد يطلب Flutter تفعيل **Developer Mode** لإنشاء الروابط الرمزية (symlink) — خاص ببناء الويندوز فقط ولا يؤثر على `pub get` / `analyze` / `test`.
- لا يوجد مستودع Git مهيأ بعد داخل `rawa_stock_app/`.

---

## [المرحلة 2] — 2026-12-08 — النماذج وقاعدة البيانات المحلية (SQLite)

### 1. الملخص — Summary

تنفيذ طبقة البيانات كاملة دون أي Providers أو شاشات أو خدمات PDF:

- تحسين `DateFormatter`: أسماء الأيام العربية الدقيقة (السبت … الجمعة)، ودوال تخزين ISO 8601 ثابتة الطول (`yyyy-MM-ddTHH:mm:ss`) وبداية/نهاية اليوم للتصفية.
- إنشاء 6 نماذج ثابتة (immutable) مع `fromMap` / `toMap` / `copyWith`: `InventoryItem`، `Representative`، `InboundTransaction`، `OutboundTransaction`، `AppSettings`، `ItemStockSummary` + `PetrolStockDetail` + `SerialValidationResult` + `StockValidationResult`.
- إنشاء `DatabaseHelper` (Singleton) بمخطط كامل، فهارس، زرع أولي، وطبقة DAO لكل الاستعلامات.
- التحقق الذكي من صرف الدفاتر (دفاتر كاملة، منع التداخل، منع تجاوز الرصيد) والبترول (منع الرصيد السالب)، مع تنفيذ التحقق + الإدخال داخل معاملة واحدة.
- إضافة `sqflite_common_ffi` كاعتمادية تطوير و13 اختبار قاعدة بيانات على قاعدة في الذاكرة.

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `lib/core/utils/date_formatter.dart` | معدّل | أسماء أيام دقيقة + `toStorage` / `fromStorage` / `startOfDay` / `endOfDay` |
| `lib/core/constants/factory_info.dart` | معدّل | إضافة `branchAr` و`poBox` لاستخدامهما في إعدادات الترويسة |
| `lib/models/item_model.dart` | جديد | `InventoryItem` + أكواد العناصر وسعات الدبب |
| `lib/models/representative_model.dart` | جديد | `Representative` مع `is_active` كـ 1/0 |
| `lib/models/inbound_transaction_model.dart` | جديد | `InboundTransaction` مع تواقيع BLOB وحقول الانضمام |
| `lib/models/outbound_transaction_model.dart` | جديد | `OutboundTransaction` مع نطاق الأرقام والدبب واللترات |
| `lib/models/app_settings_model.dart` | جديد | `AppSettings` (صف واحد id = 1) + `AppSettings.defaults()` |
| `lib/models/stock_summary_model.dart` | جديد | `ItemStockSummary`, `PetrolStockDetail`, `SerialValidationResult`, `StockValidationResult` |
| `lib/database/database_helper.dart` | جديد | Singleton + المخطط + الفهارس + الزرع + كل استعلامات DAO |
| `lib/database/validation_exception.dart` | جديد | `OutboundValidationException` برسالة عربية |
| `test/database_test.dart` | جديد | 13 اختبار قاعدة بيانات (في الذاكرة) |
| `pubspec.yaml` | معدّل | إضافة `sqflite_common_ffi` في `dev_dependencies` |

### 3. هيكل المجلدات المحدّث — Updated Folder Structure

```
lib/
├── core/
│   ├── constants/{app_colors,app_strings,factory_info}.dart
│   ├── theme/app_theme.dart
│   └── utils/date_formatter.dart
├── models/
│   ├── item_model.dart
│   ├── representative_model.dart
│   ├── inbound_transaction_model.dart
│   ├── outbound_transaction_model.dart
│   ├── app_settings_model.dart
│   └── stock_summary_model.dart
├── database/
│   ├── database_helper.dart
│   └── validation_exception.dart
├── providers/          # فارغ (المرحلة 3)
├── services/           # فارغ
├── screens/initial_setup_screen.dart
└── widgets/            # فارغ
test/
├── widget_test.dart
└── database_test.dart
```

### 4. الاعتماديات المضافة — Dependencies

| الحزمة | النوع | القيد | الإصدار المستقر |
| --- | --- | --- | --- |
| `sqflite_common_ffi` | dev_dependency | `^2.3.6` | 2.3.6 |

- لم تُضف أي اعتمادية تشغيل جديدة في هذه المرحلة (استُخدمت `sqflite` و`path` الموجودتان).

### 5. مخطط قاعدة البيانات — Database Schema (v1)

- **ملف القاعدة:** `rawaa_warehouse.db` — الإصدار `1` — `PRAGMA foreign_keys = ON` في `onConfigure`.
- **الجداول:** `items`, `representatives`, `inbound_transactions`, `outbound_transactions`, `app_settings` (`CHECK (id = 1)`).
- **الفهارس:** `idx_inbound_item_id`, `idx_inbound_transaction_date`, `idx_outbound_item_id`, `idx_outbound_representative_id`, `idx_outbound_transaction_date`, `idx_outbound_serial_range (item_id, serial_from, serial_to)`.
- **الزرع:** 3 عناصر (`receipt_books` 5/50، `invoice_books` 5/50، `petrol` 100/0 لتر) + صف إعدادات افتراضي من `FactoryInfo`.
- **تخزين التاريخ:** نص ISO 8601 ثابت الطول بالتوقيت المحلي (`DateFormatter.toStorage`).
- **التواقيع:** أعمدة `BLOB` قابلة لـ NULL.

### 6. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter pub get` | ✅ نجح (exit 0) |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (14 اختبارًا: 13 قاعدة بيانات + 1 واجهة) |

### 7. ملاحظات — Notes

- `DatabaseHelper.configureForTesting(path:, factory:)` و`resetConfiguration()` تسمحان بتشغيل الاختبارات على `inMemoryDatabasePath` دون لمس القرص، و`getDatabasePath()` / `closeDatabase()` جاهزتان للنسخ الاحتياطي لاحقًا.
- إدخال المنصرف يتم داخل `db.transaction` مع إعادة التحقق داخلها، فأي فشل يرمي `OutboundValidationException` ويُلغي الإدخال بالكامل (لا رصيد سالب ولا نطاق متداخل).
- كل الاستعلامات تستخدم `?` و`whereArgs`؛ أسماء الجداول/الأعمدة المستخدمة في `SUM` ثوابت داخلية فقط.
- الاختبارات كشفت خطأين في توقعات الاختبار نفسها (عدد دفاتر النطاق 51–100 = دفتر واحد، وتحديث مندوب معطّل يجب أن يبدأ من النسخة المحدّثة) وتم تصحيحهما؛ لم تُخفَّف أي تحققات.
- لم تُنشأ أي Providers أو شاشات وظيفية أو خدمات PDF — كما هو مطلوب لنطاق المرحلة 2.

---

## [المرحلة 3] — 2026-12-08 — إدارة الحالة ومنطق الأرصدة (Providers)

### 1. الملخص — Summary

تنفيذ طبقة إدارة الحالة كاملة فوق طبقة البيانات الجاهزة، **بدون أي شاشات
وظيفية** (لا لوحة تحكم، لا نماذج وارد/منصرف، لا إعدادات/مناديب UI) وبدون
مكوّنات توقيع أو خدمات PDF أو نسخ احتياطي:

- `SettingsProvider`: تحميل وحفظ صف الإعدادات الوحيد، تحديث اسم أمين المخزن،
  وحفظ/مسح التوقيع الافتراضي (تمرير `null` صراحةً يمسحه من قاعدة البيانات).
- `RepresentativeProvider`: قائمة النشطين (لقوائم الاختيار) وقائمة كل
  المناديب (لشاشة الإدارة)، إضافة/تحديث/تفعيل وتعطيل، وحساب كشف حركة
  المندوب بالإجماليات حسب كود العنصر.
- `InventoryProvider`: العناصر والأرصدة وتفصيل البترول وآخر الحركات،
  تسجيل الوارد والمنصرف، التحقق قبل الصرف، تحديث حدود المخزون، وتصفية سجلات
  الحركة. كل أخطاء التحقق العربية تُنقل إلى `errorMessage` بدل رميها للواجهة.
- ربط المزوّدات الثلاثة في `main.dart` عبر `MultiProvider`، مع إمكانية تمرير
  مزوّدات جاهزة (DI) للاختبارات.

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `lib/providers/settings_provider.dart` | جديد | `SettingsProvider` (تحميل/حفظ الإعدادات، الاسم، التوقيع الافتراضي ومسحه) |
| `lib/providers/representative_provider.dart` | جديد | `RepresentativeProvider` (قائمتان + إدارة + كشف حركة) |
| `lib/providers/inventory_provider.dart` | جديد | `InventoryProvider` (أرصدة، وارد/منصرف، تحقق، سجلات) |
| `lib/models/representative_statement_summary.dart` | جديد | `RepresentativeStatementSummary` (كشف مندوب ثابت مع إجماليات) |
| `lib/core/utils/error_messages.dart` | جديد | `describeDatabaseError` لتحويل أخطاء الطبقة إلى رسالة عربية |
| `lib/main.dart` | معدّل | `MultiProvider` بالمزوّدات الثلاثة + تحميل أولي، و`InitialSetupScreen` كما هي |
| `test/providers_test.dart` | جديد | 24 اختبارًا للمزوّدين على قاعدة في الذاكرة |
| `test/widget_test.dart` | معدّل | تهيئة `sqflite_common_ffi` + مزوّدين جاهزين قبل البناء |

### 3. هيكل المجلدات المحدّث — Updated Folder Structure

```
lib/
├── core/
│   ├── constants/{app_colors,app_strings,factory_info}.dart
│   ├── theme/app_theme.dart
│   └── utils/{date_formatter,error_messages}.dart
├── models/
│   ├── item_model.dart
│   ├── representative_model.dart
│   ├── inbound_transaction_model.dart
│   ├── outbound_transaction_model.dart
│   ├── app_settings_model.dart
│   ├── stock_summary_model.dart
│   └── representative_statement_summary.dart
├── database/
│   ├── database_helper.dart
│   └── validation_exception.dart
├── providers/
│   ├── settings_provider.dart
│   ├── representative_provider.dart
│   └── inventory_provider.dart
├── services/           # فارغ (المراحل 4+)
├── screens/initial_setup_screen.dart
└── widgets/            # فارغ
test/
├── widget_test.dart
├── database_test.dart
└── providers_test.dart
```

### 4. الاعتماديات المضافة — Dependencies

| الحزمة | النوع | القيد | الإصدار المستقر |
| --- | --- | --- | --- |
| `provider` | dependency (موجودة من المرحلة 1، أول استخدام فعلي) | `^6.1.5+1` | 6.1.5+1 |

- لم تُضف أي حزمة جديدة في هذه المرحلة.

### 5. واجهات المزوّدين — Provider API

- **`SettingsProvider`**: `settings`, `isLoading`, `errorMessage`,
  `warehouseKeeperName`, `hasDefaultSignature` +
  `loadSettings`, `updateSettings`, `updateKeeperName`,
  `updateDefaultSignature(Uint8List?)`, `clearError`.
- **`RepresentativeProvider`**: `activeRepresentatives`,
  `allRepresentatives`, `isLoading`, `errorMessage` +
  `loadRepresentatives`, `addRepresentative`, `updateRepresentative`,
  `toggleRepresentativeActive`, `getRepresentativeStatement`, `clearError`.
- **`InventoryProvider`**: `items`, `stockSummaries`, `petrolDetail`,
  `recentInbound`, `recentOutbound`, `isLoading`, `errorMessage`,
  `receiptBooksSummary`, `invoiceBooksSummary`, `petrolSummary`,
  `lowStockAlerts`, `hasLowStockAlerts`, `getItemByCode` +
  `loadAll`, `refreshBalances`, `recordInbound`, `validateBookOutbound`,
  `validatePetrolOutbound`, `recordOutbound`, `updateItemSettings`,
  `fetchInboundHistory`, `fetchOutboundHistory`, `getInboundById`,
  `getOutboundById`, `clearError`.
- كل مزوّد يقبل `DatabaseHelper` في المُنشئ (افتراضيًا `DatabaseHelper.instance`)
  لتسهيل الاختبار وحقن التبعيات.

### 6. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (38 اختبارًا: 13 قاعدة بيانات + 24 مزوّدًا + 1 واجهة) |

### 7. ملاحظات — Notes

- **مسح التوقيع الافتراضي يعمل فعليًا:** `AppSettings.copyWith` يستخدم نمط
  sentinel، فتمرير `null` إلى `updateDefaultSignature` يُخزَّن NULL في
  `default_keeper_signature` (مُغطّى باختبار يقرأ القيمة من قاعدة البيانات).
  لم تكن هناك حاجة لتعديل `updateAppSettings` — فهو يكتب كل الأعمدة بما فيها
  القيم الفارغة.
- **رسائل الأخطاء:** كل استثناءات `OutboundValidationException` والتحقق من
  الرصيد تُلتقط داخل `InventoryProvider` وتُعرض عبر `errorMessage`، فلا تصل
  استثناءات إلى الواجهة.
- **تنبيه الرصيد المنخفض** يأتي من `ItemStockSummary.isLowStock`
  (`remaining <= minStockThreshold`)، ويُحدَّث فورًا بعد أي وارد/منصرف أو
  تعديل حد أدنى لأن `refreshBalances` تُعيد قراءة الملخّصات.
- **آخر الحركات** (`recentInbound` / `recentOutbound`) تُقتطع محليًا إلى
  `InventoryProvider.recentTransactionsLimit = 20` من استعلامات المرحلة 2
  المرتّبة تنازليًا، دون تعديل توقيعات `DatabaseHelper`.
- **لم يُنشأ** أي من: لوحة التحكم، شاشات الوارد/المنصرف/الإعدادات/المناديب،
  مكوّنات التوقيع، خدمات PDF، أو النسخ الاحتياطي — كما هو مطلوب لنطاق المرحلة 3.
- `flutter analyze` أول مرة أبلغ عن استيراد غير ضروري (`dart:typed_data` في
  `settings_provider.dart`) فأُزيل؛ ثم أعاد التحليل النتيجة النظيفة.

---

## [المرحلة 4] — 2026-12-09 — لوحة التحكم، المناديب، الإعدادات، ولوحة التوقيع

### 1. الملخص — Summary

تنفيذ واجهات المرحلة 4 فقط (بدون نماذج وارد/منصرف، بدون PDF، بدون نسخ
احتياطي/استعادة):

- ثلاث مكوّنات مشتركة: نافذة رسم التوقيع (`showSignaturePadDialog`)، بطاقة
  رصيد العنصر (`StockBalanceCard`)، وشاشة/رسالة «قيد التجهيز» الآمنة.
- `DashboardScreen`: شعار + اسم المخزن + اسم أمين المخزن، سحب للتحديث،
  تنبيه أحمر للأرصدة المنخفضة، ثلاث بطاقات أرصدة (البترول بتفصيل الدبب
  واللترات المباشرة)، أربع إجراءات سريعة، وقسم آخر الحركات مع تبديل
  وارد/منصرف وحالة فارغة.
- `MainShellScreen`: `NavigationBar` بأربعة تبويبات (الرئيسية، سجل الحركات،
  المناديب، الإعدادات) مع `IndexedStack` لحفظ حالة التبويبات، وزر إضافة
  مندوب عائم في تبويب المناديب.
- `RepresentativesScreen`: بحث بالاسم/الهاتف/الخط، تصفية «النشطون فقط/الكل»،
  بطاقات المناديب مع شارة الحالة ومفتاح التفعيل والتعديل، ونافذة إضافة/تعديل
  بتحقق من الاسم.
- `RepresentativeStatementScreen`: بيانات المندوب، تصفية بالفترة مع إلغاء
  التصفية، بطاقات إجماليات (سندات قبض، فواتير آجل، بترول بتفصيل 20/15/
  لترات مباشرة)، وقائمة حركات المنصرف مع نطاق الأرقام أو الدبب، وزر
  «استخراج كشف PDF (A4)» يعرض رسالة المرحلة 6.
- `SettingsScreen`: اسم أمين المخزن، معاينة/رسم/حذف التوقيع الافتراضي، حدود
  التنبيه وعدد صفحات الدفتر لكل صنف، بيانات ترويسة المصنع، وملاحظة النسخ
  الاحتياطي (المرحلة 7).
- ربط `MainShellScreen` كشاشة رئيسية في `main.dart` بدل `InitialSetupScreen`،
  وإضافة اختبارات واجهة للمرحلة 4.

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `lib/widgets/signature_pad_dialog.dart` | جديد | `showSignaturePadDialog` + نافذة رسم (مسح/إلغاء/حفظ، تحرير المتحكم) |
| `lib/widgets/stock_balance_card.dart` | جديد | بطاقة رصيد M3 + شارة رصيد منخفض + تفصيل إضافي (`StockBreakdownEntry`) |
| `lib/widgets/coming_soon_placeholder.dart` | جديد | `showComingSoonMessage` + `ComingSoonPlaceholder` |
| `lib/core/utils/number_formatter.dart` | جديد | تنسيق الكميات واللترات والدبب والدفاتر |
| `lib/screens/dashboard_screen.dart` | جديد | لوحة التحكم + `RawaaAppBar` المشترك |
| `lib/screens/main_shell_screen.dart` | جديد | الهيكل بتبويبات `NavigationBar` + `MovementLogPlaceholderScreen` |
| `lib/screens/representatives_screen.dart` | جديد | إدارة المناديب + `RepresentativeFormDialog` |
| `lib/screens/representative_statement_screen.dart` | جديد | كشف المسحوبات مع تصفية الفترة والإجماليات |
| `lib/screens/settings_screen.dart` | جديد | أربعة أقسام إعدادات + بطاقة إعدادات كل صنف |
| `lib/core/constants/app_strings.dart` | معدّل | نصوص المرحلة 4 (تبويبات، مناديب، كشف، إعدادات) |
| `lib/main.dart` | معدّل | `home: MainShellScreen()` بدل `InitialSetupScreen` |
| `test/screens_test.dart` | جديد | 3 اختبارات واجهة للمرحلة 4 |
| `test/widget_test.dart` | معدّل | اختبار الإقلاع على الهيكل الرئيسي + RTL |

### 3. هيكل المجلدات المحدّث — Updated Folder Structure

```
lib/
├── core/
│   ├── constants/{app_colors,app_strings,factory_info}.dart
│   ├── theme/app_theme.dart
│   └── utils/{date_formatter,error_messages,number_formatter}.dart
├── models/            # كما في المرحلة 3 (+ representative_statement_summary)
├── database/          # كما في المرحلة 2
├── providers/         # كما في المرحلة 3
├── services/          # فارغ (المرحلة 6)
├── screens/
│   ├── dashboard_screen.dart
│   ├── main_shell_screen.dart
│   ├── representatives_screen.dart
│   ├── representative_statement_screen.dart
│   ├── settings_screen.dart
│   └── initial_setup_screen.dart   # لم يعد مستخدمًا (محفوظ للمرجع)
└── widgets/
    ├── coming_soon_placeholder.dart
    ├── signature_pad_dialog.dart
    └── stock_balance_card.dart
test/
├── widget_test.dart
├── database_test.dart
├── providers_test.dart
└── screens_test.dart
```

### 4. الاعتماديات المضافة — Dependencies

- لم تُضف أي حزمة جديدة. استُخدمت `signature` 6.4.0 و`provider` 6.1.5+1
  الموجودتان من المرحلة 1.

### 5. قرارات الواجهة — UI Decisions

- التبويبات لا تبني `Scaffold` خاصًا بها عند العرض داخل الهيكل
  (`embedded: true`)؛ الهيكل يملك شريط التطبيق مرة واحدة حتى لا تتكرر
  رسائل SnackBar بين Scaffold متداخلة.
- `InitialSetupScreen` بقي في المشروع بدون استخدام (لم يُحذف)؛ لم يُحذف أي
  ملف من المراحل السابقة.
- كل أزرار المراحل 5–7 (وارد، صرف، تقارير، PDF، سجل الحركات، النسخ
  الاحتياطي) تعرض رسالة عربية واضحة بدل شاشة فارغة أو خطأ.
- التحقق من المدخلات في الواجهة فقط لشكل الإدخال (اسم غير فارغ، رقم غير
  سالب، صفحات > 0)؛ قواعد الرصيد والتداخل تبقى في طبقة البيانات.

### 6. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (41 اختبارًا: 13 قاعدة بيانات + 24 مزوّدًا + 1 إقلاع + 3 واجهات) |

### 7. ملاحظات — Notes

- **اختبارات واجهة الحفظ تستخدم مزوّدات في الذاكرة:** عمليات `sqflite`
  لا تكتمل داخل الساعة الوهمية لاختبارات الويدجت، فخطوتا «إضافة مندوب» و
  «حفظ اسم أمين المخزن» تتحققان عبر مزوّدات وهمية في الذاكرة، بينما الحفظ
  الحقيقي في القاعدة مُغطّى في `database_test.dart` و`providers_test.dart`.
  اختبار لوحة التحكم يعمل على القاعدة الحقيقية في الذاكرة (قراءة فقط).
- **لم يُنشأ** أي من: نماذج الوارد/المنصرف (المرحلة 5)، خدمات PDF (المرحلة 6)،
  شاشة سجل تدقيق كاملة أو نسخ احتياطي/استعادة (المرحلة 7).
- تحذير `use_build_context_synchronously` ظهر في `_refresh` بلوحة التحكم
  فأُصلح بالتقاط المزوّدين قبل `await`؛ وأُضيف `dart:typed_data` إلى ملفين
  لاستخدام `Uint8List`.
- لم يُفتح التطبيق بصريًا بعد؛ لا تحقّق بصري لشاشات المرحلة 4 حتى الآن.

---
