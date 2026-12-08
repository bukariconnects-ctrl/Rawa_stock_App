import 'package:flutter/material.dart';

/// لوحة ألوان نظام مخزن مصنع رواء (Rawaa Warehouse color palette).
///
/// مستوحاة من هوية مياه رواء الزرقاء (water-drop blue identity).
/// جميع الألوان تُستخدم عبر [AppTheme] فقط، ولا يُفضّل استخدام ألوان
/// ثابتة داخل الواجهات مباشرة حتى يسهل تغيير الهوية لاحقًا.
class AppColors {
  const AppColors._();

  /// اللون الأساسي - أزرق داكن (Primary deep blue).
  static const Color primary = Color(0xFF0D47A1);

  /// تدرّج أفتح من اللون الأساسي (Primary lighter shade).
  static const Color primaryLight = Color(0xFF1565C0);

  /// اللون الثانوي/المميز - أزرق سماوي (Accent sky blue).
  static const Color accent = Color(0xFF0288D1);

  /// لون الخطأ والتنبيهات (Error / low-stock alert).
  static const Color error = Color(0xFFD32F2F);

  /// خلفية عامة فاتحة (App background).
  static const Color background = Color(0xFFF5F9FD);

  /// خلفية البطاقات والأسطح (Surface / cards).
  static const Color surface = Color(0xFFFFFFFF);

  /// حدود وخطوط فاصلة (Borders / dividers).
  static const Color border = Color(0xFFD6E4F0);

  /// نص أساسي (Primary text).
  static const Color textPrimary = Color(0xFF102A43);

  /// نص ثانوي / تلميحات (Secondary text / hints).
  static const Color textSecondary = Color(0xFF5B7083);

  /// نجاح / رصيد كافٍ (Success / healthy stock).
  static const Color success = Color(0xFF2E7D32);

  /// تحذير / رصيد منخفض (Warning / low stock).
  static const Color warning = Color(0xFFEF6C00);
}
