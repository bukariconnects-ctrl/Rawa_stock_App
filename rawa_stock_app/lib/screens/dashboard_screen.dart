import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/factory_info.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/inbound_transaction_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/stock_summary_model.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/stock_balance_card.dart';
import '../widgets/transaction_details_sheet.dart';
import 'inbound_form_screen.dart';
import 'outbound_form_screen.dart';
import 'representatives_screen.dart';
import 'reports_screen.dart';

/// لوحة التحكم (dashboard screen).
///
/// تعرض أرصدة العناصر الثلاثة، تنبيه الأرصدة المنخفضة، إجراءات سريعة،
/// وآخر الحركات. القراءة فقط من المزوّدات؛ لا منطق قاعدة بيانات هنا.
///
/// عند استخدامها داخل [MainShellScreen] تُمرَّر `embedded: true` فلا تبني
/// شريط تطبيق خاصًا (الشريط يملكه الهيكل).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// هل نعرض آخر الوارد (true) أم آخر المنصرف (false)؟
  bool _showInbound = true;

  /// عدد الحركات المعروضة في لوحة التحكم.
  static const int _recentPreviewCount = 5;

  Future<void> _refresh() async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    final SettingsProvider settings = context.read<SettingsProvider>();
    await inventory.loadAll();
    await settings.loadSettings();
  }

  @override
  Widget build(BuildContext context) {
    final InventoryProvider inventory = context.watch<InventoryProvider>();
    final String keeperName =
        context.watch<SettingsProvider>().warehouseKeeperName;

    final bool firstLoad =
        inventory.isLoading && inventory.stockSummaries.isEmpty;

    final Widget body = RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 28),
        children: <Widget>[
          if (firstLoad)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...<Widget>[
            if (inventory.errorMessage != null)
              _MessageBanner(
                message: inventory.errorMessage!,
                icon: Icons.error_outline,
                color: AppColors.error,
              ),
            if (inventory.hasLowStockAlerts)
              _LowStockBanner(alerts: inventory.lowStockAlerts),
            const _SectionTitle(AppStrings.liveBalances),
            ..._balanceCards(inventory),
            const _SectionTitle(AppStrings.quickActions),
            _QuickActions(
              onInbound: () => _openForm(const InboundFormScreen()),
              onOutbound: () => _openForm(const OutboundFormScreen()),
              onRepresentatives: _openRepresentatives,
              onReports: _openReports,
            ),
            const _SectionTitle(AppStrings.latestMovements),
            _recentSection(inventory),
          ],
        ],
      ),
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: RawaaAppBar(
        title: AppStrings.appName,
        subtitle: '${AppStrings.keeperLabel}: $keeperName',
        showLogo: true,
      ),
      body: body,
    );
  }

  void _openRepresentatives() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RepresentativesScreen(),
      ),
    );
  }

  /// يفتح مركز التقارير (المرحلة 6).
  void _openReports() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ReportsScreen(),
      ),
    );
  }

  /// يفتح نموذج تسجيل وارد أو منصرف.
  void _openForm(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  /// بطاقات أرصدة العناصر الثلاثة (بترتيب ثابت).
  List<Widget> _balanceCards(InventoryProvider inventory) {
    final List<Widget> cards = <Widget>[];

    final ItemStockSummary? receiptBooks = inventory.receiptBooksSummary;
    if (receiptBooks != null) {
      cards.add(
        StockBalanceCard(
          summary: receiptBooks,
          icon: Icons.receipt_long_outlined,
        ),
      );
    }

    final ItemStockSummary? invoiceBooks = inventory.invoiceBooksSummary;
    if (invoiceBooks != null) {
      cards.add(
        StockBalanceCard(
          summary: invoiceBooks,
          icon: Icons.request_quote_outlined,
        ),
      );
    }

    final ItemStockSummary? petrol = inventory.petrolSummary;
    if (petrol != null) {
      cards.add(
        StockBalanceCard(
          summary: petrol,
          icon: Icons.local_gas_station_outlined,
          breakdown: _petrolBreakdown(inventory.petrolDetail),
        ),
      );
    }

    return cards;
  }

  /// تفصيل البترول: صافي الدبب واللترات المباشرة المصروفة.
  List<StockBreakdownEntry> _petrolBreakdown(PetrolStockDetail? detail) {
    if (detail == null) {
      return const <StockBreakdownEntry>[];
    }
    return <StockBreakdownEntry>[
      StockBreakdownEntry(
        label: AppStrings.netCans20L,
        value: NumberFormatter.count(detail.netCans20L),
      ),
      StockBreakdownEntry(
        label: AppStrings.netCans15L,
        value: NumberFormatter.count(detail.netCans15L),
      ),
      StockBreakdownEntry(
        label: AppStrings.looseLiters,
        value: NumberFormatter.quantity(detail.outboundLooseLiters),
      ),
    ];
  }

  /// قسم آخر الحركات مع تبديل بين الوارد والمنصرف.
  Widget _recentSection(InventoryProvider inventory) {
    final List<InboundTransaction> inbound = inventory.recentInbound;
    final List<OutboundTransaction> outbound = inventory.recentOutbound;

    final bool hasInbound = inbound.isNotEmpty;
    final bool hasOutbound = outbound.isNotEmpty;
    final bool isEmpty = _showInbound ? !hasInbound : !hasOutbound;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<bool>>[
              ButtonSegment<bool>(
                value: true,
                label: Text(AppStrings.latestInbound),
              ),
              ButtonSegment<bool>(
                value: false,
                label: Text(AppStrings.latestOutbound),
              ),
            ],
            selected: <bool>{_showInbound},
            onSelectionChanged: (Set<bool> selection) {
              setState(() => _showInbound = selection.first);
            },
          ),
        ),
        const SizedBox(height: 8),
        if (isEmpty)
          const _EmptyState(
            icon: Icons.inbox_outlined,
            message: AppStrings.noMovements,
          )
        else if (_showInbound)
          ...inbound.take(_recentPreviewCount).map(
                (InboundTransaction t) => _InboundTile(
                  transaction: t,
                  onTap: () => showInboundDetailsSheet(context, t),
                ),
              )
        else
          ...outbound.take(_recentPreviewCount).map(
                (OutboundTransaction t) => _OutboundTile(
                  transaction: t,
                  onTap: () => showOutboundDetailsSheet(context, t),
                ),
              ),
      ],
    );
  }
}

/// شريط علوي موحّد للشاشات المستقلة (شعار + عنوان + سطر فرعي).
class RawaaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RawaaAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showLogo = false,
  });

  final String title;
  final String? subtitle;
  final bool showLogo;

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 76,
      centerTitle: false,
      title: Row(
        children: <Widget>[
          if (showLogo) ...<Widget>[
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Image.asset(
                FactoryInfo.logoAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.water_drop,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FactoryInfo.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FactoryInfo.fontFamily,
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// عنوان قسم داخل الصفحات.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// بطاقة تنبيه عامة (خطأ أو معلومة).
class _MessageBanner extends StatelessWidget {
  const _MessageBanner({
    required this.message,
    required this.icon,
    required this.color,
  });

  final String message;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// تنبيه الأرصدة المنخفضة (أحمر) مع تفصيل كل عنصر.
class _LowStockBanner extends StatelessWidget {
  const _LowStockBanner({required this.alerts});

  final List<ItemStockSummary> alerts;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.error,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.lowStockAlerts,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final ItemStockSummary alert in alerts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Text(
                      alert.itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: Text(
                      '${NumberFormatter.quantity(alert.remainingBalance)} '
                      '${alert.unit} • ${AppStrings.minimumThreshold} '
                      '${NumberFormatter.quantity(alert.minStockThreshold)}',
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// شبكة الإجراءات السريعة (تسجيل وارد/صرف، المناديب، التقارير).
class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onInbound,
    required this.onOutbound,
    required this.onRepresentatives,
    required this.onReports,
  });

  final VoidCallback onInbound;
  final VoidCallback onOutbound;
  final VoidCallback onRepresentatives;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    final List<_QuickActionData> actions = <_QuickActionData>[
      _QuickActionData(
        label: AppStrings.registerInbound,
        icon: Icons.add_box_outlined,
        onTap: onInbound,
      ),
      _QuickActionData(
        label: AppStrings.registerOutbound,
        icon: Icons.remove_circle_outline,
        onTap: onOutbound,
      ),
      _QuickActionData(
        label: AppStrings.representatives,
        icon: Icons.groups_outlined,
        onTap: onRepresentatives,
      ),
      _QuickActionData(
        label: AppStrings.reports,
        icon: Icons.picture_as_pdf_outlined,
        onTap: onReports,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 560;
        return GridView.count(
          crossAxisCount: wide ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: wide ? 1.7 : 2.1,
          children: actions
              .map((_QuickActionData action) => _QuickActionTile(data: action))
              .toList(),
        );
      },
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.data});

  final _QuickActionData data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(data.icon, size: 24, color: AppColors.primary),
              const SizedBox(height: 4),
              Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// حالة فارغة لسجل الحركات.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 36, color: AppColors.textSecondary),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// سطر حركة وارد.
class _InboundTile extends StatelessWidget {
  const _InboundTile({required this.transaction, required this.onTap});

  final InboundTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isPetrol = transaction.itemCode == 'petrol';
    final String quantity = isPetrol
        ? NumberFormatter.liters(transaction.totalLiters)
        : NumberFormatter.books(transaction.bookQuantity);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.success.withValues(alpha: 0.12),
          child: const Icon(
            Icons.arrow_downward,
            color: AppColors.success,
            size: 20,
          ),
        ),
        title: Text(
          transaction.itemName ?? '—',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${DateFormatter.formatDateTime(transaction.transactionDate)}\n'
          '${AppStrings.inbound} من: ${transaction.deliveredBy}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5),
        ),
        isThreeLine: true,
          trailing: Text(
            quantity,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.success,
            ),
          ),
        ),
      ),
    );
  }
}

/// سطر حركة منصرف.
class _OutboundTile extends StatelessWidget {
  const _OutboundTile({required this.transaction, required this.onTap});

  final OutboundTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isPetrol = transaction.itemCode == 'petrol';
    final String quantity = isPetrol
        ? NumberFormatter.liters(transaction.totalLiters)
        : NumberFormatter.books(transaction.bookQuantity);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.warning.withValues(alpha: 0.12),
          child: const Icon(
            Icons.arrow_upward,
            color: AppColors.warning,
            size: 20,
          ),
        ),
        title: Text(
          transaction.representativeNameSnapshot,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${transaction.itemName ?? ''} • '
          '${AppStrings.adminOrderNumber} '
          '${transaction.adminOrderNumber}\n'
          '${DateFormatter.formatDateTime(transaction.transactionDate)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5),
        ),
          isThreeLine: true,
          trailing: Text(
            quantity,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.warning,
            ),
          ),
        ),
      ),
    );
  }
}
