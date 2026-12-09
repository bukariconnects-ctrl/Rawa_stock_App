import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../models/representative_model.dart';
import '../providers/representative_provider.dart';
import 'representative_statement_screen.dart';

/// شاشة إدارة المناديب (representatives management).
///
/// بحث بالاسم/الهاتف/الخط، تصفية «النشطون فقط» أو «الكل»، إضافة وتعديل عبر
/// نافذة واحدة، تفعيل/تعطيل، وفتح كشف المسحوبات لكل مندوب.
class RepresentativesScreen extends StatefulWidget {
  const RepresentativesScreen({super.key, this.embedded = false});

  /// عند `true` يُعرض المحتوى فقط (الهيكل يملك شريط التطبيق وزر الإضافة).
  final bool embedded;

  /// يفتح نافذة إضافة مندوب جديد.
  static Future<void> showAddDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const RepresentativeFormDialog(),
    );
  }

  /// يفتح نافذة تعديل مندوب موجود.
  static Future<void> showEditDialog(
    BuildContext context,
    Representative representative,
  ) {
    return showDialog<void>(
      context: context,
      builder: (_) => RepresentativeFormDialog(representative: representative),
    );
  }

  @override
  State<RepresentativesScreen> createState() => _RepresentativesScreenState();
}

class _RepresentativesScreenState extends State<RepresentativesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _activeOnly = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Representative> _filtered(RepresentativeProvider provider) {
    final List<Representative> source = _activeOnly
        ? provider.activeRepresentatives
        : provider.allRepresentatives;

    final String query = _query.trim().toLowerCase();
    if (query.isEmpty) {
      return source;
    }

    return source.where((Representative representative) {
      final String name = representative.name.toLowerCase();
      final String phone = representative.phone ?? '';
      final String route =
          (representative.routeOrVehicle ?? '').toLowerCase();
      return name.contains(query) ||
          phone.contains(query) ||
          route.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final RepresentativeProvider provider =
        context.watch<RepresentativeProvider>();
    final List<Representative> representatives = _filtered(provider);

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildHeader(context, provider),
        Expanded(
          child: representatives.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 4, bottom: 96),
                  itemCount: representatives.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Representative representative =
                        representatives[index];
                    return _RepresentativeCard(
                      representative: representative,
                      onEdit: () => RepresentativesScreen.showEditDialog(
                        context,
                        representative,
                      ),
                      onToggle: (bool value) =>
                          _toggleActive(provider, representative, value),
                      onStatement: () => _openStatement(representative),
                    );
                  },
                ),
        ),
      ],
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.representatives)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => RepresentativesScreen.showAddDialog(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text(AppStrings.addRepresentative),
      ),
      body: body,
    );
  }

  Widget _buildHeader(BuildContext context, RepresentativeProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: AppStrings.searchRepresentativeHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
            onChanged: (String value) => setState(() => _query = value),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'الإجمالي: ${provider.allRepresentatives.length} • '
                  'النشطون: ${provider.activeRepresentatives.length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              ChoiceChip(
                label: const Text(AppStrings.activeOnly),
                selected: _activeOnly,
                onSelected: (_) => setState(() => _activeOnly = true),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text(AppStrings.all),
                selected: !_activeOnly,
                onSelected: (_) => setState(() => _activeOnly = false),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.person_search_outlined,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              _query.trim().isEmpty
                  ? AppStrings.noRepresentatives
                  : 'لا توجد نتائج مطابقة لبحثك.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              AppStrings.addFirstRepresentative,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleActive(
    RepresentativeProvider provider,
    Representative representative,
    bool value,
  ) async {
    final int? id = representative.id;
    if (id == null) {
      return;
    }
    final bool ok = await provider.toggleRepresentativeActive(id, value);
    if (!mounted) {
      return;
    }
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'تعذّر تحديث الحالة.')),
      );
    }
  }

  void _openStatement(Representative representative) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RepresentativeStatementScreen(representative: representative),
      ),
    );
  }
}

/// بطاقة مندوب واحدة.
class _RepresentativeCard extends StatelessWidget {
  const _RepresentativeCard({
    required this.representative,
    required this.onEdit,
    required this.onToggle,
    required this.onStatement,
  });

  final Representative representative;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStatement;

  @override
  Widget build(BuildContext context) {
    final bool isActive = representative.isActive;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        representative.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (representative.phone != null) ...<Widget>[
                        const SizedBox(height: 4),
                        _InfoLine(
                          icon: Icons.phone_outlined,
                          value: representative.phone!,
                        ),
                      ],
                      if (representative.routeOrVehicle != null) ...<Widget>[
                        const SizedBox(height: 4),
                        _InfoLine(
                          icon: Icons.local_shipping_outlined,
                          value: representative.routeOrVehicle!,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: isActive,
                  onChanged: onToggle,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                _StatusBadge(isActive: isActive),
                const Spacer(),
                TextButton(
                  onPressed: onStatement,
                  child: const Text(
                    AppStrings.representativeStatement,
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
                IconButton(
                  tooltip: AppStrings.editRepresentative,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// سطر معلومة صغيرة مع أيقونة.
class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// شارة حالة المندوب (نشط/معطّل).
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final Color color = isActive ? AppColors.success : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            isActive ? Icons.check_circle : Icons.pause_circle_outline,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isActive ? AppStrings.activeStatus : AppStrings.inactiveStatus,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// نافذة إضافة/تعديل مندوب (form dialog).
class RepresentativeFormDialog extends StatefulWidget {
  const RepresentativeFormDialog({super.key, this.representative});

  final Representative? representative;

  @override
  State<RepresentativeFormDialog> createState() =>
      _RepresentativeFormDialogState();
}

class _RepresentativeFormDialogState extends State<RepresentativeFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _routeController;
  bool _isSaving = false;

  bool get _isEditing => widget.representative != null;

  @override
  void initState() {
    super.initState();
    final Representative? existing = widget.representative;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _phoneController = TextEditingController(text: existing?.phone ?? '');
    _routeController = TextEditingController(
      text: existing?.routeOrVehicle ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _routeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final RepresentativeProvider provider =
        context.read<RepresentativeProvider>();

    setState(() => _isSaving = true);

    final String name = _nameController.text.trim();
    final String phone = _phoneController.text.trim();
    final String route = _routeController.text.trim();

    bool ok;
    if (_isEditing) {
      ok = await provider.updateRepresentative(
        widget.representative!.copyWith(
          name: name,
          phone: phone.isEmpty ? null : phone,
          routeOrVehicle: route.isEmpty ? null : route,
        ),
      );
    } else {
      final Representative? created = await provider.addRepresentative(
        name: name,
        phone: phone,
        routeOrVehicle: route,
      );
      ok = created != null;
    }

    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'تعذّر الحفظ.')),
      );
      return;
    }

    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text(AppStrings.representativeSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing
            ? AppStrings.editRepresentative
            : AppStrings.addRepresentative,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                key: const Key('representative-name-field'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: AppStrings.representativeName,
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return AppStrings.nameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('representative-phone-field'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: AppStrings.phone,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('representative-route-field'),
                controller: _routeController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: AppStrings.routeOrVehicle,
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(110, 46)),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(AppStrings.save),
        ),
      ],
    );
  }
}
