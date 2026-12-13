import 'item_model.dart';
import 'outbound_transaction_model.dart';

/// ملخّص رصيد عنصر واحد (stock summary for a single item).
///
/// يُستخدم في لوحة التحكم لاحقًا: إجمالي الوارد، إجمالي المنصرف،
/// الرصيد المتبقي، وحالة «رصيد منخفض».
class ItemStockSummary {
  const ItemStockSummary({
    required this.item,
    required this.totalInbound,
    required this.totalOutbound,
    required this.remainingBalance,
    required this.isLowStock,
  });

  final InventoryItem item;

  /// إجمالي الوارد (دفاتر أو لترات حسب نوع العنصر).
  final double totalInbound;

  /// إجمالي المنصرف (دفاتر أو لترات حسب نوع العنصر).
  final double totalOutbound;

  /// الرصيد المتبقي = الوارد - المنصرف.
  final double remainingBalance;

  /// هل الرصيد أقل من أو يساوي الحد الأدنى المضبوط؟
  final bool isLowStock;

  int get itemId => item.id ?? 0;
  String get itemName => item.name;
  String get itemCode => item.code;
  String get unit => item.unit;
  double get minStockThreshold => item.minStockThreshold;

  ItemStockSummary copyWith({
    InventoryItem? item,
    double? totalInbound,
    double? totalOutbound,
    double? remainingBalance,
    bool? isLowStock,
  }) {
    return ItemStockSummary(
      item: item ?? this.item,
      totalInbound: totalInbound ?? this.totalInbound,
      totalOutbound: totalOutbound ?? this.totalOutbound,
      remainingBalance: remainingBalance ?? this.remainingBalance,
      isLowStock: isLowStock ?? this.isLowStock,
    );
  }

  @override
  String toString() =>
      'ItemStockSummary($itemCode: in=$totalInbound, out=$totalOutbound, '
      'remaining=$remainingBalance)';
}

/// رصيد البترول باللترات فقط (petrol stock in liters).
class PetrolStockDetail {
  const PetrolStockDetail({
    required this.totalInboundLiters,
    required this.totalOutboundLiters,
    required this.remainingLiters,
  });

  /// إجمالي اللترات الواردة.
  final double totalInboundLiters;

  /// إجمالي اللترات المنصرفة.
  final double totalOutboundLiters;

  /// اللترات المتبقية = الوارد - المنصرف.
  final double remainingLiters;

  @override
  String toString() =>
      'PetrolStockDetail(in: $totalInboundLiters, out: '
      '$totalOutboundLiters, remaining: $remainingLiters)';
}

/// نتيجة التحقق من نطاق أرقام دفاتر في المنصرف.
class SerialValidationResult {
  const SerialValidationResult({
    required this.isValid,
    this.errorMessage,
    this.calculatedBookCount = 0,
    this.overlappingTransaction,
  });

  /// نطاق صالح مع عدد الدفاتر المحسوب.
  const SerialValidationResult.valid({required int bookCount})
      : isValid = true,
        errorMessage = null,
        calculatedBookCount = bookCount,
        overlappingTransaction = null;

  /// نطاق غير صالح مع رسالة عربية توضّح السبب.
  const SerialValidationResult.invalid(
    String message, {
    this.calculatedBookCount = 0,
    this.overlappingTransaction,
  })  : isValid = false,
        errorMessage = message;

  final bool isValid;
  final String? errorMessage;

  /// عدد الدفاتر المحسوب من النطاق (0 عند عدم الصلاحية المبكرة).
  final int calculatedBookCount;

  /// الحركة السابقة المتداخلة مع النطاق (إن وُجدت).
  final OutboundTransaction? overlappingTransaction;

  @override
  String toString() =>
      'SerialValidationResult(valid: $isValid, books: $calculatedBookCount, '
      'error: $errorMessage)';
}

/// نتيجة التحقق من كمية بترول في المنصرف.
class StockValidationResult {
  const StockValidationResult({
    required this.isValid,
    required this.requestedTotal,
    required this.availableTotal,
    this.errorMessage,
  });

  const StockValidationResult.valid({
    required this.requestedTotal,
    required this.availableTotal,
  })  : isValid = true,
        errorMessage = null;

  const StockValidationResult.invalid(
    String message, {
    required this.requestedTotal,
    required this.availableTotal,
  })  : isValid = false,
        errorMessage = message;

  final bool isValid;

  /// إجمالي اللترات المطلوبة صرفها.
  final double requestedTotal;

  /// إجمالي اللترات المتاحة في المخزن.
  final double availableTotal;

  final String? errorMessage;

  @override
  String toString() =>
      'StockValidationResult(valid: $isValid, requested: $requestedTotal, '
      'available: $availableTotal)';
}
