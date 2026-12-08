import '../core/utils/date_formatter.dart';

/// لا تُعيَّن قيمة — تُستخدم للتمييز بين «لم يُمرَّر» و«قيمة فاضية (null)».
const Object _unset = Object();

/// نموذج المندوب (sales representative model).
///
/// يمثّل صفًا في جدول `representatives`. يُستخدم في قائمة اختيار المندوب
/// في شاشة المنصرف وفي كشف حركة المندوب.
class Representative {
  const Representative({
    this.id,
    required this.name,
    this.phone,
    this.routeOrVehicle,
    this.isActive = true,
    required this.createdAt,
  });

  /// اسم الجدول في SQLite.
  static const String table = 'representatives';

  final int? id;
  final String name;
  final String? phone;

  /// الخط أو المركبة المخصّصة للمندوب.
  final String? routeOrVehicle;

  /// هل المندوب نشط؟ يُخزَّن في SQLite كـ 1/0.
  final bool isActive;

  final DateTime createdAt;

  /// يقرأ النموذج من صف SQLite.
  factory Representative.fromMap(Map<String, Object?> map) {
    return Representative(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      phone: map['phone'] as String?,
      routeOrVehicle: map['route_or_vehicle'] as String?,
      isActive: ((map['is_active'] as int?) ?? 1) == 1,
      createdAt: DateFormatter.fromStorage(map['created_at'] as String?),
    );
  }

  /// يحوّل النموذج إلى صف SQLite.
  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id != null) 'id': id,
      'name': name,
      'phone': phone,
      'route_or_vehicle': routeOrVehicle,
      'is_active': isActive ? 1 : 0,
      'created_at': DateFormatter.toStorage(createdAt),
    };
  }

  /// نسخة معدّلة. تمرير `null` صراحةً لحقل نصي يمسح قيمته.
  Representative copyWith({
    int? id,
    String? name,
    Object? phone = _unset,
    Object? routeOrVehicle = _unset,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Representative(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: identical(phone, _unset) ? this.phone : phone as String?,
      routeOrVehicle: identical(routeOrVehicle, _unset)
          ? this.routeOrVehicle
          : routeOrVehicle as String?,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'Representative(id: $id, name: $name, active: $isActive)';
}
