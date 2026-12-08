import 'package:flutter/foundation.dart';

import '../core/utils/error_messages.dart';
import '../database/database_helper.dart';
import '../models/inbound_transaction_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/stock_summary_model.dart';

/// مزوّد المخزن (inventory state provider).
///
/// يحمل العناصر الثلاثة وأرصدتها وتفصيل البترول، ويُسجّل حركات الوارد
/// والمنصرف. كل قواعد التحقق تبقى في [DatabaseHelper]، وهذا المزوّد ينقل
/// رسائلها العربية إلى [errorMessage] بدل رمي الاستثناءات للواجهة.
class InventoryProvider extends ChangeNotifier {
  InventoryProvider({DatabaseHelper? databaseHelper})
      : _database = databaseHelper ?? DatabaseHelper.instance;

  /// عدد الحركات الأخيرة المحفوظة لعرضها في لوحة التحكم.
  static const int recentTransactionsLimit = 20;

  final DatabaseHelper _database;

  List<InventoryItem> _items = const <InventoryItem>[];
  List<ItemStockSummary> _stockSummaries = const <ItemStockSummary>[];
  PetrolStockDetail? _petrolDetail;
  List<InboundTransaction> _recentInbound = const <InboundTransaction>[];
  List<OutboundTransaction> _recentOutbound = const <OutboundTransaction>[];
  bool _isLoading = false;
  String? _errorMessage;

  /// عناصر المخزن الثلاثة.
  List<InventoryItem> get items => List<InventoryItem>.unmodifiable(_items);

  /// ملخّص أرصدة العناصر الثلاثة.
  List<ItemStockSummary> get stockSummaries =>
      List<ItemStockSummary>.unmodifiable(_stockSummaries);

  /// تفصيل رصيد البترول (دبب 20/15 ولترات) — أو null قبل التحميل.
  PetrolStockDetail? get petrolDetail => _petrolDetail;

  /// آخر حركات الوارد (الأحدث أولًا).
  List<InboundTransaction> get recentInbound =>
      List<InboundTransaction>.unmodifiable(_recentInbound);

  /// آخر حركات المنصرف (الأحدث أولًا).
  List<OutboundTransaction> get recentOutbound =>
      List<OutboundTransaction>.unmodifiable(_recentOutbound);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// ملخّص دفاتر سندات القبض.
  ItemStockSummary? get receiptBooksSummary =>
      _summaryByCode(InventoryItem.receiptBooksCode);

  /// ملخّص دفاتر فواتير البيع الآجل.
  ItemStockSummary? get invoiceBooksSummary =>
      _summaryByCode(InventoryItem.invoiceBooksCode);

  /// ملخّص البترول.
  ItemStockSummary? get petrolSummary => _summaryByCode(InventoryItem.petrolCode);

  /// العناصر التي وصل رصيدها إلى الحد الأدنى أو أقل (تنبيه أحمر).
  List<ItemStockSummary> get lowStockAlerts => List<ItemStockSummary>.unmodifiable(
        _stockSummaries
            .where((ItemStockSummary summary) => summary.isLowStock)
            .toList(),
      );

  /// هل يوجد أي تنبيه رصيد منخفض؟
  bool get hasLowStockAlerts => _stockSummaries.any(
        (ItemStockSummary summary) => summary.isLowStock,
      );

  /// عنصر بالكود الثابت من القائمة المحمّلة (أو null).
  InventoryItem? getItemByCode(String code) {
    for (final InventoryItem item in _items) {
      if (item.code == code) {
        return item;
      }
    }
    return null;
  }

  /// تحميل كل بيانات لوحة التحكم: العناصر والأرصدة وتفصيل البترول
  /// وآخر حركات الوارد والمنصرف.
  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _reloadWithHistory();
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// تحديث الأرصدة والتفصيل فقط (بدون إعادة تحميل سجل الحركات).
  Future<void> refreshBalances() async {
    _errorMessage = null;
    try {
      await _reloadBalances();
      notifyListeners();
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
    }
  }

  /// تسجيل حركة وارد، ثم تحديث الأرصدة والسجل.
  ///
  /// يعيد معرّف الحركة المُدخلة، أو `null` عند الفشل (مع ضبط [errorMessage]).
  Future<int?> recordInbound(InboundTransaction transaction) async {
    _errorMessage = null;
    try {
      final int id = await _database.insertInbound(transaction);
      await _reloadWithHistory();
      notifyListeners();
      return id;
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return null;
    }
  }

  /// التحقق من نطاق أرقام دفاتر قبل الصرف (بدون إدخال).
  Future<SerialValidationResult> validateBookOutbound({
    required int itemId,
    required int serialFrom,
    required int serialTo,
  }) async {
    return _database.validateBookOutbound(
      itemId: itemId,
      serialFrom: serialFrom,
      serialTo: serialTo,
    );
  }

  /// التحقق من كمية بترول قبل الصرف (بدون إدخال).
  Future<StockValidationResult> validatePetrolOutbound({
    required int cans20L,
    required int cans15L,
    required double looseLiters,
  }) async {
    return _database.validatePetrolOutbound(
      cans20L: cans20L,
      cans15L: cans15L,
      looseLiters: looseLiters,
    );
  }

  /// تسجيل حركة منصرف.
  ///
  /// يلتقط [OutboundValidationException] القادم من طبقة البيانات ويضع رسالته
  /// العربية في [errorMessage] ويعيد `null` (لا استثناءات تصل للواجهة).
  Future<int?> recordOutbound(OutboundTransaction transaction) async {
    _errorMessage = null;
    try {
      final int id = await _database.insertOutbound(transaction);
      await _reloadWithHistory();
      notifyListeners();
      return id;
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return null;
    }
  }

  /// تحديث الحد الأدنى للمخزون و/أو عدد صفحات الدفتر لعنصر.
  Future<bool> updateItemSettings(
    int itemId, {
    double? minThreshold,
    int? sheetsPerBook,
  }) async {
    if (minThreshold == null && sheetsPerBook == null) {
      _errorMessage = 'لم تُحدَّد أي قيمة للتحديث.';
      notifyListeners();
      return false;
    }
    if (minThreshold != null && minThreshold < 0) {
      _errorMessage = 'الحد الأدنى للمخزون لا يمكن أن يكون سالبًا.';
      notifyListeners();
      return false;
    }
    if (sheetsPerBook != null && sheetsPerBook < 0) {
      _errorMessage = 'عدد صفحات الدفتر لا يمكن أن يكون سالبًا.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    try {
      final int rows = await _database.updateItemSettings(
        itemId,
        minThreshold: minThreshold,
        sheetsPerBook: sheetsPerBook,
      );
      if (rows == 0) {
        _errorMessage = 'تعذّر تحديث إعدادات العنصر: السجل غير موجود.';
        notifyListeners();
        return false;
      }
      await refreshBalances();
      return true;
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return false;
    }
  }

  /// سجل الوارد مع تصفية اختيارية (عنصر، فترة، بحث نصي).
  Future<List<InboundTransaction>> fetchInboundHistory({
    int? itemId,
    DateTime? fromDate,
    DateTime? toDate,
    String? searchQuery,
  }) async {
    _errorMessage = null;
    try {
      return await _database.getInboundTransactions(
        itemId: itemId,
        fromDate: fromDate,
        toDate: toDate,
        searchQuery: searchQuery,
      );
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return <InboundTransaction>[];
    }
  }

  /// سجل المنصرف مع تصفية اختيارية (عنصر، مندوب، فترة، بحث نصي).
  Future<List<OutboundTransaction>> fetchOutboundHistory({
    int? itemId,
    int? representativeId,
    DateTime? fromDate,
    DateTime? toDate,
    String? searchQuery,
  }) async {
    _errorMessage = null;
    try {
      return await _database.getOutboundTransactions(
        itemId: itemId,
        representativeId: representativeId,
        fromDate: fromDate,
        toDate: toDate,
        searchQuery: searchQuery,
      );
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return <OutboundTransaction>[];
    }
  }

  /// حركة وارد واحدة بالمعرّف (أو null).
  Future<InboundTransaction?> getInboundById(int id) async {
    _errorMessage = null;
    try {
      return await _database.getInboundById(id);
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return null;
    }
  }

  /// حركة منصرف واحدة بالمعرّف (أو null).
  Future<OutboundTransaction?> getOutboundById(int id) async {
    _errorMessage = null;
    try {
      return await _database.getOutboundById(id);
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return null;
    }
  }

  /// مسح رسالة الخطأ الحالية.
  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  ItemStockSummary? _summaryByCode(String code) {
    for (final ItemStockSummary summary in _stockSummaries) {
      if (summary.itemCode == code) {
        return summary;
      }
    }
    return null;
  }

  Future<void> _reloadBalances() async {
    final List<InventoryItem> items = await _database.getAllItems();
    final List<ItemStockSummary> summaries =
        await _database.getAllStockSummaries();
    final PetrolStockDetail petrol = await _database.getPetrolStockDetail();
    _items = items;
    _stockSummaries = summaries;
    _petrolDetail = petrol;
  }

  Future<void> _reloadWithHistory() async {
    await _reloadBalances();
    // الاستعلامات تُرجع الأحدث أولًا؛ نحفظ أحدث [recentTransactionsLimit] فقط.
    final List<InboundTransaction> inbound =
        await _database.getInboundTransactions();
    final List<OutboundTransaction> outbound =
        await _database.getOutboundTransactions();
    _recentInbound = inbound.take(recentTransactionsLimit).toList();
    _recentOutbound = outbound.take(recentTransactionsLimit).toList();
  }
}
