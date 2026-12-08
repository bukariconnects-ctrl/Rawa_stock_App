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
