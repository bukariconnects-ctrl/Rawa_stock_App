import 'dart:typed_data';

import '../core/constants/app_strings.dart';
import '../core/constants/factory_info.dart';
import '../core/utils/date_formatter.dart';

/// لا تُعيَّن قيمة — تُستخدم للتمييز بين «لم يُمرَّر» و«قيمة فاضية (null)».
const Object _unset = Object();

/// إعدادات التطبيق (application settings model).
///
/// صف واحد فقط في جدول `app_settings` بمعرّف ثابت [settingsId] = 1،
/// يحمل اسم أمين المخزن وتوقيعه الافتراضي وبيانات ترويسة المصنع.
class AppSettings {
  const AppSettings({
    this.id = settingsId,
    required this.warehouseKeeperName,
    this.defaultKeeperSignature,
    required this.factoryNameAr,
    required this.factoryBranchAr,
    required this.factoryAddressAr,
    required this.factoryAddressEn,
    required this.factoryPhone,
    required this.factoryMobile,
    required this.factoryPoBox,
    required this.updatedAt,
  });

  /// اسم الجدول في SQLite.
  static const String table = 'app_settings';

  /// معرّف الصف الثابت (single row constraint).
  static const int settingsId = 1;

  final int id;

  final String warehouseKeeperName;

  /// توقيع أمين المخزن الافتراضي (PNG اختياري).
  final Uint8List? defaultKeeperSignature;

  final String factoryNameAr;
  final String factoryBranchAr;
  final String factoryAddressAr;
  final String factoryAddressEn;
  final String factoryPhone;
  final String factoryMobile;
  final String factoryPoBox;

  final DateTime updatedAt;

  /// الإعدادات الافتراضية المأخوذة من ثوابت [FactoryInfo] و[AppStrings].
  factory AppSettings.defaults() {
    return AppSettings(
      warehouseKeeperName: AppStrings.warehouseKeeper,
      factoryNameAr: FactoryInfo.arabicTitle,
      factoryBranchAr: FactoryInfo.branchAr,
      factoryAddressAr: FactoryInfo.arabicAddress,
      factoryAddressEn: FactoryInfo.englishAddressLine,
      factoryPhone: FactoryInfo.phone,
      factoryMobile: FactoryInfo.mobile,
      factoryPoBox: FactoryInfo.poBox,
      updatedAt: DateTime.now(),
    );
  }

  /// يقرأ النموذج من صف SQLite.
  factory AppSettings.fromMap(Map<String, Object?> map) {
    return AppSettings(
      id: (map['id'] as int?) ?? settingsId,
      warehouseKeeperName: (map['warehouse_keeper_name'] as String?) ?? '',
      defaultKeeperSignature: map['default_keeper_signature'] as Uint8List?,
      factoryNameAr: (map['factory_name_ar'] as String?) ?? '',
      factoryBranchAr: (map['factory_branch_ar'] as String?) ?? '',
      factoryAddressAr: (map['factory_address_ar'] as String?) ?? '',
      factoryAddressEn: (map['factory_address_en'] as String?) ?? '',
      factoryPhone: (map['factory_phone'] as String?) ?? '',
      factoryMobile: (map['factory_mobile'] as String?) ?? '',
      factoryPoBox: (map['factory_po_box'] as String?) ?? '',
      updatedAt: DateFormatter.fromStorage(map['updated_at'] as String?),
    );
  }

  /// يحوّل النموذج إلى صف SQLite.
  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId) 'id': id,
      'warehouse_keeper_name': warehouseKeeperName,
      'default_keeper_signature': defaultKeeperSignature,
      'factory_name_ar': factoryNameAr,
      'factory_branch_ar': factoryBranchAr,
      'factory_address_ar': factoryAddressAr,
      'factory_address_en': factoryAddressEn,
      'factory_phone': factoryPhone,
      'factory_mobile': factoryMobile,
      'factory_po_box': factoryPoBox,
      'updated_at': DateFormatter.toStorage(updatedAt),
    };
  }

  /// نسخة معدّلة. تمرير `null` صراحةً للتوقيع يمسحه.
  AppSettings copyWith({
    int? id,
    String? warehouseKeeperName,
    Object? defaultKeeperSignature = _unset,
    String? factoryNameAr,
    String? factoryBranchAr,
    String? factoryAddressAr,
    String? factoryAddressEn,
    String? factoryPhone,
    String? factoryMobile,
    String? factoryPoBox,
    DateTime? updatedAt,
  }) {
    return AppSettings(
      id: id ?? this.id,
      warehouseKeeperName: warehouseKeeperName ?? this.warehouseKeeperName,
      defaultKeeperSignature: identical(defaultKeeperSignature, _unset)
          ? this.defaultKeeperSignature
          : defaultKeeperSignature as Uint8List?,
      factoryNameAr: factoryNameAr ?? this.factoryNameAr,
      factoryBranchAr: factoryBranchAr ?? this.factoryBranchAr,
      factoryAddressAr: factoryAddressAr ?? this.factoryAddressAr,
      factoryAddressEn: factoryAddressEn ?? this.factoryAddressEn,
      factoryPhone: factoryPhone ?? this.factoryPhone,
      factoryMobile: factoryMobile ?? this.factoryMobile,
      factoryPoBox: factoryPoBox ?? this.factoryPoBox,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'AppSettings(keeper: $warehouseKeeperName, factory: $factoryNameAr)';
}
