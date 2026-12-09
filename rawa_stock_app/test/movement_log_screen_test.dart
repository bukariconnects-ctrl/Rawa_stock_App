// اختبارات سجل الحركات (Phase 7 movement log widget tests).
//
// تغطي: العرض العربي RTL بدون تجاوز على 360dp، وتصفية الكل/وارد/منصرف،
// وتصفية الصنف، والبحث النصي.
//
// ملاحظة: تستخدم مزوّد مخزن في الذاكرة لأن sqflite لا يكتمل داخل ساعة
// اختبار الويدجت؛ الاستعلامات الحقيقية مُغطّاة في `database_test.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/core/theme/app_theme.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/inbound_transaction_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/outbound_transaction_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/providers/inventory_provider.dart';
import 'package:rawa_stock_app/providers/representative_provider.dart';
import 'package:rawa_stock_app/providers/settings_provider.dart';
import 'package:rawa_stock_app/screens/movement_log_screen.dart';

const List<InventoryItem> _items = <InventoryItem>[
  InventoryItem(
    id: 1,
    code: InventoryItem.receiptBooksCode,
    name: AppStrings.receiptBooks,
    unit: AppStrings.bookUnit,
    sheetsPerBook: 50,
  ),
  InventoryItem(
    id: 2,
    code: InventoryItem.invoiceBooksCode,
    name: AppStrings.creditInvoiceBooks,
    unit: AppStrings.bookUnit,
    sheetsPerBook: 50,
  ),
  InventoryItem(
    id: 3,
    code: InventoryItem.petrolCode,
    name: AppStrings.petrol,
    unit: AppStrings.literUnit,
  ),
];

InboundTransaction _inboundTransaction({
  required int id,
  required int itemId,
  required String itemCode,
  required String itemName,
  int books = 0,
  double liters = 0,
}) {
  return InboundTransaction(
    id: id,
    itemId: itemId,
    bookQuantity: books,
    totalLiters: liters,
    deliveredBy: 'إدارة المخزن',
    receivedBy: 'أمين المخزن',
    transactionDate: DateTime(2026, 12, 9, 9, id),
    dayName: 'الأربعاء',
    createdAt: DateTime(2026, 12, 9, 9, id),
    itemName: itemName,
    itemCode: itemCode,
  );
}

OutboundTransaction _outboundTransaction({
  required int id,
  required int itemId,
  required String itemCode,
  required String itemName,
  required String order,
  int books = 0,
  double liters = 0,
}) {
  return OutboundTransaction(
    id: id,
    itemId: itemId,
    representativeId: 1,
    representativeNameSnapshot: 'مندوب السجل',
    adminOrderNumber: order,
    serialFrom: books > 0 ? 1 : null,
    serialTo: books > 0 ? books * 50 : null,
    bookQuantity: books,
    totalLiters: liters,
    deliveredBy: 'أمين المخزن',
    transactionDate: DateTime(2026, 12, 9, 12, id),
    dayName: 'الأربعاء',
    createdAt: DateTime(2026, 12, 9, 12, id),
    itemName: itemName,
    itemCode: itemCode,
  );
}

/// مزوّد مخزن في الذاكرة يعيد حركات ثابتة ويطبّق البحث والتصفية.
class _MemoryInventoryProvider extends InventoryProvider {
  final List<InboundTransaction> _inbound = <InboundTransaction>[
    _inboundTransaction(
      id: 1,
      itemId: 1,
      itemCode: InventoryItem.receiptBooksCode,
      itemName: AppStrings.receiptBooks,
      books: 5,
    ),
    _inboundTransaction(
      id: 2,
      itemId: 3,
      itemCode: InventoryItem.petrolCode,
      itemName: AppStrings.petrol,
      liters: 85,
    ),
  ];

  final List<OutboundTransaction> _outbound = <OutboundTransaction>[
    _outboundTransaction(
      id: 3,
      itemId: 1,
      itemCode: InventoryItem.receiptBooksCode,
      itemName: AppStrings.receiptBooks,
      order: 'أمر 55',
      books: 2,
    ),
  ];

  @override
  List<InventoryItem> get items => List<InventoryItem>.unmodifiable(_items);

  @override
  Future<List<InboundTransaction>> fetchInboundHistory({
    int? itemId,
    DateTime? fromDate,
    DateTime? toDate,
    String? searchQuery,
  }) async {
    return _inbound.where((InboundTransaction transaction) {
      if (itemId != null && transaction.itemId != itemId) {
        return false;
      }
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final String haystack = <String>[
          transaction.deliveredBy,
          transaction.receivedBy,
          transaction.notes ?? '',
          transaction.itemName ?? '',
        ].join(' ');
        if (!haystack.contains(searchQuery)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<List<OutboundTransaction>> fetchOutboundHistory({
    int? itemId,
    int? representativeId,
    DateTime? fromDate,
    DateTime? toDate,
    String? searchQuery,
  }) async {
    return _outbound.where((OutboundTransaction transaction) {
      if (itemId != null && transaction.itemId != itemId) {
        return false;
      }
      if (representativeId != null &&
          transaction.representativeId != representativeId) {
        return false;
      }
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final String haystack = <String>[
          transaction.representativeNameSnapshot,
          transaction.adminOrderNumber,
          transaction.notes ?? '',
          transaction.itemName ?? '',
        ].join(' ');
        if (!haystack.contains(searchQuery)) {
          return false;
        }
      }
      return true;
    }).toList();
  }
}

class _MemoryRepresentativeProvider extends RepresentativeProvider {
  @override
  List<Representative> get allRepresentatives => <Representative>[
        Representative(
          id: 1,
          name: 'مندوب السجل',
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

  @override
  List<Representative> get activeRepresentatives => allRepresentatives;
}

class _MemorySettingsProvider extends SettingsProvider {
  final AppSettings _memorySettings = AppSettings.defaults();

  @override
  AppSettings get settings => _memorySettings;
}

void main() {
  Future<void> pumpLog(
    WidgetTester tester, {
    Size size = const Size(360, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<InventoryProvider>.value(
            value: _MemoryInventoryProvider(),
          ),
          ChangeNotifierProvider<RepresentativeProvider>.value(
            value: _MemoryRepresentativeProvider(),
          ),
          ChangeNotifierProvider<SettingsProvider>.value(
            value: _MemorySettingsProvider(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const MovementLogScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('يعرض الحركات الثلاث باتجاه RTL بدون تجاوز',
      (WidgetTester tester) async {
    await pumpLog(tester);

    expect(find.text('${AppStrings.movementsCount}: 3'), findsOneWidget);
    expect(find.text(AppStrings.inbound), findsWidgets);
    expect(find.text(AppStrings.outbound), findsWidgets);
    expect(find.text('أمر 55'), findsNothing);
    expect(find.textContaining('أمر 55'), findsOneWidget);

    expect(
      Directionality.of(tester.element(find.byType(MovementLogScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('تصفية «وارد» تخفي حركات المنصرف',
      (WidgetTester tester) async {
    await pumpLog(tester);

    await tester.tap(find.byKey(const Key('movement-type-inbound')));
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.movementsCount}: 2'), findsOneWidget);
    expect(find.textContaining('أمر 55'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تصفية «منصرف» تعرض حركة واحدة',
      (WidgetTester tester) async {
    await pumpLog(tester);

    await tester.tap(find.byKey(const Key('movement-type-outbound')));
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.movementsCount}: 1'), findsOneWidget);
    expect(find.textContaining('أمر 55'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('البحث برقم أمر الصرف يصفّي النتائج',
      (WidgetTester tester) async {
    await pumpLog(tester);

    await tester.enterText(find.byKey(const Key('movement-search')), 'أمر 55');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.movementsCount}: 1'), findsOneWidget);
    expect(
      find.text('${AppStrings.adminOrderNumber}: أمر 55'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('تصفية الصنف (بترول) تعرض حركة واحدة',
      (WidgetTester tester) async {
    await pumpLog(tester);

    await tester.tap(find.byKey(const Key('movement-item-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.petrol).last);
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.movementsCount}: 1'), findsOneWidget);
    expect(find.text('85 لتر'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('إعادة ضبط الفلاتر تعيد كل الحركات',
      (WidgetTester tester) async {
    await pumpLog(tester);

    await tester.tap(find.byKey(const Key('movement-type-outbound')));
    await tester.pumpAndSettle();
    expect(find.text('${AppStrings.movementsCount}: 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('movement-reset-filters')));
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.movementsCount}: 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
