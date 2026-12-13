import 'dart:typed_data';

import '../core/utils/date_formatter.dart';

/// لا تُعيَّن قيمة — تُستخدم للتمييز بين «لم يُمرَّر» و«قيمة فاضية (null)».
const Object _unset = Object();

/// نموذج حركة الوارد (inbound transaction model).
///
/// يُخزَّن في جدول `inbound_transactions`. للدفاتر تُسجَّل الكمية بالدفاتر
/// فقط (بدون أرقام متسلسلة في الوارد)، وللبترول تُسجَّل الكمية باللتر في
/// `totalLiters`.
class InboundTransaction {
  const InboundTransaction({
    this.id,
    required this.itemId,
    this.bookQuantity = 0,
    this.cans20L = 0,
    this.cans15L = 0,
    this.totalLiters = 0.0,
    required this.deliveredBy,
    required this.receivedBy,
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
  static const String table = 'inbound_transactions';

  final int? id;
  final int itemId;

  /// كمية الدفاتر (0 للبترول).
  final int bookQuantity;

  /// عمود قديم باقٍ للتوافق مع المخطط v1 (يُخزَّن 0 دائمًا).
  final int cans20L;

  /// عمود قديم باقٍ للتوافق مع المخطط v1 (يُخزَّن 0 دائمًا).
  final int cans15L;

  /// إجمالي اللترات المحسوب (للبترول فقط).
  final double totalLiters;

  /// الجهة المسلِّمة (الإدارة).
  final String deliveredBy;

  /// المستلم (أمين المخزن).
  final String receivedBy;

  final String? notes;

  final DateTime transactionDate;

  /// اسم اليوم العربي المخزَّن مع الحركة (مثال: الأحد).
  final String dayName;

  /// توقيع المُسلِّم كصورة PNG (BLOB اختياري).
  final Uint8List? delivererSignature;

  /// توقيع المستلم كصورة PNG (BLOB اختياري).
  final Uint8List? receiverSignature;

  final DateTime createdAt;

  // حقول عرض ناتجة عن الانضمام (joined display fields) — لا تُخزَّن.
  final String? itemName;
  final String? itemCode;

  /// يقرأ النموذج من صف SQLite (مع أو بدون حقول الانضمام).
  factory InboundTransaction.fromMap(Map<String, Object?> map) {
    return InboundTransaction(
      id: map['id'] as int?,
      itemId: (map['item_id'] as int?) ?? 0,
      bookQuantity: (map['book_quantity'] as int?) ?? 0,
      cans20L: (map['cans_20l'] as int?) ?? 0,
      cans15L: (map['cans_15l'] as int?) ?? 0,
      totalLiters: (map['total_liters'] as num?)?.toDouble() ?? 0.0,
      deliveredBy: (map['delivered_by'] as String?) ?? '',
      receivedBy: (map['received_by'] as String?) ?? '',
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
      'book_quantity': bookQuantity,
      'cans_20l': cans20L,
      'cans_15l': cans15L,
      'total_liters': totalLiters,
      'delivered_by': deliveredBy,
      'received_by': receivedBy,
      'notes': notes,
      'transaction_date': DateFormatter.toStorage(transactionDate),
      'day_name': dayName,
      'deliverer_signature': delivererSignature,
      'receiver_signature': receiverSignature,
      'created_at': DateFormatter.toStorage(createdAt),
    };
  }

  /// نسخة معدّلة. تمرير `null` صراحةً للحقول الاختيارية يمسح قيمتها.
  InboundTransaction copyWith({
    int? id,
    int? itemId,
    int? bookQuantity,
    int? cans20L,
    int? cans15L,
    double? totalLiters,
    String? deliveredBy,
    String? receivedBy,
    Object? notes = _unset,
    DateTime? transactionDate,
    String? dayName,
    Object? delivererSignature = _unset,
    Object? receiverSignature = _unset,
    DateTime? createdAt,
    Object? itemName = _unset,
    Object? itemCode = _unset,
  }) {
    return InboundTransaction(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      bookQuantity: bookQuantity ?? this.bookQuantity,
      cans20L: cans20L ?? this.cans20L,
      cans15L: cans15L ?? this.cans15L,
      totalLiters: totalLiters ?? this.totalLiters,
      deliveredBy: deliveredBy ?? this.deliveredBy,
      receivedBy: receivedBy ?? this.receivedBy,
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
      'InboundTransaction(id: $id, itemId: $itemId, books: $bookQuantity, '
      'liters: $totalLiters)';
}
