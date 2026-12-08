/// نموذج عنصر المخزن (inventory item model).
///
/// يمثّل صفًا في جدول `items`. العناصر الثلاثة ثابتة في النظام
/// (`receipt_books`, `invoice_books`, `petrol`) وتُزرع عند إنشاء القاعدة،
/// لكن الحقول القابلة للتعديل (`minStockThreshold`, `sheetsPerBook`)
/// تُحدَّث من شاشة الإعدادات لاحقًا.
class InventoryItem {
  const InventoryItem({
    this.id,
    required this.code,
    required this.name,
    required this.unit,
    this.minStockThreshold = 0,
    this.sheetsPerBook = 0,
  });

  /// اسم الجدول في SQLite.
  static const String table = 'items';

  // أكواد العناصر الثابتة (fixed item codes).
  static const String receiptBooksCode = 'receipt_books';
  static const String invoiceBooksCode = 'invoice_books';
  static const String petrolCode = 'petrol';

  /// سعة الدبة الكبيرة باللتر.
  static const double can20Liters = 20.0;

  /// سعة الدبة الصغيرة باللتر.
  static const double can15Liters = 15.0;

  final int? id;

  /// الكود الثابت للعنصر (`receipt_books` / `invoice_books` / `petrol`).
  final String code;

  /// الاسم العربي المعروض.
  final String name;

  /// وحدة القياس: `دفتر` أو `لتر`.
  final String unit;

  /// الحد الأدنى للمخزون الذي يُفعّل تنبيه «رصيد منخفض».
  final double minStockThreshold;

  /// عدد الصفحات في الدفتر (0 للبترول).
  final int sheetsPerBook;

  /// هل العنصر بترول؟
  bool get isPetrol => code == petrolCode;

  /// هل العنصر دفاتر (سندات قبض أو فواتير بيع آجل)؟
  bool get isBooks => !isPetrol;

  /// يقرأ النموذج من صف SQLite.
  factory InventoryItem.fromMap(Map<String, Object?> map) {
    return InventoryItem(
      id: map['id'] as int?,
      code: (map['code'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      unit: (map['unit'] as String?) ?? '',
      minStockThreshold:
          (map['min_stock_threshold'] as num?)?.toDouble() ?? 0,
      sheetsPerBook: (map['sheets_per_book'] as int?) ?? 0,
    );
  }

  /// يحوّل النموذج إلى صف SQLite. `includeId = false` عند الإدخال.
  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id != null) 'id': id,
      'code': code,
      'name': name,
      'unit': unit,
      'min_stock_threshold': minStockThreshold,
      'sheets_per_book': sheetsPerBook,
    };
  }

  /// نسخة معدّلة من النموذج.
  InventoryItem copyWith({
    int? id,
    String? code,
    String? name,
    String? unit,
    double? minStockThreshold,
    int? sheetsPerBook,
  }) {
    return InventoryItem(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      minStockThreshold: minStockThreshold ?? this.minStockThreshold,
      sheetsPerBook: sheetsPerBook ?? this.sheetsPerBook,
    );
  }

  @override
  String toString() => 'InventoryItem(id: $id, code: $code, name: $name)';
}
