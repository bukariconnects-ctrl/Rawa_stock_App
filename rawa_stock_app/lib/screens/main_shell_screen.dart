import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/coming_soon_placeholder.dart';
import 'dashboard_screen.dart';
import 'representatives_screen.dart';
import 'settings_screen.dart';

/// الهيكل الرئيسي للتطبيق (main shell with Material 3 NavigationBar).
///
/// يحتفظ بحالة التبويبات عبر [IndexedStack] حتى لا تُعاد بناء الشاشات عند
/// التنقل، ويضع شريط التطبيق مرة واحدة أعلى المحتوى.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _index;

  static const List<String> _titles = <String>[
    AppStrings.home,
    AppStrings.movementLog,
    AppStrings.representatives,
    AppStrings.settings,
  ];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, _titles.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final String keeperName =
        context.watch<SettingsProvider>().warehouseKeeperName;

    return Scaffold(
      appBar: _index == 0
          ? RawaaAppBar(
              title: AppStrings.appName,
              subtitle: '${AppStrings.keeperLabel}: $keeperName',
              showLogo: true,
            )
          : AppBar(title: Text(_titles[_index])),
      body: IndexedStack(
        index: _index,
        children: const <Widget>[
          DashboardScreen(embedded: true),
          MovementLogPlaceholderScreen(embedded: true),
          RepresentativesScreen(embedded: true),
          SettingsScreen(embedded: true),
        ],
      ),
      floatingActionButton: _index == 2
          ? FloatingActionButton.extended(
              onPressed: () => RepresentativesScreen.showAddDialog(context),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text(AppStrings.addRepresentative),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int index) {
          setState(() => _index = index);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: AppStrings.home,
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: AppStrings.movementLog,
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: AppStrings.representatives,
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: AppStrings.settings,
          ),
        ],
      ),
    );
  }
}

/// سجل الحركات الشامل — قيد التجهيز في المرحلة 7.
class MovementLogPlaceholderScreen extends StatelessWidget {
  const MovementLogPlaceholderScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final InventoryProvider inventory = context.watch<InventoryProvider>();

    final Widget body = ComingSoonPlaceholder(
      icon: Icons.history,
      title: 'سجل الحركات الشامل',
      message: 'قيد التجهيز في المرحلة 7 (سجل تدقيق بالبحث والتصفية).',
      details: <String>[
        'حركات الوارد المحمّلة: ${inventory.recentInbound.length}',
        'حركات المنصرف المحمّلة: ${inventory.recentOutbound.length}',
      ],
    );

    if (embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.movementLog)),
      body: body,
    );
  }
}
