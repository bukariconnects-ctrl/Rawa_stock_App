import 'dart:typed_data';

import '../core/utils/date_formatter.dart';

/// لا تُعيَّن قيمة — تُستخدم للتمييز بين «لم يُمرَّر» و«قيمة فاضية (null)».
const Object _unset = Object();

/// نموذج حركة المنصرف (outbound transaction model).
///
/// يُخزَّن في جدول `outbound_transactions`. للدفاتر يُسجَّل نطاق أرقام
/// الصفحات (`serialFrom` - `serialTo`) وتُحسب عدد الدفاتر، وللبترول تُسجَّل
/// الدبب واللترات المباشرة وإجمالي اللترات.
class OutboundTransaction {
  const OutboundTransaction({
    this.id,
    required this.itemId,
    required this.representativeId,
    required this.representativeNameSnapshot,
    required this.adminOrderNumber,
    this.serialFrom,
    this.serialTo,
    this.bookQuantity = 0,
    this.cans20L = 0,
    this.cans15L = 0,
    this.looseLiters = 0.0,
    this.totalLiters = 0.0,
    required this.deliveredBy,
    this.notes,
    required this.transactionDate,
    required this.dayName,
    this.delivererSignature,
    this.receiverSignature,
    required this.createdAt,
    this.itemName,
    this.itemCode,
  });

  /// اسم الجدول في SQLite.
  static const String table = 'outbound_transactions';

  final int? id;
  final int itemId;
  final int representativeId;

  /// اسم المندوب وقت الصرف (snapshot) حتى لا يتأثر بتعديل الاسم لاحقًا.
  final String representativeNameSnapshot;

  /// رقم أمر الصرف الإداري (إلزامي).
  final String adminOrderNumber;

  /// بداية نطاق أرقام الصفحات (null للبترول).
  final int? serialFrom;

  /// نهاية نطاق أرقام الصفحات (null للبترول).
  final int? serialTo;

  /// عدد الدفاتر المصروفة.
  final int bookQuantity;

  final int cans20L;
  final int cans15L;

  /// لترات مباشرة غير معبأة في دبب.
  final double looseLiters;

  /// إجمالي اللترات = 20×الدبب + 15×الدبب + اللترات المباشرة.
  final double totalLiters;

  /// المسلِّم (أمين المخزن).
  final String deliveredBy;

  final String? notes;

  final DateTime transactionDate;

  /// اسم اليوم العربي المخزَّن مع الحركة.
  final String dayName;

  final Uint8List? delivererSignature;
  final Uint8List? receiverSignature;

  final DateTime createdAt;

  // حقول عرض ناتجة عن الانضمام — لا تُخزَّن.
  final String? itemName;
  final String? itemCode;

  /// يقرأ النموذج من صف SQLite (مع أو بدون حقول الانضمام).
  factory OutboundTransaction.fromMap(Map<String, Object?> map) {
    return OutboundTransaction(
      id: map['id'] as int?,
      itemId: (map['item_id'] as int?) ?? 0,
      representativeId: (map['representative_id'] as int?) ?? 0,
      representativeNameSnapshot:
          (map['representative_name_snapshot'] as String?) ?? '',
      adminOrderNumber: (map['admin_order_number'] as String?) ?? '',
      serialFrom: map['serial_from'] as int?,
      serialTo: map['serial_to'] as int?,
      bookQuantity: (map['book_quantity'] as int?) ?? 0,
      cans20L: (map['cans_20l'] as int?) ?? 0,
      cans15L: (map['cans_15l'] as int?) ?? 0,
      looseLiters: (map['loose_liters'] as num?)?.toDouble() ?? 0.0,
      totalLiters: (map['total_liters'] as num?)?.toDouble() ?? 0.0,
      deliveredBy: (map['delivered_by'] as String?) ?? '',
      notes: map['notes'] as String?,
      transactionDate:
          DateFormatter.fromStorage(map['transaction_date'] as String?),
      dayName: (map['day_name'] as String?) ?? '',
      delivererSignature: map['deliverer_signature'] as Uint8List?,
      receiverSignature: map['receiver_signature'] as Uint8List?,
      createdAt: DateFormatter.fromStorage(map['created_at'] as String?),
      itemName: map['item_name'] as String?,
      itemCode: map['item_code'] as String?,
    );
  }

  /// يحوّل النموذج إلى صف SQLite (بدون حقول الانضمام للعرض).
  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id != null) 'id': id,
      'item_id': itemId,
      'representative_id': representativeId,
      'representative_name_snapshot': representativeNameSnapshot,
      'admin_order_number': adminOrderNumber,
      'serial_from': serialFrom,
      'serial_to': serialTo,
      'book_quantity': bookQuantity,
      'cans_20l': cans20L,
      'cans_15l': cans15L,
      'loose_liters': looseLiters,
      'total_liters': totalLiters,
      'delivered_by': deliveredBy,
      'notes': notes,
      'transaction_date': DateFormatter.toStorage(transactionDate),
      'day_name': dayName,
      'deliverer_signature': delivererSignature,
      'receiver_signature': receiverSignature,
      'created_at': DateFormatter.toStorage(createdAt),
    };
  }

  /// نسخة معدّلة. تمرير `null` صراحةً لحقل اختياري يمسح قيمته.
  OutboundTransaction copyWith({
    int? id,
    int? itemId,
    int? representativeId,
    String? representativeNameSnapshot,
    String? adminOrderNumber,
    Object? serialFrom = _unset,
    Object? serialTo = _unset,
    int? bookQuantity,
    int? cans20L,
    int? cans15L,
    double? looseLiters,
    double? totalLiters,
    String? deliveredBy,
    Object? notes = _unset,
    DateTime? transactionDate,
    String? dayName,
    Object? delivererSignature = _unset,
    Object? receiverSignature = _unset,
    DateTime? createdAt,
    Object? itemName = _unset,
    Object? itemCode = _unset,
  }) {
    return OutboundTransaction(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      representativeId: representativeId ?? this.representativeId,
      representativeNameSnapshot:
          representativeNameSnapshot ?? this.representativeNameSnapshot,
      adminOrderNumber: adminOrderNumber ?? this.adminOrderNumber,
      serialFrom:
          identical(serialFrom, _unset) ? this.serialFrom : serialFrom as int?,
      serialTo: identical(serialTo, _unset) ? this.serialTo : serialTo as int?,
      bookQuantity: bookQuantity ?? this.bookQuantity,
      cans20L: cans20L ?? this.cans20L,
      cans15L: cans15L ?? this.cans15L,
      looseLiters: looseLiters ?? this.looseLiters,
      totalLiters: totalLiters ?? this.totalLiters,
      deliveredBy: deliveredBy ?? this.deliveredBy,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
      transactionDate: transactionDate ?? this.transactionDate,
      dayName: dayName ?? this.dayName,
      delivererSignature: identical(delivererSignature, _unset)
          ? this.delivererSignature
          : delivererSignature as Uint8List?,
      receiverSignature: identical(receiverSignature, _unset)
          ? this.receiverSignature
          : receiverSignature as Uint8List?,
      createdAt: createdAt ?? this.createdAt,
      itemName: identical(itemName, _unset) ? this.itemName : itemName as String?,
      itemCode: identical(itemCode, _unset) ? this.itemCode : itemCode as String?,
    );
  }

  @override
  String toString() =>
      'OutboundTransaction(id: $id, itemId: $itemId, rep: '
      '$representativeNameSnapshot, books: $bookQuantity, '
      'liters: $totalLiters)';
}
