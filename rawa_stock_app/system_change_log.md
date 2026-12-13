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
## [المرحلة 5] — 2026-12-09 — نماذج الوارد والمنصرف، التوقيعات الاختيارية، والتحقق الذكي الفوري

### 1. الملخص — Summary

تنفيذ نماذج الحركات فقط (بدون خدمات PDF للمرحلة 6، وبدون سجل تدقيق/نسخ
احتياطي للمرحلة 7):

- مكوّنان جديدان للتوقيعات والتفاصيل: `SignatureSectionCard` (توقيعان
  اختياريان مع معاينة PNG، رسم/مسح، وزر «استخدام التوقيع الافتراضي» لأمين
  المخزن) و`showInboundDetailsSheet` / `showOutboundDetailsSheet` (ورقة
  تفاصيل سفلية تعرض كل الحقول والتوقيعات وزر PDF يعرض رسالة المرحلة 6).
- مكوّنات نموذج مشتركة (`transaction_form_widgets.dart`): بطاقة قسم موحّدة،
  بطاقة التاريخ/الوقت/اليوم للقراءة فقط، محدّد الصنف الثلاثي مع رصيد كل صنف،
  صندوق الإجمالي، وشريط تحقق أخضر/أحمر.
- `InboundFormScreen`: طابع زمني تلقائي، اختيار صنف، كمية دفاتر فقط (بدون
  أرقام متسلسلة)، دبب 20/15 لترًا مع إجمالي لترات فوري للبترول، المُسلِّم من
  الإدارة (إلزامي)، المستلم مُعبّأ من اسم أمين المخزن (إلزامي)، ملاحظات
  اختيارية، توقيعات اختيارية، ومنع الإرسال المزدوج مع نافذة تأكيد
  («تسجيل سند آخر» / «العودة للرئيسية» / PDF المرحلة 6).
- `OutboundFormScreen`: مندوب من قائمة النشطين (مع تحذير وبطاقة انتقال
  لشاشة المناديب عند عدم وجودهم)، رقم أمر الصرف الإداري (إلزامي)، تحقق ذكي
  حيّ عبر المزوّد لنطاق الدفاتر (صالح/جزئي/متداخل/تجاوز الرصيد) وللبترول
  (دبب + لترات مباشرة، إجمالي فوري، منع تجاوز المتاح)، وعرض خطأ الحفظ
  البارز دون تفريغ المدخلات.
- ربط لوحة التحكم: «تسجيل وارد» و«تسجيل صرف» يفتحان النموذجين، والنقر على
  أي حركة أخيرة يفتح ورقة تفاصيلها؛ «التقارير» بقيت على رسالة المرحلة 6.

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `lib/widgets/signature_section_card.dart` | جديد | توقيعان اختياريان + معاينة + رسم/مسح + التوقيع الافتراضي |
| `lib/widgets/transaction_details_sheet.dart` | جديد | أوراق تفاصيل الوارد والمنصرف + زر PDF (المرحلة 6) |
| `lib/widgets/transaction_form_widgets.dart` | جديد | بطاقة القسم، الطابع الزمني، محدّد الصنف، صندوق الإجمالي، شريط التحقق، نص خطأ مضمّن |
| `lib/screens/inbound_form_screen.dart` | جديد | نموذج تسجيل الوارد (دفاتر/بترول) |
| `lib/screens/outbound_form_screen.dart` | جديد | نموذج تسجيل المنصرف مع التحقق الذكي الحيّ |
| `lib/screens/dashboard_screen.dart` | معدّل | ربط الإجراءين السريعين بالنموذجين + فتح ورقة التفاصيل عند النقر على الحركة |
| `lib/core/constants/app_strings.dart` | معدّل | نصوص المرحلة 5 (عناوين، حقول، توقيعات، أخطاء تحقق) |
| `test/inbound_outbound_screens_test.dart` | جديد | 7 اختبارات واجهة للوارد والمنصرف |

### 3. هيكل المجلدات المحدّث — Updated Folder Structure

```
lib/
├── core/
│   ├── constants/{app_colors,app_strings,factory_info}.dart
│   ├── theme/app_theme.dart
│   └── utils/{date_formatter,error_messages,number_formatter}.dart
├── models/            # كما في المرحلة 3
├── database/          # كما في المرحلة 2
├── providers/         # كما في المرحلة 3
├── services/          # فارغ (المرحلة 6)
├── screens/
│   ├── dashboard_screen.dart
│   ├── main_shell_screen.dart
│   ├── inbound_form_screen.dart        # جديد
│   ├── outbound_form_screen.dart       # جديد
│   ├── representatives_screen.dart
│   ├── representative_statement_screen.dart
│   ├── settings_screen.dart
│   └── initial_setup_screen.dart
└── widgets/
    ├── signature_pad_dialog.dart
    ├── signature_section_card.dart     # جديد
    ├── stock_balance_card.dart
    ├── coming_soon_placeholder.dart
    ├── transaction_details_sheet.dart  # جديد
    └── transaction_form_widgets.dart   # جديد
test/
├── widget_test.dart
├── database_test.dart
├── providers_test.dart
├── screens_test.dart
└── inbound_outbound_screens_test.dart  # جديد
```

### 4. الاعتماديات المضافة — Dependencies

- لم تُضف أي حزمة جديدة. استُخدمت `provider` 6.1.5+1 و`signature` 6.4.0
  الموجودتان منذ المرحلة 1.

### 5. قرارات الواجهة — UI Decisions

- **لا منطق قاعدة بيانات في الواجهات:** كل التحقق الفوري يستدعي
  `InventoryProvider.validateBookOutbound` / `validatePetrolOutbound`، والحفظ
  يستدعي `recordInbound` / `recordOutbound` فقط.
- **مكوّنات مشتركة بدل التكرار:** بطاقة القسم ومحدّد الصنف والطابع الزمني
  في `transaction_form_widgets.dart`، فيتطابق شكل النموذجين ويقلّ الحجم.
- **التحقق الحيّ لا يرمي استثناءات:** إن أعاد المزوّد نتيجة غير صالحة تُعرض
  رسالتها العربية في شريط أحمر، ويُمنع الحفظ المزدوج عبر `_isSaving`
  وتعطيل الزر.
- **خطأ الحفظ لا يمسّ المدخلات:** عند إرجاع `recordOutbound` قيمة `null`
  تُعرض `errorMessage` في بطاقة حمراء أعلى الزر، ثم `clearError()`.
- **منع التداخل بين طلبات التحقق:** عدّاد `_validationToken` يُهمل النتائج
  القديمة إذا تغيّر الإدخال أثناء `await`.
- **حماية التخطيط:** كل النموذجين `ListView` (تمرير + لوحة مفاتيح)،
  والحقول بأزرار `TextInputAction` وأرقام مفاتيح مناسبة، والصفوف تستخدم
  `Expanded`/`Wrap` فلا يوجد تجاوز عند 360dp.
- **عرض التاريخ:** يُلتقط `DateTime.now()` عند فتح السند ولا يتغيّر أثناء
  الإدخال، ويُعرض بالتاريخ والوقت واسم اليوم العربي.

### 6. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (48 اختبارًا: 41 سابقة + 7 جديدة) |

الاختبارات الجديدة السبعة: وارد دفاتر (وجود/غياب حقول الأرقام وزيادة الرصيد)،
وارد بترول 85 لترًا، منصرف دفاتر بنطاق صالح (2 دفتر / 100 ورقة) وخصم
الرصيد، رفض النطاق الجزئي 1–75، كشف التداخل مع مندوب سابق، منصرف بترول
62 لترًا وخصمها، ورفض كمية تتجاوز المتاح.

### 7. ملاحظات — Notes

- **اختبارات الواجهة تستخدم مزوّد مخزن في الذاكرة:** عمليات `sqflite` لا
  تكتمل داخل الساعة الوهمية لاختبارات الويدجت، فالنماذج تُختبر على مزوّد
  وهمي يحفظ الأرصدة ويُرجع رسائل تحقق مطابقة لنصوص طبقة البيانات، بينما
  التحقق الحقيقي (الدفاتر الجزئية/التداخل/الرصيد) مُغطّى في
  `database_test.dart` و`providers_test.dart`.
- **التوقيع الافتراضي:** الزر يظهر فقط إذا كان الطرف أمين المخزن وكان
  `SettingsProvider.hasDefaultSignature` صحيحًا، وينسخ الصورة إلى خانة
  التوقيع (المستخدم يستطيع بعدها مسحها).
- **لم يُنشأ** أي من: مولّد قسائم A5 أو خدمات PDF (المرحلة 6)، شاشة سجل
  تدقيق كاملة أو نسخ احتياطي/استعادة (المرحلة 7).
- أخطاء تحليل أُصلحت: استيراد غير ضروري لـ`dart:typed_data` في النموذجين
  (متوفّر عبر `flutter/services.dart`)، واستيراد غير مستخدم لـ
  `stock_summary_model.dart` في نموذج الوارد.
- لم يُفتح التطبيق بصريًا بعد؛ لا تحقّق بصري لشاشات المرحلة 5 حتى الآن.

---

## [المرحلة 6] — 2026-12-09 — محرّك PDF: قسائم A5 وتقارير A4 ومركز التقارير

### 1. الملخص — Summary

تنفيذ المرحلة السادسة كاملة فقط (بدون سجل تدقيق كامل أو نسخ احتياطي/استعادة
للمرحلة 7):

- `PdfService` جديد يبني كل مستندات PDF من مصدر واحد: الخط العربي، الترويسة
  الرسمية، الجداول، والتوقيعات.
- **قسائم فردية A5:** سند استلام مخزني (وارد) وسند صرف مخزني (منصرف) بترويسة
  المصنع، جداول كميات، ملاحظات اختيارية، ومربعا توقيع (صورة رقمية أو خانة
  فارغة بخط توقيع للتوقيع بالقلم).
- **تقارير مجمّعة A4:** التقرير اليومي، تقرير فترة (شهري أو مخصص)، وكشف
  مسحوبات مندوب — كلها بـ`pw.MultiPage` لترقيم صفحات نظيف.
- `PdfPreviewScreen` للمعاينة والطباعة والمشاركة عبر `printing`، مع زر مشاركة
  سريع في شريط التطبيق وحالات تحميل/خطأ واضحة.
- `ReportsScreen` (مركز التقارير): ثلاثة أقسام فقط (يومي، شهري/فترة، كشف مندوب)
  مع منتقيات تاريخ وفترة واختيار مندوب.
- ربط كل الأزرار البديلة السابقة: «التقارير» في لوحة التحكم، «طباعة / مشاركة
  سند PDF (A5)» في ورقة التفاصيل ونوافذ تأكيد الحفظ، و«استخراج كشف PDF (A4)»
  في شاشة كشف المندوب.
- لم تُضف أرقام قسائم تلقائية ولا أكواد QR (مؤجّلة كما في المواصفات).

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `lib/services/pdf_service.dart` | جديد | `PdfService`: خط Cairo، الترويسة، القسائم A5، التقارير A4 |
| `lib/screens/pdf_preview_screen.dart` | جديد | `PdfPreviewScreen` + `openPdfPreviewScreen` (معاينة/طباعة/مشاركة) |
| `lib/screens/reports_screen.dart` | جديد | `ReportsScreen` بثلاثة أقسام تقارير |
| `lib/screens/dashboard_screen.dart` | معدّل | «التقارير» تفتح `ReportsScreen` بدل رسالة «قادم» |
| `lib/widgets/transaction_details_sheet.dart` | معدّل | زر PDF (A5) يولّد السند ويفتح المعاينة |
| `lib/screens/inbound_form_screen.dart` | معدّل | «طباعة سند PDF» في نافذة التأكيد (يجلب السند بالمعرّف) |
| `lib/screens/outbound_form_screen.dart` | معدّل | «طباعة سند PDF» في نافذة التأكيد (يجلب السند بالمعرّف) |
| `lib/screens/representative_statement_screen.dart` | معدّل | «استخراج كشف PDF (A4)» يعمل فعليًا |
| `lib/core/constants/factory_info.dart` | معدّل | `fontAsset` لمسار خط Cairo داخل الأصول |
| `lib/core/constants/app_strings.dart` | معدّل | قسم «المرحلة السادسة»: عناوين المستندات، أعمدة الجداول، نصوص المعاينة |
| `test/pdf_service_test.dart` | جديد | 13 اختبارًا لمحرّك PDF |
| `test/reports_screen_test.dart` | جديد | 4 اختبارات واجهة لمركز التقارير |

### 3. هيكل المجلدات المحدّث — Updated Folder Structure

```
lib/
├── core/
│   ├── constants/{app_colors,app_strings,factory_info}.dart
│   ├── theme/app_theme.dart
│   └── utils/{date_formatter,error_messages,number_formatter}.dart
├── models/            # كما في المرحلة 3
├── database/          # كما في المرحلة 2
├── providers/         # كما في المرحلة 3
├── services/
│   └── pdf_service.dart
├── screens/
│   ├── main_shell_screen.dart
│   ├── dashboard_screen.dart
│   ├── inbound_form_screen.dart
│   ├── outbound_form_screen.dart
│   ├── representatives_screen.dart
│   ├── representative_statement_screen.dart
│   ├── settings_screen.dart
│   ├── reports_screen.dart          # جديد
│   └── pdf_preview_screen.dart      # جديد
└── widgets/           # كما في المرحلتين 4 و5
test/
├── widget_test.dart
├── database_test.dart
├── providers_test.dart
├── screens_test.dart
├── inbound_outbound_screens_test.dart
├── pdf_service_test.dart            # جديد
└── reports_screen_test.dart         # جديد
```

### 4. الاعتماديات — Dependencies

- لم تُضف أي حزمة جديدة: استُخدمت `pdf` 3.11.3 و`printing` 5.14.3 الموجودتان
  منذ المرحلة 1 (أول استخدام فعلي لهما في هذه المرحلة).

### 5. قرارات التنفيذ — Implementation Decisions

- **الخط إلزامي للعادي والعريض:** `pw.ThemeData.withFont(base: cairo, bold:
  cairo, italic: cairo, boldItalic: cairo)` بتحميل `Cairo-Regular.ttf` عبر
  `rootBundle.load` مرة واحدة وتخزينه مؤقتًا، فلا يرجع أي نص عربي إلى
  Helvetica. الاختبار يتحقق أن الملف يحتوي `Cairo` ولا يحتوي `Helvetica`.
- **الترويسة الرسمية:** ثلاثة أعمدة (عربي يمينًا، شعار + شعار نصي وسطًا،
  إنجليزي `ltr` يسارًا) ثم فاصل أزرق أساسي وخط رفيع بلون الـAccent.
- **RTL في الجداول:** محرّك جداول `pdf` يرتّب الأعمدة من اليسار دائمًا، لذلك
  تُعكس الأعمدة عند البناء (`_rtlTable`) ليظهر العمود الأول في أقصى اليمين،
  مع `textDirection: rtl` لكل صفحة.
- **التوقيعات:** `pw.MemoryImage` داخل الصندوق عند وجود توقيع رقمي؛ وإلا يبقى
  الصندوق فارغًا بخط توقيع أفقي. الصورة غير الصالحة تُتجاهل بأمان.
- **A5 للقسائم وA4 للتقارير:** القسائم `PdfPageFormat.a5` بهامش 16pt،
  والتقارير `PdfPageFormat.a4` بـ`MultiPage` مع ترويسة متكرّرة وترقيم صفحات.
- **توليد الملف داخل شاشة المعاينة:** `ReportsScreen` والأزرار الأخرى تفتح
  `PdfPreviewScreen` مباشرة، والشاشة تجلب/تولّد ثم تعرض — فلا توليد مزدوج
  ولا حاجة لتخزين البايتات في الشاشات.
- **جلب السند بعد الحفظ:** زر الطباعة في نافذة التأكيد يجلب الحركة عبر
  `getInboundById`/`getOutboundById` (لأن طبقة البيانات تحسب الدفاتر واللترات)
  بدل إعادة الحساب في الواجهة.

### 6. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (65 اختبارًا: 48 سابقة + 17 جديدة) |

اختبارات PDF الجديدة (13): قسيمة وارد دفاتر بدون/مع توقيع، وارد بترول، منصرف
دفاتر بنطاق أرقام بدون/مع توقيع، منصرف بترول 62 لترًا، وجود خط Cairo وغياب
Helvetica، بقاء القسيمة في صفحة A5 واحدة، التقرير اليومي فارغًا وممتلئًا،
تقرير الفترة، كشف مندوب كاملًا وفارغًا — وكلها تتحقق أن البايتات تبدأ بـ
`%PDF-`.

اختبارات مركز التقارير (4): عرض الأقسام الثلاثة باتجاه RTL، رسالة غياب
المناديب وتعطيل الزر، إظهار منتقي الفترة عند تفعيل «فترة مخصصة»، وعدم وجود
تجاوز تخطيط على عرض 360 بكسل.

### 7. ملاحظات — Notes

- تم التحقق يدويًا (خارج الاختبارات) أن ملف القسيمة يحتوي خطًا واحدًا مضمّنًا
  `Cairo-Regular` فقط ولا يحتوي `Helvetica`، وأن القسيمة تبقى صفحة واحدة حتى
  مع ملاحظات طويلة.
- الشعار يُحمَّل بـ`rootBundle` مع تراجع آمن: إذا غاب `rawaa_logo.png` يُطبع
  المستند بترويسة نصية بدون شعار.
- أزرار المعاينة لا تُضغط في اختبارات الواجهة (تفتح شاشة PDF وتولّد ملفًا
  حقيقيًا وتستدعي `printing`)؛ توليد الملفات مُغطّى في `pdf_service_test.dart`.
- لم يُنشأ: سجل تدقيق كامل، نسخ احتياطي/استعادة (المرحلة 7)، أو أي ترقيم
  تلقائي للقسائم/أكواد QR.
- لم يُفتح التطبيق بصريًا بعد؛ لا تحقّق بصري لشاشات المرحلة 6 حتى الآن.

## [المرحلة 7] — 2026-12-09 — سجل الحركات، النسخ الاحتياطي والاستعادة، والتنقية النهائية

### 1. الملخص — Summary

إتمام المرحلة السابعة والأخيرة:

- `BackupService` جديد: إنشاء نسخة احتياطية، التحقق من الملف، المشاركة، الحفظ
  في الجهاز، والاستعادة الآمنة.
- قسم **النسخ الاحتياطي والاستعادة** كامل في شاشة الإعدادات بدل بطاقة
  «سيتم تفعيلها لاحقًا».
- `MovementLogScreen` جديد: سجل موحّد للوارد والمنصرف مع بحث وتصفية (النوع،
  الصنف، المندوب، الفترة)، وفتح ورقة التفاصيل (ومعها طباعة PDF من المرحلة 6).
- حذف الشاشات/المكوّنات البديلة غير المستخدمة نهائيًا.
- التحقق من المواصفات: لا وحدة مرتجعات/تالف، ولا ترقيم قسائم تلقائي، ولا
  أكواد QR.

### 2. الملفات التي أُنشئت/عُدِّلت

| الملف | الحالة | الوصف |
| --- | --- | --- |
| `lib/services/backup_service.dart` | جديد | `BackupService` + `BackupException` (نسخ، تحقق، مشاركة، حفظ، استعادة) |
| `lib/models/backup_validation_result.dart` | جديد | `BackupValidationResult` (صلاحية + رسالة عربية + جداول ناقصة) |
| `lib/screens/movement_log_screen.dart` | جديد | `MovementLogScreen` (سجل موحّد + فلاتر + عدّاد + حالة فارغة) |
| `lib/screens/settings_screen.dart` | معدّل | قسم نسخ احتياطي كامل بثلاثة أزرار ومؤشّر انتظار |
| `lib/screens/main_shell_screen.dart` | معدّل | تبويب السجل يستخدم `MovementLogScreen` + `TickerMode` للتبويبات المخفية |
| `lib/database/database_helper.dart` | معدّل | `openReadOnlyDatabase(path)` للتحقق من ملفات النسخ (بلا تغيير توقيعات قائمة) |
| `lib/core/constants/app_strings.dart` | معدّل | نصوص المرحلة 7 + تحديث `backupNote` |
| `lib/widgets/coming_soon_placeholder.dart` | **محذوف** | لم يبقَ أي استخدام له |
| `lib/screens/initial_setup_screen.dart` | **محذوف** | شاشة المرحلة 1 البديلة، غير مستخدمة منذ المرحلة 4 |
| `test/backup_service_test.dart` | جديد | 7 اختبارات للنسخ والاستعادة والتحقق |
| `test/movement_log_screen_test.dart` | جديد | 6 اختبارات لسجل الحركات والفلاتر |
| `test/screens_test.dart` | معدّل | اختبار إضافي لقسم النسخ الاحتياطي في الإعدادات |

### 3. هيكل المجلدات النهائي — Final Folder Structure

```
lib/
├── main.dart
├── core/
│   ├── constants/{app_colors,app_strings,factory_info}.dart
│   ├── theme/app_theme.dart
│   └── utils/{date_formatter,error_messages,number_formatter}.dart
├── models/            # مصدر + إحصاءات + كشف مندوب + نتيجة تحقق النسخة
├── database/          # database_helper.dart + validation_exception.dart
├── providers/         # settings / representative / inventory
├── services/          # pdf_service.dart + backup_service.dart
├── screens/           # dashboard, inbound, outbound, representatives,
│                      # representative_statement, reports, pdf_preview,
│                      # movement_log, settings, main_shell
└── widgets/           # signature_*, transaction_*, stock_balance_card
test/
├── widget_test.dart
├── database_test.dart
├── providers_test.dart
├── screens_test.dart
├── inbound_outbound_screens_test.dart
├── pdf_service_test.dart
├── reports_screen_test.dart
├── backup_service_test.dart
└── movement_log_screen_test.dart
```

### 4. قرارات التنفيذ — Implementation Decisions

- **إغلاق القاعدة قبل النسخ/الاستبدال:** `createBackupFile` و
  `restoreFromBackupFile` يستدعيان `closeDatabase()` أولًا حتى تُكتب كل
  البيانات المعلّقة، ثم تُفتح القاعدة تلقائيًا عند أول استعلام.
- **تحقق متدرّج قبل الاستعادة:** وجود الملف ← الحجم (≥ 100 بايت) ← ترويسة
  `SQLite format 3\0` ← وجود الجداول الخمسة، برسائل عربية لكل حالة. أي فشل
  يرمي `BackupException` ولا يمسّ البيانات الحالية.
- **تنظيف الملفات الجانبية:** تُحذف `-wal` و`-shm` و`-journal` قبل استبدال
  الملف، ثم يُجرى استعلام `SELECT COUNT(*)` للتأكد من سلامة القاعدة.
- **واجهة مشاركة حديثة:** `SharePlus.instance.share(ShareParams(files: [XFile]))`
  فلا تحذيرات إهمال. و`FilePicker.pickFiles/saveFile` بصيغتها الثابتة في
  الإصدار 11.
- **بعد الاستعادة تُعاد قراءة المزوّدات الثلاثة فورًا** (الإعدادات، المناديب،
  المخزن) فيتحدّث كل شيء في الشاشة دون إعادة تشغيل.
- **تحميل السجل عند ظهور التبويب فقط:** `MovementLogScreen` يبدأ التحميل عندما
  يكون `TickerMode` مفعّلًا، والهيكل يغلّف كل تبويب بـ`TickerMode` حسب
  التحديد — فلا قراءات قاعدة بيانات لتبويبات مخفية (وكان ذلك سببًا لتعليق
  اختبارات الواجهة).
- **الخط الزمني الموحّد:** دمج الوارد والمنصرف في قائمة واحدة مرتّبة تنازليًا
  حسب وقت الحركة، مع تحديث تلقائي عند تغيّر الحركات المحمّلة (تسجيل جديد أو
  استعادة نسخة) إضافة إلى السحب للتحديث.

### 5. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (79 اختبارًا: 65 سابقة + 14 جديدة) |

اختبارات النسخ الاحتياطي (7): ملف غير موجود، ملف ليس SQLite، ملف صغير، قاعدة
ناقصة الجداول، قبول نسخة صالحة، نسخ ثم مسح ثم استعادة مع بقاء البيانات
كاملة، واستعادة ملف غير صالح ترمي خطأ ولا تمسّ البيانات.

اختبارات سجل الحركات (6): العرض العربي RTL على 360dp، تصفية الكل/وارد/منصرف،
البحث برقم أمر الصرف، تصفية الصنف (بترول)، وإعادة ضبط الفلاتر.

### 6. التحقق من نطاق المواصفات — Scope Verification

- ✅ العناصر الثلاثة فقط (سندات قبض، فواتير آجل، بترول) — لا وحدة
  مرتجعات/تالف.
- ✅ لا أرقام قسائم تلقائية، ولا أكواد QR أو باركود في الكود.
- ✅ كل قواعد التحقق في طبقة البيانات، والواجهات تعمل عبر المزوّدات.
- ✅ كل الاستعلامات بمعاملات مربوطة.
- ✅ التاريخ/الوقت/اليوم العربي، وخط Cairo، وRTL في التطبيق وPDF.

### 7. ملاحظات الجاهزية للبناء على جهاز — Build Readiness

- البناء: `flutter build apk --release` من داخل `rawa_stock_app/`.
- على ويندوز قد يطلب Flutter تفعيل **Developer Mode** لإنشاء الروابط الرمزية
  الخاصة بالإضافات — شرط للبناء فقط.
- أذونات أندرويد: `file_picker` و`share_plus` و`printing` تضيف ما تحتاجه
  تلقائيًا؛ لا أذونات تخزين إضافية مطلوبة للحفظ عبر منتقي النظام.
- أول تشغيل ينشئ القاعدة ويزرع العناصر الثلاثة (5/5/100 لتر) والإعدادات
  الافتراضية.
- تحتاج تجربة على جهاز فعلي: مشاركة نسخة احتياطية عبر واتساب، حفظها في
  الجهاز، واستعادتها، وطباعة سند A5 وتقرير A4.
- لم يُفتح التطبيق بصريًا في أي مرحلة؛ لا تحقّق بصري حتى الآن.
---

## [المرحلة 8] — 2026-12-13 — تحويل البترول إلى لترات فقط (إزالة workflow دبب 20/15)

### 1. الهدف — Goal

إدخال وصرف وعرض البترول **باللترات مباشرة** في كل أنحاء النظام (الواجهات،
الأرصدة، كشف المندوب، وتقارير PDF) مع إزالة أي مرجع ظاهر إلى دبب 20 لترًا أو
15 لترًا أو اللترات المباشرة. حُفظ توافق قاعدة البيانات مع المخطط v1.

### 2. التغييرات — Changes

**طبقة البيانات والنماذج**

- `lib/database/database_helper.dart`:
  - `insertInbound` للبترول يتحقق من `totalLiters > 0` (يرمي `ArgumentError`
    برسالة عربية) ويخزّن `totalLiters` كما هو مع تصفير `cans_20l` و`cans_15l`.
  - `validatePetrolOutbound` صار يستقبل `required double liters` فقط ويتحقق من
    `liters > 0` ومن عدم تجاوز الرصيد المتاح.
  - `insertOutbound` للبترول يتحقق من `totalLiters` داخل المعاملة ويخزّنه مع
    تصفير `cans_20l` و`cans_15l` و`loose_liters`.
  - `getPetrolStockDetail` صار يجمع `total_liters` فقط.
  - حُذفت `_calculatePetrolLiters` (لم تعد مستخدمة).
  - **لم يتغير المخطط**: الأعمدة `cans_20l` و`cans_15l` و`loose_liters` باقية
    بقيم افتراضية 0.
- `lib/models/item_model.dart`: حُذف ثابتا سعة الدبة `can20Liters`/`can15Liters`.
- `lib/models/stock_summary_model.dart`: `PetrolStockDetail` صار ثلاث قيم فقط:
  `totalInboundLiters`، `totalOutboundLiters`، `remainingLiters`.
- `lib/models/representative_statement_summary.dart`: حُذفت حقول الدبب واللترات
  المباشرة، وبقي `totalPetrolLiters`.
- `lib/models/inbound_transaction_model.dart` و`outbound_transaction_model.dart`:
  الحقول القديمة (`cans20L`، `cans15L`، `looseLiters`) باقية للتوافق مع قاعدة
  البيانات، وصارت موثّقة كأعمدة قديمة تُخزَّن 0 دائمًا.

**المزوّدات**

- `lib/providers/inventory_provider.dart`: `validatePetrolOutbound({required
  double liters})` يمرّر اللترات إلى `DatabaseHelper`.
- `lib/providers/representative_provider.dart`: حساب الكشف يجمع
  `totalPetrolLiters` فقط.

**الواجهات والـPDF والنصوص**

- `lib/screens/inbound_form_screen.dart`: حقل واحد «الكمية (باللتر)»
  (مفتاح `inbound-liters`) يقبل الكسور ويرفض الصفر، بلا مربع إجمالي.
- `lib/screens/outbound_form_screen.dart`: حقل واحد «الكمية المصروفة (باللتر)»
  (مفتاح `outbound-liters`) مع تحقق حيّ أخضر/أحمر عبر المزوّد.
- `lib/screens/dashboard_screen.dart`: بطاقة البترول بلا سطور تفصيل (اللترات
  تظهر في البطاقة نفسها).
- `lib/widgets/transaction_details_sheet.dart`: سطر واحد للبترول «الكمية (لتر)».
- `lib/screens/representative_statement_screen.dart`: حُذفت شرائح الدبب/اللترات
  من بطاقة البترول ومن بطاقات الحركات.
- `lib/services/pdf_service.dart`: قسائم الوارد/المنصرف A5 تعرض للبترول صفًا
  واحدًا «الكمية (لتر)»، وحُذفت سطور «تفصيل البترول» من التقارير A4
  (`_stockTable` لم تعد تستقبل `petrolDetail`).
- `lib/core/constants/app_strings.dart`: حُذفت نصوص الدبب واللترات المباشرة،
  وأُضيفت `petrolLitersLabel` و`issuedPetrolLitersLabel` و`petrolQuantityLabel`،
  وأُعيدت صياغة `petrolTotalPositive`.
- `lib/core/utils/number_formatter.dart`: حُذف `NumberFormatter.cans`.

### 3. الاختبارات — Tests

- `test/database_test.dart`: وارد بترول 62.5 لترًا يخزّن اللترات ويصفّر الدبب،
  رفض الوارد بصفر (ArgumentError)، صرف 62 لترًا وحساب المتبقي، ورفض تجاوز
  الرصيد دون تغيير الأرصدة.
- `test/providers_test.dart`: وارد بترول 90.5 لترًا، صرف 62.5 لترًا مع المتبقي
  137.5، رفض الصرف الزائد، وكشف المندوب باللترات فقط.
- `test/inbound_outbound_screens_test.dart`: حقل اللتر الواحد للوارد (85) والصرف
  (62.5)، ورفض الوارد بصفر، ورفض الصرف الزائد.
- `test/pdf_service_test.dart`: تحديث بيانات البترول التجريبية إلى اللترات فقط.

### 4. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (81 اختبارًا) |

### 5. التحقق من النطاق — Scope Verification

- ✅ لا يوجد أي نص ظاهر في الواجهة أو PDF يذكر «دبب 20/15» أو «لترات مباشرة».
- ✅ مخطط SQLite v1 كما هو، فلا تتعطل الملفات والنسخ الاحتياطية القديمة.
- ✅ لم يُنفَّذ أي عمل من المرحلة 9 (إعادة تصميم PDF المحاسبي، فلاتر أصناف
  التقارير، أسماء ملفات PDF عربية).
- ⚠️ لم يُفتح التطبيق بصريًا؛ يلزم فحص شاشتي الوارد والمنصرف على جهاز فعلي.
---

## [المرحلة 9] — 2026-12-13 — قوالب PDF محاسبية رسمية، فلاتر الأصناف في التقارير، وأسماء ملفات عربية

### 1. الهدف — Goal

رفع مخرجات PDF إلى شكل محاسبي رسمي (إطار وترويسة، شريط عنوان، شبكة بيانات،
جداول محددة بأعمدة رأس زرقاء وصفوف متناوبة وصف إجمالي، توقيعات مؤطرة، تذييل
بكل صفحة)، وإضافة تصفية حسب الصنف في التقارير وكشف المندوب، وأسماء ملفات
عربية واضحة عند المشاركة والحفظ.

### 2. الملفات المنشأة — New files

| الملف | الوصف |
| --- | --- |
| `lib/core/utils/pdf_filename_helper.dart` | `PdfFilenameHelper` لبناء أسماء PDF عربية (تنقية `/\:*?"<>|`، استبدال المسافات بـ `_`) |
| `test/pdf_filename_helper_test.dart` | 8 اختبارات للأسماء العربية والتنقية |

### 3. الملفات المعدّلة — Modified files

- **`lib/services/pdf_service.dart`:**
  - ترويسة المصنع داخل إطار محاسبي (`#0D47A1`) وخطي تمييز سفليين.
  - شريط عنوان رسمي (`_documentTitle` / `_reportTitle`) بإطار وخلفية `#EEF3FA`.
  - شبكة بيانات (مفتاح/قيمة) بخانات عنوان مظللة بدل الحقول المفردة في القسائم.
  - `_rtlTable`: حدود `TableBorder.all`، رأس أزرق بنص أبيض، صفوف متناوبة
    (`#FFFFFF` / `#F8FAFC`)، محاذاة يمين، وصف إجمالي عريض (`الإجمالي`).
  - قسائم A5: شبكة بيانات + جدول كمية بصف إجمالي + ملاحظات + كتلة توقيع
    مؤطرة، وما زالت صفحة A5 واحدة.
  - تقارير A4: تذييل بكل صفحة («طُبع بواسطة نظام مخزن مصنع رواء | تاريخ
    الطباعة») يمينًا و«صفحة X من Y» يسارًا.
  - `generateDailyReportPdf` و`generatePeriodReportPdf` و
    `generateRepresentativeStatementPdf`: معامل `InventoryItem? filterItem`
    جديد يصفّي الأرصدة والحركات ويضيف اسم الصنف إلى العنوان.
  - تقرير الفترة: صناديق «إجمالي الوارد / إجمالي المنصرف / الرصيد الحالي».
  - كشف المندوب: جداول مخصّصة لكل صنف (الدفاتر: `م`، التاريخ واليوم، رقم أمر
    الصرف، من رقم، إلى رقم، عدد الدفاتر، ملاحظات + إجمالي الدفاتر؛ البترول:
    `م`، التاريخ واليوم، رقم أمر الصرف، الكمية (لتر)، المُسلِّم، ملاحظات +
    إجمالي اللترات)، وتقسيم تلقائي إلى أقسام عند عرض جميع الأصناف.
- **`lib/screens/reports_screen.dart`:** قائمة «تصفية حسب الصنف» في الأقسام
  الثلاثة، تمرير `filterItem` إلى الخدمة، واستخدام `PdfFilenameHelper` لكل
  اسم ملف.
- **`lib/screens/representative_statement_screen.dart`:** شرائح `ChoiceChip`
  لاختيار الصنف، تصفية البطاقات وقائمة الحركات فورًا، وتمرير الصنف واسم
  الملف العربي إلى المعاينة. أُصلح تجاوز تخطيط كامن في صف البطاقات
  (`IntrinsicHeight`).
- **`lib/screens/inbound_form_screen.dart`** و**`lib/screens/outbound_form_screen.dart`**
  و**`lib/widgets/transaction_details_sheet.dart`:** أسماء ملفات القسائم صارت
  عربية عبر `PdfFilenameHelper`.
- **`lib/core/constants/app_strings.dart`:** نصوص جديدة (`itemFilterLabel`،
  `allItemsOption`، `totalRow`، `totalBooksRow`، `totalLitersRow`،
  `serialNumberColumn`، `dateAndDayColumn`، `booksCountColumn`،
  `summaryTotalsSection`، `printedBySystem`، `printDateLabel`،
  `statementItemFilter`).
- **`system_overview.md`:** تحديث سطر المرحلة الحالية إلى المرحلة التاسعة.
- **`test/pdf_service_test.dart`:** اختبارات كشف المندوب لكل صنف وللجميع،
  والتقارير اليومية/الفترية مع `filterItem` ولبدونه.
- **`test/reports_screen_test.dart`:** التحقق من ظهور فلاتر الأصناف الثلاثة.
- **`test/screens_test.dart`:** التحقق من شرائح تصفية الصنف في كشف المندوب
  على عرض 360dp.

### 4. نتائج التحقق — Verification

| الأمر | النتيجة |
| --- | --- |
| `flutter analyze` | ✅ **No issues found!** (0 أخطاء / 0 تحذيرات) |
| `flutter test` | ✅ **All tests passed!** (97 اختبارًا) |

اختبارات PDF تؤكد: بايتات `%PDF-` صالحة، خط Cairo مضمّن بلا Helvetica، وبقاء
سند الوارد في صفحة A5 واحدة.

### 5. التحقق من النطاق — Scope Verification

- ✅ خط Cairo-Regular مستخدم للعادي والعريض، وRTL وقلب أعمدة الجداول محفوظان.
- ✅ خانات التوقيع تبقى فارغة بخط توقيع عند عدم وجود توقيع رقمي.
- ✅ لا تجاوز تخطيط في مركز التقارير وكشف المندوب على عرض 360dp (اختبارات).
- ✅ لا منطق قاعدة بيانات في الواجهات؛ التصفية تمر عبر المزوّدات و`PdfService`.
- ⚠️ لم يُفتح التطبيق بصريًا ولم تُطبع قسيمة على طابعة؛ يلزم فحص PDF الناتج على
  جهاز فعلي.
