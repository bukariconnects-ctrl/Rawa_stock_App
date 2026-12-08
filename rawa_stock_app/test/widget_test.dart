// اختبار دخاني بسيط للمرحلة الأولى (Phase 1 smoke test).
//
// يتحقق من إقلاع التطبيق وعرض عنوان لوحة التهيئة بالعربية.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/main.dart';

void main() {
  testWidgets('يعرض التطبيق عنوان لوحة التهيئة', (WidgetTester tester) async {
    await tester.pumpWidget(const RawaaWarehouseApp());
    await tester.pump();

    expect(find.text(AppStrings.appTitle), findsWidgets);
    expect(find.text(AppStrings.phase1Ready), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(Scaffold).first)),
      TextDirection.rtl,
    );
  });
}
