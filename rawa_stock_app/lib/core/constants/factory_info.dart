import 'app_strings.dart';

/// بيانات مصنع رواء الرسمية (official factory letterhead data).
///
/// تُستخدم هذه الثوابت في ترويسة ملفات PDF وفي شاشة الإعدادات لاحقًا،
/// وتُعتبر المصدر الوحيد لبيانات المصنع حتى لا تتكرر في أكثر من مكان.
class FactoryInfo {
  const FactoryInfo._();

  /// الاسم العربي الرسمي للمصنع.
  static const String arabicTitle =
      'مصنع رواء للمياه المعدنيه والمشروبات الغازيه - المركز الرئيسي';

  /// اسم الفرع (يُستخدم منفصلًا في إعدادات الترويسة).
  static const String branchAr = 'المركز الرئيسي';

  /// العنوان العربي.
  static const String arabicAddress = 'تعز - الضباب - سوق الأحد';

  /// رقم الهاتف الثابت.
  static const String phone = '77722356';

  /// رقم الموبايل.
  static const String mobile = '77722359';

  /// صندوق البريد كما يظهر في الترويسة الإنجليزية.
  static const String poBox = '--------------';

  /// صيغة الهاتف والإيميل جاهزة للعرض في الواجهة.
  static const String arabicContact = 'هاتف: $phone | موبايل: $mobile';

  /// العنوان الإنجليزي وصيغة التواصل للترويسة.
  static const String englishAddressLine =
      'Taiz - althabab - alahad | Tele No. $phone | Mob No. $mobile | '
      'P.O.Box --------------';

  /// الشعارات التسويقية للمصنع.
  static const String sloganPrimary = 'الراوي الرسمي لعطشك';
  static const String sloganSecondary = 'مياه رواء - صحة ودواء';

  /// مسار شعار المصنع داخل الأصول (assets).
  static const String logoAsset = 'assets/images/rawaa_logo.png';

  /// مسار ترويسة المصنع داخل الأصول (assets).
  static const String headerAsset = 'assets/images/rawaa_header.png';

  /// اسم خط العلامة (font family) المستخدم في التطبيق.
  static const String fontFamily = 'Cairo';

  /// مسار ملف خط Cairo داخل الأصول — يُحمَّل لمولّد PDF.
  static const String fontAsset = 'assets/fonts/Cairo-Regular.ttf';

  /// سطر الإصدار الكامل للعرض في شاشة "المرحلة الأولى جاهزة".
  static const String appSignature =
      '${AppStrings.appName} • ${AppStrings.version}';
}
