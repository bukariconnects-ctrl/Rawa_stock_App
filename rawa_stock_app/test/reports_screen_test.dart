// اختبارات واجهة مركز التقارير (Phase 6 reports hub widget tests).
//
// تغطي: ظهور أقسام التقارير الثلاثة، افتقار الشاشة لأي تجاوز تخطيط (overflow)
// على عرض هاتف ضيق، وتبديل «فترة مخصصة» في قسم التقرير الشهري.
//
// ملاحظة: أزرار المعاينة لا تُضغط هنا لأنها تفتح شاشة PDF وتولّد ملفًا
// حقيقيًا؛ توليد الملفات مُغطّى في `pdf_service_test.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/core/theme/app_theme.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/providers/inventory_provider.dart';
import 'package:rawa_stock_app/providers/representative_provider.dart';
import 'package:rawa_stock_app/providers/settings_provider.dart';
import 'package:rawa_stock_app/screens/reports_screen.dart';

/// مزوّد مخزن في الذاكرة بالعناصر الثلاثة فقط (بدون قاعدة بيانات).
class _MemoryInventoryProvider extends InventoryProvider {
  @override
  List<InventoryItem> get items => const <InventoryItem>[
        InventoryItem(
          id: 1,
          code: InventoryItem.receiptBooksCode,
          name: AppStrings.receiptBooks,
          unit: AppStrings.bookUnit,
        ),
        InventoryItem(
          id: 2,
          code: InventoryItem.invoiceBooksCode,
          name: AppStrings.creditInvoiceBooks,
          unit: AppStrings.bookUnit,
        ),
        InventoryItem(
          id: 3,
          code: InventoryItem.petrolCode,
          name: AppStrings.petrol,
          unit: AppStrings.literUnit,
        ),
      ];
}

/// مزوّد إعدادات في الذاكرة.
class _MemorySettingsProvider extends SettingsProvider {
  final AppSettings _memorySettings = AppSettings.defaults();

  @override
  AppSettings get settings => _memorySettings;
}

/// مزوّد مناديب في الذاكرة بدون أي وصول لقاعدة البيانات.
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

  @override
  Future<void> loadRepresentatives() async {}
}

Representative _representative(int id, String name) {
  return Representative(id: id, name: name, createdAt: DateTime(2026, 1, 1));
}

void main() {
  Future<void> pumpReports(
    WidgetTester tester, {
    List<Representative> representatives = const <Representative>[],
    Size size = const Size(400, 1800),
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
          ChangeNotifierProvider<SettingsProvider>.value(
            value: _MemorySettingsProvider(),
          ),
          ChangeNotifierProvider<RepresentativeProvider>.value(
            value: _MemoryRepresentativeProvider(representatives),
          ),
        ],
        // التطبيق يفرض RTL في جذره عبر `builder`؛ الاختبار يحاكي ذلك.
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const ReportsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('مركز التقارير يعرض الأقسام الثلاثة باتجاه RTL',
      (WidgetTester tester) async {
    await pumpReports(
      tester,
      representatives: <Representative>[_representative(1, 'مندوب أول')],
    );

    expect(find.text(AppStrings.dailyReportSection), findsOneWidget);
    expect(find.text(AppStrings.monthlyReportSection), findsOneWidget);
    expect(find.text(AppStrings.statementReportSection), findsOneWidget);

    expect(find.byKey(const Key('daily-report-button')), findsOneWidget);
    expect(find.byKey(const Key('period-report-button')), findsOneWidget);
    expect(find.byKey(const Key('statement-report-button')), findsOneWidget);

    expect(
      Directionality.of(tester.element(find.byType(ReportsScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('قسم كشف المندوب يعرض رسالة عند غياب المناديب',
      (WidgetTester tester) async {
    await pumpReports(tester);

    expect(find.text(AppStrings.noRepresentativesAvailable), findsOneWidget);
    expect(find.byKey(const Key('statement-representative')), findsNothing);

    final FilledButton statementButton = tester.widget<FilledButton>(
      find.byKey(const Key('statement-report-button')),
    );
    expect(statementButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تبديل «فترة مخصصة» يظهر منتقي الفترة',
      (WidgetTester tester) async {
    await pumpReports(tester);

    expect(find.byKey(const Key('report-custom-period')), findsNothing);

    await tester.tap(find.byKey(const Key('report-custom-range')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('report-custom-period')), findsOneWidget);
    expect(find.text(AppStrings.choosePeriod), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('أقسام التقارير تعرض فلتر الصنف (جميع الأصناف + 3 أصناف)',
      (WidgetTester tester) async {
    await pumpReports(
      tester,
      representatives: <Representative>[_representative(1, 'مندوب أول')],
      size: const Size(360, 3200),
    );

    expect(find.byKey(const Key('daily-report-item')), findsOneWidget);
    expect(find.byKey(const Key('period-report-item')), findsOneWidget);
    expect(find.byKey(const Key('statement-report-item')), findsOneWidget);
    expect(find.text(AppStrings.allItemsOption), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('لا يوجد تجاوز تخطيط على عرض 360 بكسل',
      (WidgetTester tester) async {
    await pumpReports(
      tester,
      representatives: <Representative>[_representative(1, 'مندوب أول')],
      size: const Size(360, 2000),
    );

    expect(tester.takeException(), isNull);
  });
}
