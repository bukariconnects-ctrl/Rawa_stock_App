/// نتيجة التحقق من ملف نسخة احتياطية (backup validation result).
///
/// تحمل حالة الصلاحية ورسالة عربية واضحة، وقائمة الجداول الناقصة إن وُجدت.
class BackupValidationResult {
  /// ملف صالح للاستعادة.
  const BackupValidationResult.valid()
      : isValid = true,
        message = null,
        missingTables = const <String>[];

  /// ملف غير صالح مع سبب عربي.
  const BackupValidationResult.invalid(
    this.message, {
    this.missingTables = const <String>[],
  }) : isValid = false;

  final bool isValid;

  /// سبب الرفض بالعربية (null عند الصلاحية).
  final String? message;

  /// أسماء الجداول المطلوبة غير الموجودة في الملف.
  final List<String> missingTables;

  @override
  String toString() =>
      'BackupValidationResult(valid: $isValid, message: $message)';
}
