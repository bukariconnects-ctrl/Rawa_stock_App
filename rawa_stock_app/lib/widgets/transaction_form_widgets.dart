import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/item_model.dart';
import '../models/stock_summary_model.dart';

/// بطاقة قسم موحّدة داخل نماذج الوارد والمنصرف (عنوان + محتوى).
class FormSectionCard extends StatelessWidget {
  const FormSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
  });

  final String title;
  final Widget child;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// بطاقة التاريخ والوقت واليوم (للقراءة فقط، تُلتقط عند فتح السند).
class TimestampCard extends StatelessWidget {
  const TimestampCard({super.key, required this.moment});

  final DateTime moment;

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: AppStrings.transactionTime,
      icon: Icons.schedule_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _TimestampCell(
                  label: AppStrings.dateLabel,
                  value: DateFormatter.formatDate(moment),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TimestampCell(
                  label: AppStrings.timeLabel,
                  value: DateFormatter.formatTime(moment),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TimestampCell(
                  label: AppStrings.dayLabel,
                  value: DateFormatter.dayName(moment),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            AppStrings.autoCapturedNote,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimestampCell extends StatelessWidget {
  const _TimestampCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// محدّد الصنف الثلاثي مع رصيد كل صنف.
class ItemSelectorCard extends StatelessWidget {
  const ItemSelectorCard({
    super.key,
    required this.items,
    required this.summaries,
    required this.selectedCode,
    required this.onChanged,
    this.balanceLabel = AppStrings.currentBalance,
    this.iconFor = defaultItemIcon,
  });

  final List<InventoryItem> items;
  final List<ItemStockSummary> summaries;
  final String selectedCode;
  final ValueChanged<String> onChanged;
  final String balanceLabel;
  final IconData Function(InventoryItem item) iconFor;

  /// الأيقونة الافتراضية لكل صنف.
  static IconData defaultItemIcon(InventoryItem item) {
    switch (item.code) {
      case InventoryItem.receiptBooksCode:
        return Icons.receipt_long_outlined;
      case InventoryItem.invoiceBooksCode:
        return Icons.request_quote_outlined;
      default:
        return Icons.local_gas_station_outlined;
    }
  }

  ItemStockSummary? _summaryFor(String code) {
    for (final ItemStockSummary summary in summaries) {
      if (summary.itemCode == code) {
        return summary;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FormSectionCard(
      title: AppStrings.selectItem,
      icon: Icons.category_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final InventoryItem item in items) ...<Widget>[
            _ItemTile(
              item: item,
              icon: iconFor(item),
              isSelected: item.code == selectedCode,
              balanceLabel: balanceLabel,
              balanceText: _balanceText(item),
              onTap: () => onChanged(item.code),
            ),
            if (item != items.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  String _balanceText(InventoryItem item) {
    final ItemStockSummary? summary = _summaryFor(item.code);
    if (summary == null) {
      return '—';
    }
    return '${NumberFormatter.quantity(summary.remainingBalance)} ${item.unit}';
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.icon,
    required this.isSelected,
    required this.balanceLabel,
    required this.balanceText,
    required this.onTap,
  });

  final InventoryItem item;
  final IconData icon;
  final bool isSelected;
  final String balanceLabel;
  final String balanceText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = isSelected ? AppColors.primary : AppColors.border;

    return Material(
      color: isSelected
          ? AppColors.primary.withValues(alpha: 0.05)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: Key('item-option-${item.code}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent, width: isSelected ? 1.6 : 1),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    balanceLabel,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    balanceText,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// صندوق ملخّص الإجمالي (لترات البترول).
class TotalSummaryBox extends StatelessWidget {
  const TotalSummaryBox({
    super.key,
    required this.label,
    required this.value,
    this.icon = Icons.local_gas_station_outlined,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط حالة التحقق الذكي (أخضر صالح / أحمر غير صالح).
class ValidationBanner extends StatelessWidget {
  const ValidationBanner({
    super.key,
    required this.isValid,
    required this.message,
  });

  final bool isValid;
  final String message;

  @override
  Widget build(BuildContext context) {
    final Color color = isValid ? AppColors.success : AppColors.error;

    return Container(
      key: Key(isValid ? 'validation-banner-valid' : 'validation-banner-error'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isValid ? Icons.check_circle_outline : Icons.error_outline,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// رسالة خطأ نصية أسفل حقل (للتحقق المحلي داخل النموذج).
class InlineErrorText extends StatelessWidget {
  const InlineErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, right: 12),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: AppColors.error,
        ),
      ),
    );
  }
}
