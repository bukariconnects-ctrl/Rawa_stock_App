import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/number_formatter.dart';
import '../models/app_settings_model.dart';
import '../models/item_model.dart';
import '../providers/inventory_provider.dart';
import '../providers/representative_provider.dart';
import '../providers/settings_provider.dart';
import '../services/backup_service.dart';
import '../widgets/signature_pad_dialog.dart';

/// شاشة الإعدادات (settings screen).
///
/// أربعة أقسام: أمين المخزن والتوقيع الافتراضي، حدود الأصناف، بيانات ترويسة
/// المصنع، وملاحظة النسخ الاحتياطي (المرحلة 7). كل الحفظ يمر عبر المزوّدات.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.embedded = false});

  /// عند `true` يُعرض المحتوى فقط بدون شريط تطبيق خاص.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final SettingsProvider settingsProvider = context.watch<SettingsProvider>();
    final InventoryProvider inventoryProvider =
        context.watch<InventoryProvider>();

    final bool isFirstLoad = settingsProvider.isLoading &&
        inventoryProvider.items.isEmpty;

    final Widget body = isFirstLoad
        ? const Center(child: CircularProgressIndicator())
        : _SettingsForm(
            settings: settingsProvider.settings,
            items: inventoryProvider.items,
          );

    if (embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: body,
    );
  }
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({required this.settings, required this.items});

  final AppSettings settings;
  final List<InventoryItem> items;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  late final TextEditingController _keeperController;
  late final TextEditingController _factoryNameController;
  late final TextEditingController _branchController;
  late final TextEditingController _addressArController;
  late final TextEditingController _addressEnController;
  late final TextEditingController _phoneController;
  late final TextEditingController _mobileController;
  late final TextEditingController _poBoxController;

  bool _isSavingKeeper = false;
  bool _isSavingHeader = false;
  bool _isSavingSignature = false;

  @override
  void initState() {
    super.initState();
    final AppSettings settings = widget.settings;
    _keeperController =
        TextEditingController(text: settings.warehouseKeeperName);
    _factoryNameController =
        TextEditingController(text: settings.factoryNameAr);
    _branchController = TextEditingController(text: settings.factoryBranchAr);
    _addressArController =
        TextEditingController(text: settings.factoryAddressAr);
    _addressEnController =
        TextEditingController(text: settings.factoryAddressEn);
    _phoneController = TextEditingController(text: settings.factoryPhone);
    _mobileController = TextEditingController(text: settings.factoryMobile);
    _poBoxController = TextEditingController(text: settings.factoryPoBox);
  }

  @override
  void dispose() {
    _keeperController.dispose();
    _factoryNameController.dispose();
    _branchController.dispose();
    _addressArController.dispose();
    _addressEnController.dispose();
    _phoneController.dispose();
    _mobileController.dispose();
    _poBoxController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  Future<void> _saveKeeperName() async {
    final String name = _keeperController.text.trim();
    if (name.isEmpty) {
      _showMessage('لا يمكن أن يكون اسم أمين المخزن فارغًا.', isError: true);
      return;
    }

    setState(() => _isSavingKeeper = true);
    final SettingsProvider provider = context.read<SettingsProvider>();
    final bool ok = await provider.updateKeeperName(name);
    if (!mounted) {
      return;
    }
    setState(() => _isSavingKeeper = false);
    _showMessage(
      ok ? AppStrings.saved : (provider.errorMessage ?? 'تعذّر الحفظ.'),
      isError: !ok,
    );
  }

  Future<void> _changeSignature() async {
    final Uint8List? bytes = await showSignaturePadDialog(context);
    if (bytes == null || !mounted) {
      return;
    }

    setState(() => _isSavingSignature = true);
    final SettingsProvider provider = context.read<SettingsProvider>();
    final bool ok = await provider.updateDefaultSignature(bytes);
    if (!mounted) {
      return;
    }
    setState(() => _isSavingSignature = false);
    _showMessage(
      ok ? 'تم حفظ التوقيع الافتراضي.' : (provider.errorMessage ?? 'تعذّر الحفظ.'),
      isError: !ok,
    );
  }

  Future<void> _deleteSignature() async {
    setState(() => _isSavingSignature = true);
    final SettingsProvider provider = context.read<SettingsProvider>();
    final bool ok = await provider.updateDefaultSignature(null);
    if (!mounted) {
      return;
    }
    setState(() => _isSavingSignature = false);
    _showMessage(
      ok ? 'تم حذف التوقيع الافتراضي.' : (provider.errorMessage ?? 'تعذّر الحذف.'),
      isError: !ok,
    );
  }

  Future<void> _saveFactoryHeader() async {
    final SettingsProvider provider = context.read<SettingsProvider>();
    setState(() => _isSavingHeader = true);

    final bool ok = await provider.updateSettings(
      widget.settings.copyWith(
        factoryNameAr: _factoryNameController.text.trim(),
        factoryBranchAr: _branchController.text.trim(),
        factoryAddressAr: _addressArController.text.trim(),
        factoryAddressEn: _addressEnController.text.trim(),
        factoryPhone: _phoneController.text.trim(),
        factoryMobile: _mobileController.text.trim(),
        factoryPoBox: _poBoxController.text.trim(),
      ),
    );

    if (!mounted) {
      return;
    }
    setState(() => _isSavingHeader = false);
    _showMessage(
      ok ? AppStrings.saved : (provider.errorMessage ?? 'تعذّر الحفظ.'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings =
        context.watch<SettingsProvider>().settings;
    final Uint8List? signature = settings.defaultKeeperSignature;
    final bool hasSignature = signature != null && signature.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 32),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const _CardTitle(
                    icon: Icons.person_outline,
                    title: AppStrings.keeperAndSignature,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('keeper-name-field'),
                    controller: _keeperController,
                    decoration: const InputDecoration(
                      labelText: AppStrings.keeperLabel,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _isSavingKeeper ? null : _saveKeeperName,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(AppStrings.saveName),
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'التوقيع الافتراضي',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (_isSavingSignature)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 130,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: hasSignature
                        ? Image.memory(
                            signature,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          )
                        : const Text(
                            AppStrings.noSignature,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: _isSavingSignature ? null : _changeSignature,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(150, 44),
                        ),
                        icon: const Icon(Icons.draw_outlined, size: 18),
                        label: const Text(
                          AppStrings.drawSignature,
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      if (hasSignature)
                        TextButton.icon(
                          onPressed: _isSavingSignature ? null : _deleteSignature,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.error,
                            minimumSize: const Size(130, 44),
                          ),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text(
                            AppStrings.deleteSignature,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
          child: Text(
            AppStrings.itemSettings,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        for (final InventoryItem item in widget.items)
          _ItemSettingsCard(
            key: ValueKey<String>(item.code),
            item: item,
            onMessage: _showMessage,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
          child: Text(
            AppStrings.factoryHeader,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: _factoryNameController,
                    decoration: const InputDecoration(
                      labelText: AppStrings.factoryNameAr,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _branchController,
                    decoration: const InputDecoration(
                      labelText: AppStrings.factoryBranchAr,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressArController,
                    decoration: const InputDecoration(
                      labelText: AppStrings.factoryAddressAr,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressEnController,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    decoration: const InputDecoration(
                      labelText: AppStrings.factoryAddressEn,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: AppStrings.factoryPhone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _mobileController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: AppStrings.factoryMobile,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _poBoxController,
                    decoration: const InputDecoration(
                      labelText: AppStrings.factoryPoBox,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _isSavingHeader ? null : _saveFactoryHeader,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text(AppStrings.saveHeader),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
          child: Text(
            AppStrings.backupSection,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: _BackupSection(),
        ),
      ],
    );
  }
}

/// قسم النسخ الاحتياطي والاستعادة (backup & restore section).
class _BackupSection extends StatefulWidget {
  const _BackupSection();

  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<_BackupSection> {
  final BackupService _backupService = BackupService();

  bool _isBusy = false;
  String? _busyMessage;

  void _showMessage(String message, {bool isError = false}) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  /// ينفّذ عملية مع مؤشّر انتظار ومعالجة أخطاء عربية موحّدة.
  Future<void> _run(
    Future<void> Function() action, {
    required String busyMessage,
  }) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _busyMessage = busyMessage;
    });

    try {
      await action();
    } on BackupException catch (error) {
      if (mounted) {
        _showMessage(error.message, isError: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(AppStrings.backupCreateFailed, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<void> _shareBackup() async {
    await _run(
      () => _backupService.shareBackup(),
      busyMessage: AppStrings.backupWorking,
    );
  }

  Future<void> _saveToDevice() async {
    await _run(
      () async {
        final String? savedPath = await _backupService.saveBackupToDevice();
        if (!mounted) {
          return;
        }
        _showMessage(
          savedPath == null ? AppStrings.backupSaveCancelled : AppStrings.backupSaved,
          isError: savedPath == null,
        );
      },
      busyMessage: AppStrings.backupWorking,
    );
  }

  Future<void> _restoreBackup() async {
    if (_isBusy) {
      return;
    }

    final FilePickerResult? picked = await FilePicker.pickFiles(
      dialogTitle: AppStrings.backupPickFileTitle,
      type: FileType.any,
    );
    final String? sourcePath = picked?.files.single.path;
    if (sourcePath == null || !mounted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.backupRestoreTitle),
          content: const Text(
            AppStrings.backupRestoreWarning,
            style: TextStyle(fontSize: 13, height: 1.6),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              key: const Key('backup-restore-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              child: const Text(AppStrings.backupRestoreConfirm),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    // نلتقط المزوّدات قبل العملية حتى لا نستخدم السياق بعد await.
    final SettingsProvider settingsProvider = context.read<SettingsProvider>();
    final RepresentativeProvider representativeProvider =
        context.read<RepresentativeProvider>();
    final InventoryProvider inventoryProvider = context.read<InventoryProvider>();

    await _run(
      () async {
        await _backupService.restoreFromBackupFile(sourcePath);
        await settingsProvider.loadSettings();
        await representativeProvider.loadRepresentatives();
        await inventoryProvider.loadAll();
        if (!mounted) {
          return;
        }
        _showMessage(AppStrings.backupRestored);
      },
      busyMessage: AppStrings.backupRestoreWorking,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      AppStrings.backupNote,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('backup-share-button'),
              onPressed: _isBusy ? null : _shareBackup,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text(AppStrings.shareBackup),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('backup-save-button'),
              onPressed: _isBusy ? null : _saveToDevice,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.save_alt_outlined, size: 18),
              label: const Text(AppStrings.saveBackupToDevice),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('backup-restore-button'),
              onPressed: _isBusy ? null : _restoreBackup,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              icon: const Icon(Icons.restore_outlined, size: 18),
              label: const Text(AppStrings.restoreFromBackup),
            ),
            if (_isBusy) ...<Widget>[
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _busyMessage ?? AppStrings.backupWorking,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// عنوان موحّد داخل بطاقة.
class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// بطاقة إعدادات عنصر واحد (الحد الأدنى وعدد الصفحات).
class _ItemSettingsCard extends StatefulWidget {
  const _ItemSettingsCard({
    super.key,
    required this.item,
    required this.onMessage,
  });

  final InventoryItem item;
  final void Function(String message, {bool isError}) onMessage;

  @override
  State<_ItemSettingsCard> createState() => _ItemSettingsCardState();
}

class _ItemSettingsCardState extends State<_ItemSettingsCard> {
  late final TextEditingController _thresholdController;
  late final TextEditingController _sheetsController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _thresholdController = TextEditingController(
      text: NumberFormatter.quantity(widget.item.minStockThreshold),
    );
    _sheetsController = TextEditingController(
      text: widget.item.sheetsPerBook.toString(),
    );
  }

  @override
  void dispose() {
    _thresholdController.dispose();
    _sheetsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final int? itemId = widget.item.id;
    if (itemId == null) {
      widget.onMessage('تعذّر تحديد العنصر.', isError: true);
      return;
    }

    final double? threshold =
        double.tryParse(_thresholdController.text.trim());
    if (threshold == null || threshold < 0) {
      widget.onMessage(
        'الحد الأدنى للمخزون يجب أن يكون رقمًا صفرًا أو أكبر.',
        isError: true,
      );
      return;
    }

    int? sheetsPerBook;
    if (widget.item.isBooks) {
      sheetsPerBook = int.tryParse(_sheetsController.text.trim());
      if (sheetsPerBook == null || sheetsPerBook <= 0) {
        widget.onMessage(
          'عدد صفحات الدفتر يجب أن يكون أكبر من صفر.',
          isError: true,
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    final InventoryProvider provider = context.read<InventoryProvider>();
    final bool ok = await provider.updateItemSettings(
      itemId,
      minThreshold: threshold,
      sheetsPerBook: sheetsPerBook,
    );
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    widget.onMessage(
      ok ? 'تم حفظ إعدادات ${widget.item.name}.' : (provider.errorMessage ?? 'تعذّر الحفظ.'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isBooks = widget.item.isBooks;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: Key('threshold-${widget.item.code}'),
                    controller: _thresholdController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: AppStrings.minStockThreshold,
                      isDense: true,
                    ),
                  ),
                ),
                if (isBooks) ...<Widget>[
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: Key('sheets-${widget.item.code}'),
                      controller: _sheetsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: AppStrings.sheetsPerBook,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(120, 44),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(AppStrings.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
