// اختبار دخاني: إقلاع التطبيق على الهيكل الرئيسي (المرحلة 4).
//
// يتحقق من بناء [MainShellScreen] وشريط التنقل بالعربية RTL، مع مزوّدين
// يعملون على قاعدة بيانات في الذاكرة (بدون لمس القرص).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/database/database_helper.dart';
import 'package:rawa_stock_app/main.dart';
import 'package:rawa_stock_app/providers/inventory_provider.dart';
import 'package:rawa_stock_app/providers/representative_provider.dart';
import 'package:rawa_stock_app/providers/settings_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SettingsProvider settingsProvider;
  late RepresentativeProvider representativeProvider;
  late InventoryProvider inventoryProvider;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    await DatabaseHelper.configureForTesting(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );

    // تحميل المزوّدين قبل البناء حتى لا تبقى أي Futures معلّقة بعد الاختبار.
    settingsProvider = SettingsProvider();
    representativeProvider = RepresentativeProvider();
    inventoryProvider = InventoryProvider();
    await settingsProvider.loadSettings();
    await representativeProvider.loadRepresentatives();
    await inventoryProvider.loadAll();
  });

  tearDown(() async {
    await DatabaseHelper.resetConfiguration();
  });

  testWidgets('يعرض التطبيق الهيكل الرئيسي بالعربية RTL',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RawaaWarehouseApp(
        settingsProvider: settingsProvider,
        representativeProvider: representativeProvider,
        inventoryProvider: inventoryProvider,
      ),
    );
    await tester.pump();

    expect(find.text(AppStrings.appName), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(NavigationBar))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
}
