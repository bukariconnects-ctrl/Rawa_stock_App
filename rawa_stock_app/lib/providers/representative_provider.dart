import 'package:flutter/foundation.dart';

import '../core/utils/error_messages.dart';
import '../database/database_helper.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../models/representative_statement_summary.dart';

/// مزوّد المناديب (representatives state provider).
///
/// يحفظ قائمتين: النشطين (لقوائم الاختيار في شاشة المنصرف) وكل المناديب
/// (لشاشة إدارة المناديب)، ويحسب كشف حركة كل مندوب من حركات المنصرف.
class RepresentativeProvider extends ChangeNotifier {
  RepresentativeProvider({DatabaseHelper? databaseHelper})
      : _database = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _database;

  List<Representative> _activeRepresentatives = const <Representative>[];
  List<Representative> _allRepresentatives = const <Representative>[];
  bool _isLoading = false;
  String? _errorMessage;

  /// المناديب النشطون فقط (مرتبون بالاسم) — لاستخدامهم في قوائم الاختيار.
  List<Representative> get activeRepresentatives =>
      List<Representative>.unmodifiable(_activeRepresentatives);

  /// كل المناديب نشطين ومعطّلين (مرتبون بالاسم) — لشاشة إدارة المناديب.
  List<Representative> get allRepresentatives =>
      List<Representative>.unmodifiable(_allRepresentatives);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// تحميل القائمتين من قاعدة البيانات (استعلام واحد ثم تقسيم محلي).
  Future<void> loadRepresentatives() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _reload();
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// إضافة مندوب جديد وإعادته مع معرّفه، أو `null` عند الفشل.
  Future<Representative?> addRepresentative({
    required String name,
    String? phone,
    String? routeOrVehicle,
  }) async {
    final String trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      _errorMessage = 'لا يمكن إضافة مندوب بدون اسم.';
      notifyListeners();
      return null;
    }
    _errorMessage = null;
    try {
      final Representative representative = Representative(
        name: trimmedName,
        phone: _normalizeOptional(phone),
        routeOrVehicle: _normalizeOptional(routeOrVehicle),
        createdAt: DateTime.now(),
      );
      final int id = await _database.insertRepresentative(representative);
      await _reload();
      notifyListeners();
      return representative.copyWith(id: id);
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return null;
    }
  }

  /// تحديث بيانات مندوب موجود.
  Future<bool> updateRepresentative(Representative representative) async {
    final int? id = representative.id;
    if (id == null) {
      _errorMessage = 'لا يمكن تحديث مندوب بدون معرّف.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    try {
      final int rows = await _database.updateRepresentative(representative);
      if (rows == 0) {
        _errorMessage = 'تعذّر تحديث المندوب: السجل غير موجود.';
        notifyListeners();
        return false;
      }
      await _reload();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return false;
    }
  }

  /// تفعيل أو تعطيل مندوب (المعطّل يبقى في قائمة الإدارة ويخرج من الاختيار).
  Future<bool> toggleRepresentativeActive(int id, bool isActive) async {
    _errorMessage = null;
    try {
      final int rows = await _database.toggleRepresentativeActive(id, isActive);
      if (rows == 0) {
        _errorMessage = 'تعذّر تحديث حالة المندوب: السجل غير موجود.';
        notifyListeners();
        return false;
      }
      await _reload();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return false;
    }
  }

  /// كشف حركة مندوب مع الإجماليات محسوبة حسب كود العنصر.
  ///
  /// عند فشل الاستعلام تُضبط [errorMessage] ويُعاد كشف فارغ.
  Future<RepresentativeStatementSummary> getRepresentativeStatement(
    int representativeId, {
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    _errorMessage = null;
    try {
      final List<OutboundTransaction> transactions = await _database
          .getRepresentativeStatement(
            representativeId,
            fromDate: fromDate,
            toDate: toDate,
          );

      int totalReceiptBooks = 0;
      int totalInvoiceBooks = 0;
      int totalCans20L = 0;
      int totalCans15L = 0;
      double totalPetrolLiters = 0.0;
      double totalLooseLiters = 0.0;

      for (final OutboundTransaction transaction in transactions) {
        switch (transaction.itemCode) {
          case InventoryItem.receiptBooksCode:
            totalReceiptBooks += transaction.bookQuantity;
          case InventoryItem.invoiceBooksCode:
            totalInvoiceBooks += transaction.bookQuantity;
          case InventoryItem.petrolCode:
            totalPetrolLiters += transaction.totalLiters;
            totalCans20L += transaction.cans20L;
            totalCans15L += transaction.cans15L;
            totalLooseLiters += transaction.looseLiters;
        }
      }

      return RepresentativeStatementSummary(
        transactions: List<OutboundTransaction>.unmodifiable(transactions),
        totalReceiptBooks: totalReceiptBooks,
        totalInvoiceBooks: totalInvoiceBooks,
        totalPetrolLiters: totalPetrolLiters,
        totalPetrolCans20L: totalCans20L,
        totalPetrolCans15L: totalCans15L,
        totalPetrolLooseLiters: totalLooseLiters,
      );
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return const RepresentativeStatementSummary();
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

  Future<void> _reload() async {
    final List<Representative> all = await _database.getRepresentatives(
      activeOnly: false,
    );
    _allRepresentatives = all;
    _activeRepresentatives = all
        .where((Representative representative) => representative.isActive)
        .toList();
  }

  /// ينظّف الحقول النصية الاختيارية: فراغات فقط ← null.
  static String? _normalizeOptional(String? value) {
    final String? trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}
