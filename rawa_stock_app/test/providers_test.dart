// اختبارات المزوّدين (Phase 3 providers tests).
//
// تعمل على قاعدة في الذاكرة عبر sqflite_common_ffi (لا تلمس القرص)، وتغطي:
// الإعدادات (اسم أمين المخزن والتوقيع الافتراضي ومسحه)، إدارة المناديب وكشف
// الحركة، وأرصدة المخزن وتسجيل الحركات والتحقق الذكي من الصرف.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/core/utils/date_formatter.dart';
import 'package:rawa_stock_app/database/database_helper.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/inbound_transaction_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/outbound_transaction_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/models/representative_statement_summary.dart';
import 'package:rawa_stock_app/models/stock_summary_model.dart';
import 'package:rawa_stock_app/providers/inventory_provider.dart';
import 'package:rawa_stock_app/providers/representative_provider.dart';
import 'package:rawa_stock_app/providers/settings_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    // تهيئة SQLite الأصلية للاختبارات على سطح المكتب.
    sqfliteFfiInit();
  });

  setUp(() async {
    await DatabaseHelper.configureForTesting(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
  });

  tearDown(() async {
    await DatabaseHelper.resetConfiguration();
  });

  // ---------------------------------------------------------------------------
  // SettingsProvider
  // ---------------------------------------------------------------------------
  group('SettingsProvider', () {
    test('يحمّل الإعدادات الافتراضية من قاعدة البيانات', () async {
      final SettingsProvider provider = SettingsProvider();

      await provider.loadSettings();

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.warehouseKeeperName, AppStrings.warehouseKeeper);
      expect(provider.hasDefaultSignature, isFalse);
      expect(provider.settings.id, AppSettings.settingsId);
    });

    test('يحدّث اسم أمين المخزن ويحفظه بعد التنظيف', () async {
      final SettingsProvider provider = SettingsProvider();
      await provider.loadSettings();

      final bool ok = await provider.updateKeeperName('  أحمد علي  ');

      expect(ok, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.warehouseKeeperName, 'أحمد علي');

      final AppSettings stored = await DatabaseHelper.instance.getAppSettings();
      expect(stored.warehouseKeeperName, 'أحمد علي');
    });

    test('يرفض اسم أمين مخزن فارغًا ويسمح بمسح الخطأ', () async {
      final SettingsProvider provider = SettingsProvider();
      await provider.loadSettings();

      final bool ok = await provider.updateKeeperName('    ');

      expect(ok, isFalse);
      expect(provider.errorMessage, isNotNull);
      expect(provider.warehouseKeeperName, AppStrings.warehouseKeeper);

      provider.clearError();
      expect(provider.errorMessage, isNull);
    });

    test('يحفظ التوقيع الافتراضي ثم يمسحه عند تمرير null', () async {
      final SettingsProvider provider = SettingsProvider();
      await provider.loadSettings();
      final Uint8List signature = Uint8List.fromList(<int>[1, 2, 3, 4, 5]);

      expect(await provider.updateDefaultSignature(signature), isTrue);
      expect(provider.hasDefaultSignature, isTrue);
      final AppSettings withSignature =
          await DatabaseHelper.instance.getAppSettings();
      expect(withSignature.defaultKeeperSignature, isNotNull);
      expect(withSignature.defaultKeeperSignature, hasLength(5));

      // تمرير null صراحةً يجب أن يمسح التوقيع من قاعدة البيانات.
      expect(await provider.updateDefaultSignature(null), isTrue);
      expect(provider.hasDefaultSignature, isFalse);
      expect(provider.settings.defaultKeeperSignature, isNull);

      final AppSettings cleared =
          await DatabaseHelper.instance.getAppSettings();
      expect(cleared.defaultKeeperSignature, isNull);
    });

    test('يحفظ الإعدادات كاملة (بيانات الترويسة)', () async {
      final SettingsProvider provider = SettingsProvider();
      await provider.loadSettings();

      final bool ok = await provider.updateSettings(
        provider.settings.copyWith(factoryPhone: '777000111'),
      );

      expect(ok, isTrue);
      expect(provider.settings.factoryPhone, '777000111');
      final AppSettings stored = await DatabaseHelper.instance.getAppSettings();
      expect(stored.factoryPhone, '777000111');
    });
  });

  // ---------------------------------------------------------------------------
  // RepresentativeProvider
  // ---------------------------------------------------------------------------
  group('RepresentativeProvider', () {
    test('يضيف مندوبًا ويحمّله في القائمتين', () async {
      final RepresentativeProvider provider = RepresentativeProvider();
      await provider.loadRepresentatives();
      expect(provider.allRepresentatives, isEmpty);

      final Representative? added = await provider.addRepresentative(
        name: '  محمد صالح  ',
        phone: ' 777111222 ',
        routeOrVehicle: 'خط الحوبان',
      );

      expect(added, isNotNull);
      expect(added!.id, isNotNull);
      expect(added.name, 'محمد صالح');
      expect(added.phone, '777111222');
      expect(provider.activeRepresentatives, hasLength(1));
      expect(provider.allRepresentatives, hasLength(1));
      expect(provider.allRepresentatives.single.isActive, isTrue);
    });

    test('يرفض إضافة مندوب بدون اسم', () async {
      final RepresentativeProvider provider = RepresentativeProvider();
      await provider.loadRepresentatives();

      final Representative? added = await provider.addRepresentative(
        name: '   ',
      );

      expect(added, isNull);
      expect(provider.errorMessage, isNotNull);
      expect(provider.allRepresentatives, isEmpty);
    });

    test('يحدّث بيانات المندوب', () async {
      final RepresentativeProvider provider = RepresentativeProvider();
      await provider.loadRepresentatives();
      final Representative added = (await provider.addRepresentative(
        name: 'سالم',
        phone: '777000000',
      ))!;

      final bool ok = await provider.updateRepresentative(
        added.copyWith(name: 'سالم العبسي', routeOrVehicle: 'خط صالة'),
      );

      expect(ok, isTrue);
      expect(provider.allRepresentatives.single.name, 'سالم العبسي');
      expect(provider.allRepresentatives.single.routeOrVehicle, 'خط صالة');
      expect(provider.activeRepresentatives.single.name, 'سالم العبسي');
    });

    test('يفعّل ويعطّل المندوب مع إبقائه في قائمة الإدارة', () async {
      final RepresentativeProvider provider = RepresentativeProvider();
      await provider.loadRepresentatives();
      final Representative added = (await provider.addRepresentative(
        name: 'علي',
      ))!;

      expect(
        await provider.toggleRepresentativeActive(added.id!, false),
        isTrue,
      );
      expect(provider.activeRepresentatives, isEmpty);
      expect(provider.allRepresentatives, hasLength(1));
      expect(provider.allRepresentatives.single.isActive, isFalse);

      expect(
        await provider.toggleRepresentativeActive(added.id!, true),
        isTrue,
      );
      expect(provider.activeRepresentatives, hasLength(1));
      expect(provider.activeRepresentatives.single.isActive, isTrue);
    });

    test('يحسب كشف المندوب بدقة للدفاتر والبترول', () async {
      final InventoryProvider inventory = InventoryProvider();
      await inventory.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'سالم العبسي',
      ))!;

      final InventoryItem receiptBooks =
          inventory.getItemByCode(InventoryItem.receiptBooksCode)!;
      final InventoryItem invoiceBooks =
          inventory.getItemByCode(InventoryItem.invoiceBooksCode)!;
      final InventoryItem petrol =
          inventory.getItemByCode(InventoryItem.petrolCode)!;

      // تزويد المخزن أولًا.
      await inventory.recordInbound(
        _inboundBooks(itemId: receiptBooks.id!, books: 10),
      );
      await inventory.recordInbound(
        _inboundBooks(itemId: invoiceBooks.id!, books: 5),
      );
      await inventory.recordInbound(
        _inboundPetrol(itemId: petrol.id!, cans20: 10),
      );

      // صرف: دفتران سندات، دفتر فواتير واحد، 62 لترًا بترول.
      await inventory.recordOutbound(
        _bookOutbound(
          itemId: receiptBooks.id!,
          rep: rep,
          from: 1,
          to: 100,
          order: 'AO-1',
        ),
      );
      await inventory.recordOutbound(
        _bookOutbound(
          itemId: invoiceBooks.id!,
          rep: rep,
          from: 1,
          to: 50,
          order: 'AO-2',
        ),
      );
      await inventory.recordOutbound(
        _petrolOutbound(
          itemId: petrol.id!,
          rep: rep,
          cans20: 2,
          cans15: 1,
          loose: 7,
          order: 'AO-3',
        ),
      );
      expect(inventory.errorMessage, isNull);

      final RepresentativeStatementSummary summary =
          await reps.getRepresentativeStatement(rep.id!);

      expect(summary.transactionCount, 3);
      expect(summary.isEmpty, isFalse);
      expect(summary.totalReceiptBooks, 2);
      expect(summary.totalInvoiceBooks, 1);
      expect(summary.totalBooks, 3);
      expect(summary.totalPetrolLiters, 62);
      expect(summary.totalPetrolCans20L, 2);
      expect(summary.totalPetrolCans15L, 1);
      expect(summary.totalPetrolLooseLiters, 7);
      expect(summary.hasPetrolMovement, isTrue);
    });

    test('يصفّي كشف المندوب بالفترة الزمنية', () async {
      final InventoryProvider inventory = InventoryProvider();
      await inventory.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'علي',
      ))!;
      final InventoryItem petrol =
          inventory.getItemByCode(InventoryItem.petrolCode)!;
      await inventory.recordInbound(
        _inboundPetrol(itemId: petrol.id!, cans20: 5),
      );
      await inventory.recordOutbound(
        _petrolOutbound(itemId: petrol.id!, rep: rep, cans20: 1),
      );

      final RepresentativeStatementSummary all =
          await reps.getRepresentativeStatement(rep.id!);
      expect(all.transactionCount, 1);

      final RepresentativeStatementSummary future =
          await reps.getRepresentativeStatement(
        rep.id!,
        fromDate: DateTime(2030, 1, 1),
      );
      expect(future.isEmpty, isTrue);
      expect(future.totalPetrolLiters, 0);
    });
  });

  // ---------------------------------------------------------------------------
  // InventoryProvider
  // ---------------------------------------------------------------------------
  group('InventoryProvider', () {
    test('يحمّل العناصر والأرصدة الابتدائية والتنبيهات', () async {
      final InventoryProvider provider = InventoryProvider();

      await provider.loadAll();

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.items, hasLength(3));
      expect(provider.stockSummaries, hasLength(3));

      expect(provider.receiptBooksSummary, isNotNull);
      expect(provider.receiptBooksSummary!.remainingBalance, 0);
      expect(provider.invoiceBooksSummary!.remainingBalance, 0);
      expect(provider.petrolSummary!.remainingBalance, 0);

      expect(provider.petrolDetail, isNotNull);
      expect(provider.petrolDetail!.remainingLiters, 0);
      expect(provider.recentInbound, isEmpty);
      expect(provider.recentOutbound, isEmpty);

      // كل الأرصدة صفر وهي أقل من الحدود الدنيا (5/5/100).
      expect(provider.hasLowStockAlerts, isTrue);
      expect(provider.lowStockAlerts, hasLength(3));

      expect(provider.getItemByCode(InventoryItem.petrolCode), isNotNull);
      expect(provider.getItemByCode('unknown_code'), isNull);
    });

    test('تسجيل الوارد يرفع الرصيد ويُطفئ تنبيه النقص', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;

      final int? id = await provider.recordInbound(
        _inboundBooks(itemId: item.id!, books: 10),
      );

      expect(id, isNotNull);
      expect(provider.errorMessage, isNull);
      expect(provider.receiptBooksSummary!.remainingBalance, 10);
      expect(provider.receiptBooksSummary!.isLowStock, isFalse);
      expect(
        provider.lowStockAlerts.any(
          (ItemStockSummary s) => s.itemCode == InventoryItem.receiptBooksCode,
        ),
        isFalse,
      );
      expect(provider.recentInbound, hasLength(1));
      expect(provider.recentInbound.first.bookQuantity, 10);
    });

    test('وارد البترول يحسب اللترات والدبب', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final InventoryItem petrol =
          provider.getItemByCode(InventoryItem.petrolCode)!;

      await provider.recordInbound(
        _inboundPetrol(itemId: petrol.id!, cans20: 3, cans15: 2),
      );

      expect(provider.errorMessage, isNull);
      expect(provider.petrolDetail!.totalInboundLiters, 90);
      expect(provider.petrolDetail!.inboundCans20L, 3);
      expect(provider.petrolDetail!.inboundCans15L, 2);
      expect(provider.petrolDetail!.remainingLiters, 90);
      expect(provider.petrolSummary!.remainingBalance, 90);
    });

    test('يرفض الوارد لعنصر غير موجود ويضبط رسالة الخطأ', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();

      final int? id = await provider.recordInbound(
        _inboundBooks(itemId: 9999, books: 1),
      );

      expect(id, isNull);
      expect(provider.errorMessage, isNotNull);
      expect(provider.recentInbound, isEmpty);
    });

    test('تعديل الحد الأدنى وعدد الصفحات يُحدّث التنبيهات فورًا', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;
      await provider.recordInbound(
        _inboundBooks(itemId: item.id!, books: 10),
      );
      expect(provider.receiptBooksSummary!.isLowStock, isFalse);

      expect(
        await provider.updateItemSettings(item.id!, minThreshold: 20),
        isTrue,
      );
      expect(provider.receiptBooksSummary!.isLowStock, isTrue);
      expect(provider.hasLowStockAlerts, isTrue);

      expect(
        await provider.updateItemSettings(item.id!, minThreshold: 2),
        isTrue,
      );
      expect(provider.receiptBooksSummary!.isLowStock, isFalse);

      expect(
        await provider.updateItemSettings(item.id!, sheetsPerBook: 100),
        isTrue,
      );
      expect(
        provider
            .getItemByCode(InventoryItem.receiptBooksCode)!
            .sheetsPerBook,
        100,
      );

      expect(
        await provider.updateItemSettings(item.id!, minThreshold: -1),
        isFalse,
      );
      expect(provider.errorMessage, isNotNull);
    });

    test('التحقق من نطاق دفاتر غير مكتمل يفشل برسالة عربية', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;

      final SerialValidationResult result = await provider
          .validateBookOutbound(
        itemId: item.id!,
        serialFrom: 1,
        serialTo: 51,
      );

      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('دفاتر كاملة'));
    });

    test('صرف دفاتر صالح يخفض الرصيد ويحفظ عدد الدفاتر', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'سالم',
      ))!;
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;
      await provider.recordInbound(
        _inboundBooks(itemId: item.id!, books: 10),
      );

      final int? id = await provider.recordOutbound(
        _bookOutbound(itemId: item.id!, rep: rep, from: 1, to: 100),
      );

      expect(id, isNotNull);
      expect(provider.errorMessage, isNull);
      expect(provider.receiptBooksSummary!.remainingBalance, 8);
      expect(provider.recentOutbound, hasLength(1));

      final OutboundTransaction? stored =
          await provider.getOutboundById(id!);
      expect(stored, isNotNull);
      expect(stored!.bookQuantity, 2);
      expect(stored.serialFrom, 1);
      expect(stored.serialTo, 100);
      expect(stored.itemName, item.name);
    });

    test('صرف نطاق متداخل يُرفض ويُحوَّل إلى رسالة خطأ', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'سالم',
      ))!;
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;
      await provider.recordInbound(
        _inboundBooks(itemId: item.id!, books: 10),
      );
      await provider.recordOutbound(
        _bookOutbound(
          itemId: item.id!,
          rep: rep,
          from: 1,
          to: 100,
          order: 'AO-1',
        ),
      );

      final int? second = await provider.recordOutbound(
        _bookOutbound(
          itemId: item.id!,
          rep: rep,
          from: 51,
          to: 150,
          order: 'AO-2',
        ),
      );

      expect(second, isNull);
      expect(provider.errorMessage, contains('يتداخل'));
      final List<OutboundTransaction> history =
          await provider.fetchOutboundHistory(itemId: item.id);
      expect(history, hasLength(1));
      expect(provider.receiptBooksSummary!.remainingBalance, 8);
    });

    test('صرف دفاتر أكثر من الرصيد يُرفض', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'سالم',
      ))!;
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;
      await provider.recordInbound(
        _inboundBooks(itemId: item.id!, books: 1),
      );

      final int? id = await provider.recordOutbound(
        _bookOutbound(itemId: item.id!, rep: rep, from: 1, to: 100),
      );

      expect(id, isNull);
      expect(provider.errorMessage, contains('تتجاوز'));
      expect(provider.receiptBooksSummary!.remainingBalance, 1);
    });

    test('صرف البترول المرن يحسب اللترات والدبب المتبقية', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'علي',
      ))!;
      final InventoryItem petrol =
          provider.getItemByCode(InventoryItem.petrolCode)!;
      await provider.recordInbound(
        _inboundPetrol(itemId: petrol.id!, cans20: 10),
      );

      final StockValidationResult validation = await provider
          .validatePetrolOutbound(cans20L: 2, cans15L: 1, looseLiters: 7);
      expect(validation.isValid, isTrue);
      expect(validation.requestedTotal, 62);

      final int? id = await provider.recordOutbound(
        _petrolOutbound(
          itemId: petrol.id!,
          rep: rep,
          cans20: 2,
          cans15: 1,
          loose: 7,
        ),
      );

      expect(id, isNotNull);
      expect(provider.errorMessage, isNull);
      expect(provider.petrolDetail!.totalInboundLiters, 200);
      expect(provider.petrolDetail!.totalOutboundLiters, 62);
      expect(provider.petrolDetail!.remainingLiters, 138);
      expect(provider.petrolDetail!.netCans20L, 8);
      expect(provider.petrolDetail!.outboundLooseLiters, 7);
      expect(provider.petrolSummary!.remainingBalance, 138);
    });

    test('صرف بترول أكبر من الرصيد يُرفض', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'علي',
      ))!;
      final InventoryItem petrol =
          provider.getItemByCode(InventoryItem.petrolCode)!;
      await provider.recordInbound(
        _inboundPetrol(itemId: petrol.id!, cans20: 1),
      );

      final int? id = await provider.recordOutbound(
        _petrolOutbound(
          itemId: petrol.id!,
          rep: rep,
          cans20: 1,
          loose: 1,
        ),
      );

      expect(id, isNull);
      expect(provider.errorMessage, contains('تتجاوز'));
      expect(provider.petrolDetail!.remainingLiters, 20);
      expect(provider.recentOutbound, isEmpty);
    });

    test('يصفّي سجل الوارد والمنصرف ويبحث فيه', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      final RepresentativeProvider reps = RepresentativeProvider();
      await reps.loadRepresentatives();
      final Representative rep = (await reps.addRepresentative(
        name: 'سالم',
      ))!;
      final InventoryItem item =
          provider.getItemByCode(InventoryItem.receiptBooksCode)!;
      final InventoryItem petrol =
          provider.getItemByCode(InventoryItem.petrolCode)!;

      final int? inboundId = await provider.recordInbound(
        _inboundBooks(itemId: item.id!, books: 3, notes: 'شحنة أولى'),
      );
      await provider.recordInbound(
        _inboundPetrol(itemId: petrol.id!, cans20: 2),
      );
      await provider.recordOutbound(
        _bookOutbound(
          itemId: item.id!,
          rep: rep,
          from: 1,
          to: 50,
          order: 'AO-500',
        ),
      );

      expect((await provider.fetchInboundHistory()).length, 2);
      expect(
        (await provider.fetchInboundHistory(itemId: petrol.id)).length,
        1,
      );
      expect(
        (await provider.fetchInboundHistory(searchQuery: 'أولى')).length,
        1,
      );
      expect(
        (await provider.fetchInboundHistory(fromDate: DateTime(2026, 12, 9))),
        isEmpty,
      );
      expect(
        (await provider.fetchInboundHistory(fromDate: DateTime(2026, 12, 8)))
            .length,
        2,
      );

      expect(
        (await provider.fetchOutboundHistory(representativeId: rep.id)).length,
        1,
      );
      expect(
        (await provider.fetchOutboundHistory(searchQuery: 'AO-500')).length,
        1,
      );
      expect(
        (await provider.fetchOutboundHistory(searchQuery: 'AO-999')),
        isEmpty,
      );

      final InboundTransaction? inbound =
          await provider.getInboundById(inboundId!);
      expect(inbound, isNotNull);
      expect(inbound!.notes, 'شحنة أولى');
      expect(await provider.getInboundById(9999), isNull);
      expect(await provider.getOutboundById(9999), isNull);
    });

    test('clearError يمسح رسالة الخطأ', () async {
      final InventoryProvider provider = InventoryProvider();
      await provider.loadAll();
      await provider.recordInbound(_inboundBooks(itemId: 9999, books: 1));
      expect(provider.errorMessage, isNotNull);

      provider.clearError();

      expect(provider.errorMessage, isNull);
    });
  });
}

// -----------------------------------------------------------------------------
// دوال مساعدة للاختبار — Test factories
// -----------------------------------------------------------------------------

/// تاريخ ثابت داخل يوم 2026-12-08 لتصفية السجلات.
DateTime get _testDate => DateTime(2026, 12, 8, 9, 30);

InboundTransaction _inboundBooks({
  required int itemId,
  int books = 0,
  String? notes,
}) {
  return InboundTransaction(
    itemId: itemId,
    bookQuantity: books,
    deliveredBy: 'الإدارة',
    receivedBy: 'أمين المخزن',
    notes: notes,
    transactionDate: _testDate,
    dayName: DateFormatter.dayName(_testDate),
    createdAt: _testDate,
  );
}

InboundTransaction _inboundPetrol({
  required int itemId,
  int cans20 = 0,
  int cans15 = 0,
}) {
  return InboundTransaction(
    itemId: itemId,
    cans20L: cans20,
    cans15L: cans15,
    deliveredBy: 'الإدارة',
    receivedBy: 'أمين المخزن',
    transactionDate: _testDate,
    dayName: DateFormatter.dayName(_testDate),
    createdAt: _testDate,
  );
}

OutboundTransaction _bookOutbound({
  required int itemId,
  required Representative rep,
  required int from,
  required int to,
  String order = 'AO-100',
}) {
  final DateTime date = DateTime(2026, 12, 8, 10, 15);
  return OutboundTransaction(
    itemId: itemId,
    representativeId: rep.id!,
    representativeNameSnapshot: rep.name,
    adminOrderNumber: order,
    serialFrom: from,
    serialTo: to,
    deliveredBy: 'أمين المخزن',
    transactionDate: date,
    dayName: DateFormatter.dayName(date),
    createdAt: date,
  );
}

OutboundTransaction _petrolOutbound({
  required int itemId,
  required Representative rep,
  int cans20 = 0,
  int cans15 = 0,
  double loose = 0,
  String order = 'AO-200',
}) {
  final DateTime date = DateTime(2026, 12, 8, 11, 0);
  return OutboundTransaction(
    itemId: itemId,
    representativeId: rep.id!,
    representativeNameSnapshot: rep.name,
    adminOrderNumber: order,
    cans20L: cans20,
    cans15L: cans15,
    looseLiters: loose,
    deliveredBy: 'أمين المخزن',
    transactionDate: date,
    dayName: DateFormatter.dayName(date),
    createdAt: date,
  );
}
