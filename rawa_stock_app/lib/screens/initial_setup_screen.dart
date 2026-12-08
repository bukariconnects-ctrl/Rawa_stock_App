import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/factory_info.dart';

/// شاشة التهيئة الأولية (initial setup shell).
///
/// وظيفتها في المرحلة الأولى إثبات أن المشروع والثيم العربي (RTL) جاهزان،
/// وتعرض هوية مصنع رواء. ستُستبدل لاحقًا بلوحة التحكم (Dashboard)
/// في المراحل القادمة بعد إنشاء قاعدة البيانات.
class InitialSetupScreen extends StatelessWidget {
  const InitialSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _FactoryHeader(theme: theme),
              const SizedBox(height: 24),
              _PhaseBadge(theme: theme),
              const SizedBox(height: 20),
              Text(
                AppStrings.phase1ReadyMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              const _ManagedItemsCard(),
              const SizedBox(height: 24),
              Text(
                FactoryInfo.appSignature,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ترويسة المصنع: الشعار والاسم والشعارات التسويقية.
class _FactoryHeader extends StatelessWidget {
  const _FactoryHeader({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            // شعار المصنع؛ يعرض أيقونة بديلة إن لم يوجد ملف الشعار.
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                FactoryInfo.logoAsset,
                height: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  width: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.background,
                  ),
                  child: const Icon(
                    Icons.water_drop,
                    size: 56,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              FactoryInfo.arabicTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              FactoryInfo.arabicAddress,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              FactoryInfo.arabicContact,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: const <Widget>[
                Chip(label: Text(FactoryInfo.sloganPrimary)),
                Chip(label: Text(FactoryInfo.sloganSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// شارة تؤكد نجاح تهيئة المرحلة الأولى.
class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(Icons.check_circle, color: AppColors.success),
          const SizedBox(width: 10),
          Text(
            AppStrings.phase1Ready,
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة العناصر الثلاثة المُدارة في المخزن (عرض تعريفي فقط).
class _ManagedItemsCard extends StatelessWidget {
  const _ManagedItemsCard();

  static const List<({String title, IconData icon})> _items =
      <({String title, IconData icon})>[
    (title: AppStrings.receiptBooks, icon: Icons.receipt_long),
    (title: AppStrings.creditInvoiceBooks, icon: Icons.request_quote),
    (title: AppStrings.petrol, icon: Icons.local_gas_station),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'عناصر المخزن',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            for (final item in _items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.background,
                  child: Icon(item.icon, color: AppColors.primary),
                ),
                title: Text(item.title, style: theme.textTheme.bodyLarge),
                trailing: const Icon(
                  Icons.chevron_left,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
