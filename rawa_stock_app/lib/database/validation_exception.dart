/// استثناء التحقق من عملية الصرف (outbound validation failure).
///
/// يُرمى من [DatabaseHelper.insertOutbound] عندما تفشل إعادة التحقق داخل
/// المعاملة (رصيد غير كافٍ، نطاق أرقام غير صالح أو متداخل، ...).
class OutboundValidationException implements Exception {
  const OutboundValidationException(this.message);

  /// رسالة عربية جاهزة للعرض للمستخدم.
  final String message;

  @override
  String toString() => message;
}
