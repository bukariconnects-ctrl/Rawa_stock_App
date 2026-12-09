/// تنسيق الأرقام في الواجهات (number formatting for UI).
///
/// الكميات في النظام `double`، لكن الدفاتر واللترات الصحيحة يجب أن تظهر
/// بدون كسور عشرية (`5` لا `5.0`)، واللترات الكسرية تظهر بمنزلتين
/// (`7.5`).
class NumberFormatter {
  const NumberFormatter._();

  /// يعيد الكمية بصيغة قصيرة: عدد صحيح بدون كسور، وإلا بمنزلتين عشريتين.
  static String quantity(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  /// عدد صحيح بصيغة نصية.
  static String count(int value) => value.toString();

  /// كمية لترات مع الكلمة العربية «لتر».
  static String liters(double value) => '${quantity(value)} لتر';

  /// عدد دبب مع الكلمة العربية «دبة».
  static String cans(int value) => '$value دبة';

  /// عدد دفاتر مع الكلمة العربية «دفتر».
  static String books(int value) => '$value دفتر';
}
