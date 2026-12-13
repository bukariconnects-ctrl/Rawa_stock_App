// اختبارات واجهات المرحلة 5 (Phase 5 widget tests).
//
// تغطي: نموذج الوارد (الدفاتر بدون أرقام تسلسلية + البترول بإجمالي اللترات)،
// ونموذج المنصرف (التحقق الذكي الحيّ: صالح/جزئي/متداخل/تجاوز الرصيد، وصرف
// البترول المرن 62 لترًا).
//
// ملاحظة: تستخدم الاختبارات مزوّد مخزن في الذاكرة (in-memory double) لأن
// عمليات sqflite لا تكتمل داخل ساعة اختبار الويدجت الوهمية. رسائل التحقق
// العربية في المزوّد الوهمي مطابقة لنصوص طبقة البيانات، والتحقق الحقيقي
// مُغطّى في `database_test.dart` و`providers_test.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/core/theme/app_theme.dart';
import 'package:rawa_stock_app/core/utils/number_formatter.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/inbound_transaction_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/outbound_transaction_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/models/stock_summary_model.dart';
import 'package:rawa_stock_app/providers/inventory_provider.dart';
import 'package:rawa_stock_app/providers/representative_provider.dart';
import 'package:rawa_stock_app/providers/settings_provider.dart';
import 'package:rawa_stock_app/screens/inbound_form_screen.dart';
import 'package:rawa_stock_app/screens/outbound_form_screen.dart';

/// عناصر المخزن الثلاثة الثابتة للاختبار.
const List<InventoryItem> _testItems = <InventoryItem>[
  InventoryItem(
    id: 1,
    code: InventoryItem.receiptBooksCode,
    name: AppStrings.receiptBooks,
    unit: AppStrings.bookUnit,
    minStockThreshold: 5,
    sheetsPerBook: 50,
  ),
  InventoryItem(
    id: 2,
    code: InventoryItem.invoiceBooksCode,
    name: AppStrings.creditInvoiceBooks,
    unit: AppStrings.bookUnit,
    minStockThreshold: 5,
    sheetsPerBook: 50,
  ),
  InventoryItem(
    id: 3,
    code: InventoryItem.petrolCode,
    name: AppStrings.petrol,
    unit: AppStrings.literUnit,
    minStockThreshold: 100,
  ),
];

/// مزوّد مخزن في الذاكرة: يحفظ الأرصدة ويحسب التحقق دون قاعدة بيانات.
class _MemoryInventoryProvider extends InventoryProvider {
  _MemoryInventoryProvider({
    this.receiptBooksBalance = 5,
    this.petrolBalance = 100,
    List<OutboundTransaction> existingOutbound =
        const <OutboundTransaction>[],
  }) : _existingOutbound = List<OutboundTransaction>.of(existingOutbound);

  int receiptBooksBalance;
  int invoiceBooksBalance = 5;
  double petrolBalance;

  final List<OutboundTransaction> _existingOutbound;
  InboundTransaction? lastInbound;
  OutboundTransaction? lastOutbound;
  int _nextId = 100;

  String? _error;
  @override
  String? get errorMessage => _error;
  @override
  void clearError() => _error = null;

  @override
  List<InventoryItem> get items =>
      List<InventoryItem>.unmodifiable(_testItems);

  @override
  PetrolStockDetail? get petrolDetail => null;

  @override
  List<ItemStockSummary> get stockSummaries =>
      List<ItemStockSummary>.unmodifiable(
        _testItems.map((InventoryItem item) {
          final double remaining = _balanceFor(item.code);
          return ItemStockSummary(
            item: item,
            totalInbound: remaining,
            totalOutbound: 0,
            remainingBalance: remaining,
            isLowStock: false,
          );
        }),
      );

  InventoryItem _itemById(int id) {
    return _testItems.firstWhere(
      (InventoryItem item) => item.id == id,
      orElse: () => _testItems.first,
    );
  }

  double _balanceFor(String code) {
    switch (code) {
      case InventoryItem.receiptBooksCode:
        return receiptBooksBalance.toDouble();
      case InventoryItem.invoiceBooksCode:
        return invoiceBooksBalance.toDouble();
      default:
        return petrolBalance;
    }
  }

  @override
  Future<int?> recordInbound(InboundTransaction transaction) async {
    final InventoryItem item = _itemById(transaction.itemId);
    if (item.isPetrol) {
      petrolBalance += transaction.totalLiters;
    } else if (item.code == InventoryItem.receiptBooksCode) {
      receiptBooksBalance += transaction.bookQuantity;
    } else {
      invoiceBooksBalance += transaction.bookQuantity;
    }
    lastInbound = transaction;
    notifyListeners();
    return ++_nextId;
  }

  @override
  Future<SerialValidationResult> validateBookOutbound({
    required int itemId,
    required int serialFrom,
    required int serialTo,
  }) async {
    final InventoryItem item = _itemById(itemId);
    if (serialFrom <= 0 || serialTo < serialFrom) {
      return const SerialValidationResult.invalid(
        'نطاق الأرقام غير صالح.',
      );
    }
    final int totalSheets = serialTo - serialFrom + 1;
    if (totalSheets % item.sheetsPerBook != 0) {
      return SerialValidationResult.invalid(
        'النطاق ($serialFrom - $serialTo) يساوي $totalSheets صفحة، وهي لا '
        'تمثّل دفاتر كاملة (${item.sheetsPerBook} صفحة لكل دفتر). '
        'لا يُسمح بالدفاتر الجزئية.',
      );
    }
    final int bookCount = totalSheets ~/ item.sheetsPerBook;

    for (final OutboundTransaction previous in _existingOutbound) {
      final int? from = previous.serialFrom;
      final int? to = previous.serialTo;
      if (previous.itemId == itemId &&
          from != null &&
          to != null &&
          from <= serialTo &&
          to >= serialFrom) {
        return SerialValidationResult.invalid(
          'النطاق ($serialFrom - $serialTo) يتداخل مع نطاق سابق '
          '($from - $to) صُرف للمندوب: ${previous.representativeNameSnapshot}.',
          calculatedBookCount: bookCount,
        );
      }
    }

    final double available = _balanceFor(item.code);
    if (bookCount > available) {
      return SerialValidationResult.invalid(
        'الكمية المطلوبة ($bookCount دفتر) تتجاوز الرصيد المتاح '
        '(${NumberFormatter.quantity(available)} دفتر).',
        calculatedBookCount: bookCount,
      );
    }
    return SerialValidationResult.valid(bookCount: bookCount);
  }

  @override
  Future<StockValidationResult> validatePetrolOutbound({
    required double liters,
  }) async {
    final double total = liters;
    if (total <= 0) {
      return StockValidationResult.invalid(
        'يجب إدخال كمية بترول أكبر من صفر.',
        requestedTotal: total,
        availableTotal: petrolBalance,
      );
    }
    if (total > petrolBalance) {
      return StockValidationResult.invalid(
        'الكمية المطلوبة (${NumberFormatter.quantity(total)} لتر) تتجاوز '
        'الرصيد المتاح (${NumberFormatter.quantity(petrolBalance)} لتر).',
        requestedTotal: total,
        availableTotal: petrolBalance,
      );
    }
    return StockValidationResult.valid(
      requestedTotal: total,
      availableTotal: petrolBalance,
    );
  }

  @override
  Future<int?> recordOutbound(OutboundTransaction transaction) async {
    final InventoryItem item = _itemById(transaction.itemId);
    if (item.isPetrol) {
      final StockValidationResult result = await validatePetrolOutbound(
        liters: transaction.totalLiters,
      );
      if (!result.isValid) {
        _error = result.errorMessage;
        notifyListeners();
        return null;
      }
      petrolBalance -= result.requestedTotal;
      transaction = transaction.copyWith(
        totalLiters: result.requestedTotal,
        bookQuantity: 0,
      );
    } else {
      final SerialValidationResult result = await validateBookOutbound(
        itemId: transaction.itemId,
        serialFrom: transaction.serialFrom ?? 0,
        serialTo: transaction.serialTo ?? 0,
      );
      if (!result.isValid) {
        _error = result.errorMessage;
        notifyListeners();
        return null;
      }
      transaction = transaction.copyWith(
        bookQuantity: result.calculatedBookCount,
        totalLiters: 0,
      );
      if (item.code == InventoryItem.receiptBooksCode) {
        receiptBooksBalance -= result.calculatedBookCount;
      } else {
        invoiceBooksBalance -= result.calculatedBookCount;
      }
    }
    lastOutbound = transaction;
    notifyListeners();
    return ++_nextId;
  }
}

/// مزوّد إعدادات في الذاكرة (اسم أمين المخزن فقط).
class _MemorySettingsProvider extends SettingsProvider {
  final AppSettings _memorySettings = AppSettings.defaults();

  @override
  AppSettings get settings => _memorySettings;

  @override
  String get warehouseKeeperName => _memorySettings.warehouseKeeperName;

  @override
  bool get hasDefaultSignature => false;
}

/// مزوّد مناديب في الذاكرة بقائمة نشطة جاهزة.
class _MemoryRepresentativeProvider extends RepresentativeProvider {
  _MemoryRepresentativeProvider(this._items);

  final List<Representative> _items;

  @override
  List<Representative> get allRepresentatives =>
      List<Representative>.unmodifiable(_items);

  @override
  List<Representative> get activeRepresentatives =>
      List<Representative>.unmodifiable(
        _items.where((Representative r) => r.isActive),
      );
}

Representative _representative(int id, String name) {
  return Representative(
    id: id,
    name: name,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required _MemoryInventoryProvider inventory,
    _MemoryRepresentativeProvider? representatives,
    _MemorySettingsProvider? settings,
  }) async {
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<InventoryProvider>.value(value: inventory),
          ChangeNotifierProvider<SettingsProvider>.value(
            value: settings ?? _MemorySettingsProvider(),
          ),
          ChangeNotifierProvider<RepresentativeProvider>.value(
            value: representatives ??
                _MemoryRepresentativeProvider(<Representative>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: screen,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> enterAndPump(
    WidgetTester tester,
    Key key,
    String text,
  ) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.enterText(find.byKey(key), text);
    await tester.pump();
  }

  Future<void> tapAndPump(WidgetTester tester, Key key) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
  }

  testWidgets('وارد الدفاتر: لا حقول أرقام تسلسلية وزيادة الرصيد',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(receiptBooksBalance: 5);
    await pumpScreen(tester, const InboundFormScreen(), inventory: inventory);

    // الوارد لا يحتوي نطاق أرقام متسلسلة إطلاقًا.
    expect(find.byKey(const Key('outbound-serial-from')), findsNothing);
    expect(find.byKey(const Key('inbound-serial-from')), findsNothing);
    expect(find.byKey(const Key('inbound-serial-to')), findsNothing);

    await enterAndPump(tester, const Key('inbound-book-quantity'), '2');
    await enterAndPump(
      tester,
      const Key('inbound-delivered-by'),
      'إدارة المخزن',
    );
    await tapAndPump(tester, const Key('inbound-submit'));

    expect(find.text(AppStrings.inboundSaved), findsOneWidget);
    expect(inventory.receiptBooksBalance, 7);
    expect(inventory.lastInbound?.bookQuantity, 2);
    expect(inventory.lastInbound?.totalLiters, 0);

    // «تسجيل سند آخر» يغلق النافذة ويُفرِّغ الكمية.
    await tester.tap(find.text(AppStrings.recordAnother));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.inboundSaved), findsNothing);
    expect(
      tester.widget<TextFormField>(find.byKey(const Key('inbound-book-quantity'))).controller?.text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('وارد البترول: 85 لترًا في حقل واحد وحفظه',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(petrolBalance: 100);
    await pumpScreen(tester, const InboundFormScreen(), inventory: inventory);

    await tapAndPump(tester, const Key('item-option-petrol'));
    await enterAndPump(tester, const Key('inbound-liters'), '85');

    await enterAndPump(
      tester,
      const Key('inbound-delivered-by'),
      'إدارة المخزن',
    );
    await tapAndPump(tester, const Key('inbound-submit'));

    expect(find.text(AppStrings.inboundSaved), findsOneWidget);
    expect(inventory.petrolBalance, 185);
    expect(inventory.lastInbound?.totalLiters, 85);
    expect(inventory.lastInbound?.cans20L, 0);
    expect(inventory.lastInbound?.cans15L, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('وارد البترول: رفض كمية صفر', (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(petrolBalance: 100);
    await pumpScreen(tester, const InboundFormScreen(), inventory: inventory);

    await tapAndPump(tester, const Key('item-option-petrol'));
    await enterAndPump(tester, const Key('inbound-liters'), '0');
    await enterAndPump(
      tester,
      const Key('inbound-delivered-by'),
      'إدارة المخزن',
    );
    await tapAndPump(tester, const Key('inbound-submit'));

    expect(find.text(AppStrings.petrolTotalPositive), findsWidgets);
    expect(find.text(AppStrings.inboundSaved), findsNothing);
    expect(inventory.lastInbound, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('منصرف الدفاتر: تحقق أخضر للنطاق الصالح وخصم الرصيد',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(receiptBooksBalance: 5);
    final _MemoryRepresentativeProvider representatives =
        _MemoryRepresentativeProvider(<Representative>[
      _representative(1, 'مندوب اختبار'),
    ]);

    await pumpScreen(
      tester,
      const OutboundFormScreen(),
      inventory: inventory,
      representatives: representatives,
    );

    await enterAndPump(tester, const Key('outbound-serial-from'), '1');
    await enterAndPump(tester, const Key('outbound-serial-to'), '100');

    expect(find.byKey(const Key('validation-banner-valid')), findsOneWidget);
    expect(find.textContaining('صالح للصرف: 2 دفتر (100 ورقة)'), findsOneWidget);

    await tapAndPump(tester, const Key('outbound-representative'));
    await tester.tap(find.text('مندوب اختبار').last);
    await tester.pumpAndSettle();

    await enterAndPump(tester, const Key('outbound-admin-order'), 'أمر 55');
    await tapAndPump(tester, const Key('outbound-submit'));

    expect(find.text(AppStrings.outboundSaved), findsOneWidget);
    expect(inventory.receiptBooksBalance, 3);
    expect(inventory.lastOutbound?.bookQuantity, 2);
    expect(inventory.lastOutbound?.adminOrderNumber, 'أمر 55');
    expect(tester.takeException(), isNull);
  });

  testWidgets('منصرف الدفاتر: رفض النطاق الجزئي 1 - 75 برسالة عربية',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(receiptBooksBalance: 5);
    await pumpScreen(tester, const OutboundFormScreen(), inventory: inventory);

    await enterAndPump(tester, const Key('outbound-serial-from'), '1');
    await enterAndPump(tester, const Key('outbound-serial-to'), '75');

    expect(find.byKey(const Key('validation-banner-error')), findsOneWidget);
    expect(find.textContaining('لا يُسمح بالدفاتر الجزئية'), findsOneWidget);
    expect(find.byKey(const Key('validation-banner-valid')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('منصرف الدفاتر: كشف التداخل مع نطاق صُرف لمندوب سابق',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory = _MemoryInventoryProvider(
      receiptBooksBalance: 5,
      existingOutbound: <OutboundTransaction>[
        OutboundTransaction(
          id: 1,
          itemId: 1,
          representativeId: 9,
          representativeNameSnapshot: 'مندوب سابق',
          adminOrderNumber: 'أمر 10',
          serialFrom: 1,
          serialTo: 100,
          bookQuantity: 2,
          deliveredBy: 'أمين المخزن',
          transactionDate: DateTime(2026, 12, 1),
          dayName: 'الثلاثاء',
          createdAt: DateTime(2026, 12, 1),
        ),
      ],
    );
    await pumpScreen(tester, const OutboundFormScreen(), inventory: inventory);

    await enterAndPump(tester, const Key('outbound-serial-from'), '51');
    await enterAndPump(tester, const Key('outbound-serial-to'), '100');

    expect(find.byKey(const Key('validation-banner-error')), findsOneWidget);
    expect(find.textContaining('يتداخل مع نطاق سابق'), findsOneWidget);
    expect(find.textContaining('مندوب سابق'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('منصرف البترول: 62.5 لترًا في حقل واحد وخصمها من الرصيد',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(petrolBalance: 100);
    final _MemoryRepresentativeProvider representatives =
        _MemoryRepresentativeProvider(<Representative>[
      _representative(1, 'مندوب البترول'),
    ]);

    await pumpScreen(
      tester,
      const OutboundFormScreen(),
      inventory: inventory,
      representatives: representatives,
    );

    await tapAndPump(tester, const Key('item-option-petrol'));
    await enterAndPump(tester, const Key('outbound-liters'), '62.5');

    expect(find.byKey(const Key('validation-banner-valid')), findsOneWidget);
    expect(find.textContaining(AppStrings.validForIssue), findsOneWidget);

    await tapAndPump(tester, const Key('outbound-representative'));
    await tester.tap(find.text('مندوب البترول').last);
    await tester.pumpAndSettle();

    await enterAndPump(tester, const Key('outbound-admin-order'), 'أمر 77');
    await tapAndPump(tester, const Key('outbound-submit'));

    expect(find.text(AppStrings.outboundSaved), findsOneWidget);
    expect(inventory.petrolBalance, 37.5);
    expect(inventory.lastOutbound?.totalLiters, 62.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('منصرف البترول: رفض كمية تتجاوز الرصيد المتاح',
      (WidgetTester tester) async {
    final _MemoryInventoryProvider inventory =
        _MemoryInventoryProvider(petrolBalance: 50);
    await pumpScreen(tester, const OutboundFormScreen(), inventory: inventory);

    await tapAndPump(tester, const Key('item-option-petrol'));
    await enterAndPump(tester, const Key('outbound-liters'), '100');

    expect(find.byKey(const Key('validation-banner-error')), findsOneWidget);
    expect(find.textContaining('تتجاوز الرصيد المتاح'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
