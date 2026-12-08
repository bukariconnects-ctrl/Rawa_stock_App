import '../../database/validation_exception.dart';

/// يحوّل خطأً وقع في طبقة قاعدة البيانات إلى رسالة عربية جاهزة للعرض.
///
/// تُستخدم من المزوّدين (Providers) حتى لا تتكرر نفس معالجة الأخطاء في كل
/// مزوّد، ولتبقى رسائل التحقق العربية القادمة من [DatabaseHelper] كما هي.
String describeDatabaseError(Object error) {
  if (error is OutboundValidationException) {
    return error.message;
  }
  if (error is ArgumentError) {
    final Object? message = error.message;
    return message == null ? 'مدخلات غير صالحة.' : message.toString();
  }
  if (error is StateError) {
    return error.message.toString();
  }
  return 'حدث خطأ غير متوقع: $error';
}
