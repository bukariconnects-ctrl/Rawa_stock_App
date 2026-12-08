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

/// تفصيل رصيد البترول بالدبب واللترات (petrol stock breakdown).
class PetrolStockDetail {
  const PetrolStockDetail({
    required this.inboundCans20L,
    required this.inboundCans15L,
    required this.totalInboundLiters,
    required this.outboundCans20L,
    required this.outboundCans15L,
    required this.outboundLooseLiters,
    required this.totalOutboundLiters,
    required this.remainingLiters,
  });

  final int inboundCans20L;
  final int inboundCans15L;
  final double totalInboundLiters;

  final int outboundCans20L;
  final int outboundCans15L;

  /// اللترات المصروفة مباشرة (بدون دبب).
  final double outboundLooseLiters;
  final double totalOutboundLiters;

  final double remainingLiters;

  /// صافي الدبب المتبقية (وارد - منصرف).
  int get netCans20L => inboundCans20L - outboundCans20L;
  int get netCans15L => inboundCans15L - outboundCans15L;

  /// إجمالي الدبب الواردة.
  int get totalInboundCans => inboundCans20L + inboundCans15L;

  /// إجمالي الدبب المنصرفة.
  int get totalOutboundCans => outboundCans20L + outboundCans15L;

  @override
  String toString() =>
      'PetrolStockDetail(remainingLiters: $remainingLiters, '
      'net20: $netCans20L, net15: $netCans15L)';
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
