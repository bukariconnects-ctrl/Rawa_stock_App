import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/number_formatter.dart';
import '../models/stock_summary_model.dart';

/// سطر تفصيلي إضافي داخل بطاقة الرصيد (مثال: دبب 20/15 للبترول).
class StockBreakdownEntry {
  const StockBreakdownEntry({required this.label, required this.value});

  final String label;
  final String value;
}

/// بطاقة رصيد عنصر واحد (Material 3 stock balance card).
///
/// تعرض اسم العنصر، أيقونته، الرصيد المتبقي بشكل بارز، وملخّصًا مصغّرًا
/// للوارد والمنصرف. عند وصول الرصيد إلى الحد الأدنى يظهر إطار وشارة حمراء.
/// يمكن تمرير [breakdown] لعرض تفصيل إضافي (البترول: الدبب واللترات).
class StockBalanceCard extends StatelessWidget {
  const StockBalanceCard({
    super.key,
    required this.summary,
    this.icon = Icons.inventory_2_outlined,
    this.breakdown = const <StockBreakdownEntry>[],
  });

  final ItemStockSummary summary;
  final IconData icon;
  final List<StockBreakdownEntry> breakdown;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isLowStock = summary.isLowStock;
    final Color accent = isLowStock ? AppColors.error : AppColors.primary;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isLowStock ? AppColors.error : AppColors.border,
          width: isLowStock ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        summary.itemName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isLowStock) ...<Widget>[
                        const SizedBox(height: 6),
                        const _LowStockBadge(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      NumberFormatter.quantity(summary.remainingBalance),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    summary.unit,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _MiniStat(
                    label: AppStrings.inbound,
                    value:
                        '${NumberFormatter.quantity(summary.totalInbound)} '
                        '${summary.unit}',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStat(
                    label: AppStrings.outbound,
                    value:
                        '${NumberFormatter.quantity(summary.totalOutbound)} '
                        '${summary.unit}',
                  ),
                ),
              ],
            ),
            if (breakdown.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: breakdown
                    .map((StockBreakdownEntry entry) =>
                        _BreakdownChip(entry: entry))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// شارة «رصيد منخفض» مع الحد الأدنى المضبوط.
class _LowStockBadge extends StatelessWidget {
  const _LowStockBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            size: 14,
            color: AppColors.error,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              AppStrings.lowStock,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// خلية مصغّرة لوارد/منصرف.
class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// شريحة تفصيل صغيرة (دبب/لترات).
class _BreakdownChip extends StatelessWidget {
  const _BreakdownChip({required this.entry});

  final StockBreakdownEntry entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            entry.label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            entry.value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
