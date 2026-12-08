// اختبارات قاعدة البيانات المحلية (Phase 2 database tests).
//
// تعمل على قاعدة في الذاكرة عبر sqflite_common_ffi، فلا تلمس أي ملفات
// على القرص. تغطي: الزرع الأولي، حركات الدفاتر والبترول، التحقق الذكي
// من نطاقات الأرقام والرصيد، إدارة المناديب، وكشف الحركة.

import 'package:flutter_test/flutter_test.dart';
import 'package:rawa_stock_app/core/constants/factory_info.dart';
import 'package:rawa_stock_app/core/utils/date_formatter.dart';
import 'package:rawa_stock_app/database/database_helper.dart';
import 'package:rawa_stock_app/database/validation_exception.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/inbound_transaction_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/outbound_transaction_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/models/stock_summary_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper helper;
  late InventoryItem receiptBooks;
  late InventoryItem petrol;

  setUpAll(() {
    // تهيئة SQLite الأصلية للاختبارات على سطح المكتب.
    sqfliteFfiInit();
  });

  setUp(() async {
    await DatabaseHelper.configureForTesting(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    helper = DatabaseHelper.instance;
    receiptBooks = (await helper.getItemByCode(
      InventoryItem.receiptBooksCode,
    ))!;
    petrol = (await helper.getItemByCode(InventoryItem.petrolCode))!;
  });

  tearDown(() async {
    await DatabaseHelper.resetConfiguration();
  });

  test('يزرع العناصر الثلاثة والإعدادات الافتراضية عند إنشاء القاعدة', () async {
    final List<InventoryItem> items = await helper.getAllItems();

    expect(items, hasLength(3));
    expect(
      items.map((InventoryItem item) => item.code).toList(),
      <String>['receipt_books', 'invoice_books', 'petrol'],
    );
    expect(receiptBooks.name, 'دفاتر سندات قبض');
    expect(receiptBooks.unit, 'دفتر');
    expect(receiptBooks.minStockThreshold, 5);
    expect(receiptBooks.sheetsPerBook, 50);
    expect(petrol.name, 'بترول');
    expect(petrol.unit, 'لتر');
    expect(petrol.minStockThreshold, 100);
    expect(petrol.sheetsPerBook, 0);

    final AppSettings settings = await helper.getAppSettings();
    expect(settings.id, AppSettings.settingsId);
    expect(settings.factoryNameAr, FactoryInfo.arabicTitle);
    expect(settings.factoryPhone, FactoryInfo.phone);
    expect(settings.factoryMobile, FactoryInfo.mobile);
    expect(settings.warehouseKeeperName, isNotEmpty);
  });

  test('يسجّل الوارد والمنصرف ويحسب رصيد الدفاتر بدقة', () async {
    await helper.insertInbound(_newInbound(receiptBooks, books: 10));
    final Representative rep = await _createRepresentative(helper);

    final SerialValidationResult validation = await helper
        .validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 1,
      serialTo: 50,
    );
    expect(validation.isValid, isTrue);
    expect(validation.calculatedBookCount, 1);

    // نمرّر bookQuantity = 0 للتأكد من أن القاعدة تعيد حسابه.
    final int outboundId = await helper.insertOutbound(
      _newBookOutbound(
        item: receiptBooks,
        representative: rep,
        from: 1,
        to: 50,
      ),
    );
    final OutboundTransaction? stored = await helper.getOutboundById(
      outboundId,
    );
    expect(stored, isNotNull);
    expect(stored!.bookQuantity, 1);
    expect(stored.itemName, receiptBooks.name);

    final ItemStockSummary summary = (await helper.getAllStockSummaries())
        .firstWhere((ItemStockSummary s) => s.itemCode == 'receipt_books');
    expect(summary.totalInbound, 10);
    expect(summary.totalOutbound, 1);
    expect(summary.remainingBalance, 9);
    expect(summary.isLowStock, isFalse);
  });

  test('يرفض الدفاتر الجزئية والنطاقات غير الصالحة', () async {
    final SerialValidationResult partial = await helper.validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 1,
      serialTo: 120,
    );
    expect(partial.isValid, isFalse);
    expect(partial.errorMessage, contains('دفاتر كاملة'));

    final SerialValidationResult reversed = await helper.validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 51,
      serialTo: 50,
    );
    expect(reversed.isValid, isFalse);

    final SerialValidationResult startsAtZero = await helper
        .validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 0,
      serialTo: 50,
    );
    expect(startsAtZero.isValid, isFalse);
  });

  test('يرفض تداخل نطاق الدفاتر مع نطاق سابق ويعرض المندوب', () async {
    await helper.insertInbound(_newInbound(receiptBooks, books: 10));
    final Representative rep = await _createRepresentative(
      helper,
      name: 'سالم العبسي',
    );
    await helper.insertOutbound(
      _newBookOutbound(
        item: receiptBooks,
        representative: rep,
        from: 1,
        to: 50,
      ),
    );

    final SerialValidationResult overlap = await helper.validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 1,
      serialTo: 100,
    );
    expect(overlap.isValid, isFalse);
    expect(overlap.errorMessage, contains('سالم العبسي'));
    expect(overlap.overlappingTransaction, isNotNull);
    expect(overlap.overlappingTransaction!.serialFrom, 1);
    expect(overlap.overlappingTransaction!.serialTo, 50);

    // النطاق التالي المتصل (51 - 100) صالح ويساوي دفترًا واحدًا.
    final SerialValidationResult next = await helper.validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 51,
      serialTo: 100,
    );
    expect(next.isValid, isTrue);
    expect(next.calculatedBookCount, 1);
  });

  test('يرفض صرف كمية تتجاوز رصيد الدفاتر (تحقق وإدخال)', () async {
    await helper.insertInbound(_newInbound(receiptBooks, books: 1));
    final Representative rep = await _createRepresentative(helper);

    final SerialValidationResult tooMany = await helper.validateBookOutbound(
      itemId: receiptBooks.id!,
      serialFrom: 1,
      serialTo: 150,
    );
    expect(tooMany.isValid, isFalse);
    expect(tooMany.errorMessage, contains('تتجاوز'));

    await expectLater(
      helper.insertOutbound(
        _newBookOutbound(
          item: receiptBooks,
          representative: rep,
          from: 1,
          to: 150,
        ),
      ),
      throwsA(isA<OutboundValidationException>()),
    );

    final ItemStockSummary summary = (await helper.getAllStockSummaries())
        .firstWhere((ItemStockSummary s) => s.itemCode == 'receipt_books');
    expect(summary.remainingBalance, 1);
  });

  test('يسجّل بترول وارد (20L + 15L) ويحسب اللترات', () async {
    await helper.insertInbound(_newInbound(petrol, cans20: 3, cans15: 2));

    final List<InboundTransaction> inbound = await helper
        .getInboundTransactions(itemId: petrol.id!);
    expect(inbound, hasLength(1));
    expect(inbound.first.totalLiters, 90);
    expect(inbound.first.cans20L, 3);
    expect(inbound.first.cans15L, 2);
  });

  test('يسمح بصرف بترول مرن: 2×20 + 1×15 + 7 = 62 لترًا ويحسب المتبقي', () async {
    await helper.insertInbound(_newInbound(petrol, cans20: 3, cans15: 2));
    final Representative rep = await _createRepresentative(helper);

    final StockValidationResult validation = await helper
        .validatePetrolOutbound(cans20L: 2, cans15L: 1, looseLiters: 7);
    expect(validation.isValid, isTrue);
    expect(validation.requestedTotal, 62);

    final int id = await helper.insertOutbound(
      _newPetrolOutbound(
        item: petrol,
        representative: rep,
        cans20: 2,
        cans15: 1,
        loose: 7,
      ),
    );
    final OutboundTransaction? stored = await helper.getOutboundById(id);
    expect(stored, isNotNull);
    expect(stored!.totalLiters, 62);
    expect(stored.serialFrom, isNull);
    expect(stored.serialTo, isNull);

    final PetrolStockDetail detail = await helper.getPetrolStockDetail();
    expect(detail.totalInboundLiters, 90);
    expect(detail.totalOutboundLiters, 62);
    expect(detail.remainingLiters, 28);
    expect(detail.netCans20L, 1);
    expect(detail.netCans15L, 1);
    expect(detail.outboundLooseLiters, 7);
  });

  test('يرفض صرف بترول يتجاوز الرصيد ولا يغيّر الأرصدة', () async {
    await helper.insertInbound(_newInbound(petrol, cans20: 2, cans15: 2));
    final Representative rep = await _createRepresentative(helper);

    final StockValidationResult invalid = await helper.validatePetrolOutbound(
      cans20L: 5,
      cans15L: 0,
      looseLiters: 0,
    );
    expect(invalid.isValid, isFalse);
    expect(invalid.errorMessage, contains('تتجاوز'));

    await expectLater(
      helper.insertOutbound(
        _newPetrolOutbound(
          item: petrol,
          representative: rep,
          cans20: 5,
        ),
      ),
      throwsA(isA<OutboundValidationException>()),
    );

    final PetrolStockDetail detail = await helper.getPetrolStockDetail();
    expect(detail.remainingLiters, 70);
    expect(detail.outboundCans20L, 0);
  });

  test('يدير المناديب: إضافة، تعطيل، تحديث', () async {
    final Representative rep = await _createRepresentative(helper);
    expect(rep.id, isNotNull);
    expect(rep.isActive, isTrue);
    expect(await helper.getRepresentatives(), hasLength(1));

    await helper.toggleRepresentativeActive(rep.id!, false);
    expect(await helper.getRepresentatives(), isEmpty);
    expect(await helper.getRepresentatives(activeOnly: false), hasLength(1));

    final Representative deactivated =
        (await helper.getRepresentatives(activeOnly: false)).single;
    await helper.updateRepresentative(
      deactivated.copyWith(name: 'علي محمد', phone: '700111222'),
    );
    final Representative updated =
        (await helper.getRepresentatives(activeOnly: false)).single;
    expect(updated.name, 'علي محمد');
    expect(updated.phone, '700111222');
    expect(updated.routeOrVehicle, 'خط الحوبان');
    expect(updated.isActive, isFalse);
  });

  test('يعيد كشف حركة المندوب مع حقول العنصر', () async {
    await helper.insertInbound(_newInbound(receiptBooks, books: 5));
    final Representative rep = await _createRepresentative(helper);
    await helper.insertOutbound(
      _newBookOutbound(
        item: receiptBooks,
        representative: rep,
        from: 1,
        to: 50,
      ),
    );
    await helper.insertOutbound(
      _newBookOutbound(
        item: receiptBooks,
        representative: rep,
        from: 51,
        to: 100,
      ),
    );

    final List<OutboundTransaction> statement = await helper
        .getRepresentativeStatement(rep.id!);
    expect(statement, hasLength(2));
    expect(
      statement.every(
        (OutboundTransaction t) => t.representativeId == rep.id,
      ),
      isTrue,
    );
    expect(
      statement.every((OutboundTransaction t) => t.itemName == receiptBooks.name),
      isTrue,
    );

    final List<OutboundTransaction> search = await helper
        .getOutboundTransactions(searchQuery: 'AO-100');
    expect(search, hasLength(2));
  });

  test('يحدّث إعدادات العناصر وإعدادات التطبيق', () async {
    await helper.updateItemSettings(
      receiptBooks.id!,
      minThreshold: 12,
      sheetsPerBook: 100,
    );
    final InventoryItem updatedItem = (await helper.getItemByCode(
      InventoryItem.receiptBooksCode,
    ))!;
    expect(updatedItem.minStockThreshold, 12);
    expect(updatedItem.sheetsPerBook, 100);

    final AppSettings settings = await helper.getAppSettings();
    await helper.updateAppSettings(
      settings.copyWith(warehouseKeeperName: 'محمد ناصر'),
    );
    final AppSettings reloaded = await helper.getAppSettings();
    expect(reloaded.warehouseKeeperName, 'محمد ناصر');
    expect(reloaded.factoryNameAr, FactoryInfo.arabicTitle);
  });

  test('يحسب حالة الرصيد المنخفض حسب الحد الأدنى', () async {
    await helper.insertInbound(_newInbound(receiptBooks, books: 3));
    ItemStockSummary summary = (await helper.getAllStockSummaries())
        .firstWhere((ItemStockSummary s) => s.itemCode == 'receipt_books');
    expect(summary.remainingBalance, 3);
    expect(summary.isLowStock, isTrue);

    await helper.insertInbound(_newInbound(receiptBooks, books: 7));
    summary = (await helper.getAllStockSummaries())
        .firstWhere((ItemStockSummary s) => s.itemCode == 'receipt_books');
    expect(summary.remainingBalance, 10);
    expect(summary.isLowStock, isFalse);
  });

  test('أدوات التاريخ: أسماء الأيام العربية والتخزين ISO', () {
    final DateTime saturday = DateTime(2026, 12, 5);
    for (int i = 0; i < 7; i++) {
      expect(
        DateFormatter.dayName(saturday.add(Duration(days: i))),
        DateFormatter.arabicWeekDays[i],
      );
    }
    expect(DateFormatter.dayName(saturday), 'السبت');

    expect(
      DateFormatter.toStorage(DateTime(2026, 1, 2, 3, 4, 5)),
      '2026-01-02T03:04:05',
    );
    final DateTime parsed = DateFormatter.fromStorage('2026-12-08T14:35:00');
    expect(parsed.year, 2026);
    expect(DateFormatter.formatTime(parsed), '02:35 م');
    expect(
      DateFormatter.toStorage(DateFormatter.startOfDay(parsed)),
      '2026-12-08T00:00:00',
    );
  });
}

// -----------------------------------------------------------------------------
// دوال مساعدة للاختبار — Test factories
// -----------------------------------------------------------------------------

InboundTransaction _newInbound(
  InventoryItem item, {
  int books = 0,
  int cans20 = 0,
  int cans15 = 0,
}) {
  final DateTime now = DateTime(2026, 12, 8, 9, 30);
  return InboundTransaction(
    itemId: item.id!,
    bookQuantity: books,
    cans20L: cans20,
    cans15L: cans15,
    deliveredBy: 'الإدارة',
    receivedBy: 'أمين المخزن',
    transactionDate: now,
    dayName: DateFormatter.dayName(now),
    createdAt: now,
  );
}

OutboundTransaction _newBookOutbound({
  required InventoryItem item,
  required Representative representative,
  required int from,
  required int to,
  int books = 0,
}) {
  final DateTime now = DateTime(2026, 12, 8, 10, 15);
  return OutboundTransaction(
    itemId: item.id!,
    representativeId: representative.id!,
    representativeNameSnapshot: representative.name,
    adminOrderNumber: 'AO-100',
    serialFrom: from,
    serialTo: to,
    bookQuantity: books,
    deliveredBy: 'أمين المخزن',
    transactionDate: now,
    dayName: DateFormatter.dayName(now),
    createdAt: now,
  );
}

OutboundTransaction _newPetrolOutbound({
  required InventoryItem item,
  required Representative representative,
  int cans20 = 0,
  int cans15 = 0,
  double loose = 0,
}) {
  final DateTime now = DateTime(2026, 12, 8, 11, 0);
  return OutboundTransaction(
    itemId: item.id!,
    representativeId: representative.id!,
    representativeNameSnapshot: representative.name,
    adminOrderNumber: 'AO-200',
    cans20L: cans20,
    cans15L: cans15,
    looseLiters: loose,
    deliveredBy: 'أمين المخزن',
    transactionDate: now,
    dayName: DateFormatter.dayName(now),
    createdAt: now,
  );
}

Future<Representative> _createRepresentative(
  DatabaseHelper helper, {
  String name = 'علي الصالحي',
}) async {
  final int id = await helper.insertRepresentative(
    Representative(
      name: name,
      phone: '777123456',
      routeOrVehicle: 'خط الحوبان',
      createdAt: DateTime(2026, 12, 1),
    ),
  );
  final List<Representative> reps = await helper.getRepresentatives(
    activeOnly: false,
  );
  return reps.firstWhere((Representative rep) => rep.id == id);
}
