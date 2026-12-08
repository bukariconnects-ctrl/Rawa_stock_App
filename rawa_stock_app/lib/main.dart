import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'screens/initial_setup_screen.dart';

/// نقطة تشغيل التطبيق (application entry point).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RawaaWarehouseApp());
}

/// الجذر الرئيسي لتطبيق مخزن مصنع رواء.
///
/// يضبط:
/// - اللغة العربية (`ar`) كلغة وحيدة.
/// - الاتجاه من اليمين إلى اليسار (RTL) لكل الشاشات.
/// - ثيم Material 3 الخاص بهوية مياه رواء.
class RawaaWarehouseApp extends StatelessWidget {
  const RawaaWarehouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // فرض الاتجاه RTL حتى لو كان جهاز المستخدم بإعدادات لغة أخرى.
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const InitialSetupScreen(),
    );
  }
}
