import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'providers/inventory_provider.dart';
import 'providers/representative_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/initial_setup_screen.dart';

/// نقطة تشغيل التطبيق (application entry point).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RawaaWarehouseApp());
}

/// الجذر الرئيسي لتطبيق مخزن مصنع رواء.
///
/// يضبط:
/// - المزوّدين الثلاثة (الإعدادات، المناديب، المخزن) عبر [MultiProvider]
///   مع تحميل بياناتهم الأولية عند الإقلاع.
/// - اللغة العربية (`ar`) كلغة وحيدة.
/// - الاتجاه من اليمين إلى اليسار (RTL) لكل الشاشات.
/// - ثيم Material 3 الخاص بهوية مياه رواء.
///
/// المزوّدات الاختيارية في المُنشئ تُستخدم للاختبار (DatabaseHelper مضبوط
/// لقاعدة في الذاكرة)؛ وفي التطبيق الفعلي تُنشأ افتراضيًا.
class RawaaWarehouseApp extends StatelessWidget {
  const RawaaWarehouseApp({
    super.key,
    this.settingsProvider,
    this.representativeProvider,
    this.inventoryProvider,
  });

  final SettingsProvider? settingsProvider;
  final RepresentativeProvider? representativeProvider;
  final InventoryProvider? inventoryProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) =>
              settingsProvider ?? (SettingsProvider()..loadSettings()),
        ),
        ChangeNotifierProvider<RepresentativeProvider>(
          create: (_) =>
              representativeProvider ??
              (RepresentativeProvider()..loadRepresentatives()),
        ),
        ChangeNotifierProvider<InventoryProvider>(
          create: (_) => inventoryProvider ?? (InventoryProvider()..loadAll()),
        ),
      ],
      child: MaterialApp(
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
        // شاشة المرحلة الأولى مؤقتًا؛ تُستبدل بلوحة التحكم في المرحلة 4.
        home: const InitialSetupScreen(),
      ),
    );
  }
}
