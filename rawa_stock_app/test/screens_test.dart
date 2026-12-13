// اختبارات واجهات المرحلة 4 (Phase 4 widget tests).
//
// تغطي: لوحة التحكم (3 بطاقات أرصدة + تنبيه الرصيد المنخفض)، التنقل بين
// التبويبات، إضافة مندوب عبر النافذة وتحديث القائمة، وحفظ اسم أمين المخزن
// من شاشة الإعدادات.
//
// ملاحظة: خطوات الحفظ تستخدم مزوّدات في الذاكرة (in-memory doubles) لأن
// عمليات sqflite لا تكتمل داخل ساعة اختبار الويدجت الوهمية؛ أما الحفظ الحقيقي
// في قاعدة البيانات فمُغطّى في `database_test.dart` و`providers_test.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/core/theme/app_theme.dart';
import 'package:rawa_stock_app/database/database_helper.dart';
import 'package:rawa_stock_app/main.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/models/representative_statement_summary.dart';
import 'package:rawa_stock_app/screens/representative_statement_screen.dart';
import 'package:rawa_stock_app/providers/inventory_provider.dart';
import 'package:rawa_stock_app/providers/representative_provider.dart';
import 'package:rawa_stock_app/providers/settings_provider.dart';
import 'package:rawa_stock_app/widgets/stock_balance_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// مزوّد مناديب في الذاكرة لاختبار الواجهة بدون قاعدة بيانات.
class _MemoryRepresentativeProvider extends RepresentativeProvider {
  final List<Representative> _items = <Representative>[];

  @override
  List<Representative> get allRepresentatives =>
      List<Representative>.unmodifiable(_items);

  @override
  List<Representative> get activeRepresentatives =>
      List<Representative>.unmodifiable(
        _items.where((Representative representative) => representative.isActive),
      );

  @override
  Future<Representative?> addRepresentative({
    required String name,
    String? phone,
    String? routeOrVehicle,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final Representative created = Representative(
      id: _items.length + 1,
      name: trimmed,
      phone: phone,
      routeOrVehicle: routeOrVehicle,
      createdAt: DateTime.now(),
    );
    _items.add(created);
    notifyListeners();
    return created;
  }

  @override
  Future<RepresentativeStatementSummary> getRepresentativeStatement(
    int representativeId, {
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    return const RepresentativeStatementSummary();
  }
}

/// مزوّد إعدادات في الذاكرة لاختبار الواجهة بدون قاعدة بيانات.
class _MemorySettingsProvider extends SettingsProvider {
  AppSettings _memorySettings = AppSettings.defaults();

  @override
  AppSettings get settings => _memorySettings;

  @override
  String get warehouseKeeperName => _memorySettings.warehouseKeeperName;

  @override
  bool get hasDefaultSignature =>
      _memorySettings.defaultKeeperSignature?.isNotEmpty ?? false;

  @override
  Future<bool> updateKeeperName(String name) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    _memorySettings = _memorySettings.copyWith(
      warehouseKeeperName: trimmed,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    return true;
  }
}

void main() {
  late InventoryProvider inventoryProvider;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    await DatabaseHelper.configureForTesting(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    inventoryProvider = InventoryProvider();
    await inventoryProvider.loadAll();
  });

  tearDown(() async {
    await DatabaseHelper.resetConfiguration();
  });

  /// يضبط مقاس شاشة واقعيًا ويبني التطبيق بالمزوّدات المعطاة.
  Future<void> pumpApp(
    WidgetTester tester, {
    required SettingsProvider settings,
    required RepresentativeProvider representatives,
    Size size = const Size(420, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RawaaWarehouseApp(
        settingsProvider: settings,
        representativeProvider: representatives,
        inventoryProvider: inventoryProvider,
      ),
    );
    await tester.pump();
  }

  Finder navItem(String label) {
    return find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
  }

  testWidgets('لوحة التحكم تعرض الأرصدة الثلاثة وتنبيه الرصيد المنخفض',
      (WidgetTester tester) async {
    await pumpApp(
      tester,
      settings: _MemorySettingsProvider(),
      representatives: _MemoryRepresentativeProvider(),
    );

    expect(find.byType(StockBalanceCard), findsNWidgets(3));
    expect(find.text(AppStrings.receiptBooks), findsWidgets);
    expect(find.text(AppStrings.creditInvoiceBooks), findsWidgets);
    expect(find.text(AppStrings.petrol), findsWidgets);
    expect(find.text(AppStrings.lowStockAlerts), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(NavigationBar))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('التنقل إلى المناديب وإضافة مندوب جديد يحدّث القائمة',
      (WidgetTester tester) async {
    final _MemoryRepresentativeProvider representatives =
        _MemoryRepresentativeProvider();

    await pumpApp(
      tester,
      settings: _MemorySettingsProvider(),
      representatives: representatives,
      size: const Size(420, 1000),
    );

    await tester.tap(navItem(AppStrings.representatives));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.addRepresentative), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    // الاسم مطلوب: الحفظ بدون اسم لا يغلق النافذة.
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(AppStrings.save),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.nameRequired), findsOneWidget);
    expect(representatives.allRepresentatives, isEmpty);

    await tester.enterText(
      find.byKey(const Key('representative-name-field')),
      'مندوب اختبار',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(AppStrings.save),
      ),
    );
    await tester.pumpAndSettle();

    expect(representatives.allRepresentatives.length, 1);
    expect(representatives.allRepresentatives.first.name, 'مندوب اختبار');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('مندوب اختبار'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('كشف المندوب يعرض شرائح تصفية الأصناف في RTL',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final Representative representative = Representative(
      id: 1,
      name: 'مندوب الفلترة',
      createdAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: <ChangeNotifierProvider<ChangeNotifier>>[
          ChangeNotifierProvider<InventoryProvider>.value(
            value: inventoryProvider,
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
          home: RepresentativeStatementScreen(
            representative: representative,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('statement-item-all')), findsOneWidget);
    expect(find.byKey(const Key('statement-item-petrol')), findsOneWidget);
    expect(find.text(AppStrings.allItemsOption), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الإعدادات تعرض قسم النسخ الاحتياطي والاستعادة',
      (WidgetTester tester) async {
    await pumpApp(
      tester,
      settings: _MemorySettingsProvider(),
      representatives: _MemoryRepresentativeProvider(),
      size: const Size(420, 3000),
    );

    await tester.tap(navItem(AppStrings.settings));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.backupSection), findsOneWidget);
    expect(find.byKey(const Key('backup-share-button')), findsOneWidget);
    expect(find.byKey(const Key('backup-save-button')), findsOneWidget);
    expect(find.byKey(const Key('backup-restore-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الإعدادات تعرض وتحفظ اسم أمين المخزن',
      (WidgetTester tester) async {
    final _MemorySettingsProvider settings = _MemorySettingsProvider();

    await pumpApp(
      tester,
      settings: settings,
      representatives: _MemoryRepresentativeProvider(),
      size: const Size(420, 1000),
    );

    await tester.tap(navItem(AppStrings.settings));
    await tester.pumpAndSettle();

    // الحقل معبّأ من المزوّد.
    final TextField keeperField = tester.widget<TextField>(
      find.byKey(const Key('keeper-name-field')),
    );
    expect(keeperField.controller?.text, AppStrings.warehouseKeeper);

    await tester.enterText(
      find.byKey(const Key('keeper-name-field')),
      'أحمد علي',
    );
    await tester.tap(find.text(AppStrings.saveName));
    await tester.pumpAndSettle();

    expect(settings.warehouseKeeperName, 'أحمد علي');
    expect(find.text('أحمد علي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
