import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/app_settings_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../models/stock_summary_model.dart';
import '../providers/inventory_provider.dart';
import '../providers/representative_provider.dart';
import '../providers/settings_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/signature_section_card.dart';
import '../widgets/transaction_form_widgets.dart';
import 'pdf_preview_screen.dart';
import 'representatives_screen.dart';

/// نموذج تسجيل حركة منصرف (صرف للمناديب).
///
/// يتطلب مندوبًا نشطًا ورقم أمر صرف إداري. للدفاتر يُدخَل نطاق أرقام الصفحات
/// ويُحسب عدد الدفاتر تلقائيًا مع تحقق ذكي فوري (منع الدفاتر الجزئية، التداخل،
/// وتجاوز الرصيد). وللبترول تُدخَل الدبب واللترات المباشرة مع إجمالي فوري.
class OutboundFormScreen extends StatefulWidget {
  const OutboundFormScreen({super.key, this.initialItemCode});

  /// كود الصنف المختار مسبقًا عند الفتح من بطاقة رصيد.
  final String? initialItemCode;

  @override
  State<OutboundFormScreen> createState() => _OutboundFormScreenState();
}

class _OutboundFormScreenState extends State<OutboundFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _serialFrom = TextEditingController();
  final TextEditingController _serialTo = TextEditingController();
  final TextEditingController _cans20 = TextEditingController(text: '0');
  final TextEditingController _cans15 = TextEditingController(text: '0');
  final TextEditingController _looseLiters = TextEditingController(text: '0');
  final TextEditingController _adminOrderNumber = TextEditingController();
  final TextEditingController _deliveredBy = TextEditingController();
  final TextEditingController _notes = TextEditingController();

  late final DateTime _capturedAt;

  String? _selectedCode;
  Representative? _selectedRepresentative;
  Uint8List? _delivererSignature;
  Uint8List? _receiverSignature;

  bool _isSaving = false;
  bool _keeperPrefilled = false;

  /// حالة التحقق الذكي الحيّ.
  bool _validationIsValid = false;
  String? _validationMessage;
  int _validationToken = 0;

  /// رسالة خطأ الحفظ (تظهر بارزة ولا تُفرّغ المدخلات).
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _capturedAt = DateTime.now();
    _selectedCode = widget.initialItemCode;
    _serialFrom.addListener(_onQuantityChanged);
    _serialTo.addListener(_onQuantityChanged);
    _cans20.addListener(_onQuantityChanged);
    _cans15.addListener(_onQuantityChanged);
    _looseLiters.addListener(_onQuantityChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_keeperPrefilled) {
      final String keeper =
          context.read<SettingsProvider>().warehouseKeeperName;
      if (keeper.trim().isNotEmpty) {
        _deliveredBy.text = keeper;
        _keeperPrefilled = true;
      }
    }
  }

  @override
  void dispose() {
    _serialFrom.removeListener(_onQuantityChanged);
    _serialTo.removeListener(_onQuantityChanged);
    _cans20.removeListener(_onQuantityChanged);
    _cans15.removeListener(_onQuantityChanged);
    _looseLiters.removeListener(_onQuantityChanged);
    _serialFrom.dispose();
    _serialTo.dispose();
    _cans20.dispose();
    _cans15.dispose();
    _looseLiters.dispose();
    _adminOrderNumber.dispose();
    _deliveredBy.dispose();
    _notes.dispose();
    super.dispose();
  }

  int _intValue(TextEditingController controller) {
    return int.tryParse(controller.text.trim()) ?? 0;
  }

  double _doubleValue(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  double get _petrolTotalLiters {
    return (_intValue(_cans20) * InventoryItem.can20Liters) +
        (_intValue(_cans15) * InventoryItem.can15Liters) +
        _doubleValue(_looseLiters);
  }

  InventoryItem? _selectedItem(InventoryProvider inventory) {
    final List<InventoryItem> items = inventory.items;
    if (items.isEmpty) {
      return null;
    }
    for (final InventoryItem item in items) {
      if (item.code == _selectedCode) {
        return item;
      }
    }
    return items.first;
  }

  void _onQuantityChanged() {
    if (!mounted) {
      return;
    }
    setState(() => _submitError = null);
    _runValidation();
  }

  /// تشغيل التحقق الذكي الحيّ عبر المزوّد (بدون إدخال).
  Future<void> _runValidation() async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    final InventoryItem? item = _selectedItem(inventory);
    if (item == null) {
      return;
    }
    final int token = ++_validationToken;

    if (item.isPetrol) {
      if (_petrolTotalLiters <= 0) {
        if (!mounted) {
          return;
        }
        setState(() {
          _validationIsValid = false;
          _validationMessage = null;
        });
        return;
      }
      final StockValidationResult result =
          await inventory.validatePetrolOutbound(
        cans20L: _intValue(_cans20),
        cans15L: _intValue(_cans15),
        looseLiters: _doubleValue(_looseLiters),
      );
      if (!mounted || token != _validationToken) {
        return;
      }
      setState(() {
        _validationIsValid = result.isValid;
        _validationMessage = result.isValid
            ? '${AppStrings.validForIssue}: '
                '${NumberFormatter.liters(result.requestedTotal)}'
            : result.errorMessage;
      });
      return;
    }

    final int? from = int.tryParse(_serialFrom.text.trim());
    final int? to = int.tryParse(_serialTo.text.trim());
    if (from == null || to == null) {
      setState(() {
        _validationIsValid = false;
        _validationMessage = null;
      });
      return;
    }

    final SerialValidationResult result = await inventory.validateBookOutbound(
      itemId: item.id ?? 0,
      serialFrom: from,
      serialTo: to,
    );
    if (!mounted || token != _validationToken) {
      return;
    }
    setState(() {
      _validationIsValid = result.isValid;
      _validationMessage = result.isValid
          ? '${AppStrings.validForIssue}: '
              '${NumberFormatter.books(result.calculatedBookCount)} '
              '(${result.calculatedBookCount * item.sheetsPerBook} '
              '${AppStrings.sheetUnit})'
          : result.errorMessage;
    });
  }

  Future<void> _submit() async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    if (_isSaving) {
      return;
    }

    final bool formValid = _formKey.currentState?.validate() ?? false;
    if (_selectedRepresentative == null) {
      setState(() => _submitError = AppStrings.representativeRequired);
      return;
    }
    if (!formValid) {
      return;
    }

    final InventoryItem? item = _selectedItem(inventory);
    final Representative? representative = _selectedRepresentative;
    if (item == null || representative == null) {
      return;
    }

    final bool isPetrol = item.isPetrol;
    if (isPetrol && _petrolTotalLiters <= 0) {
      setState(() => _submitError = AppStrings.petrolTotalPositive);
      return;
    }

    setState(() {
      _submitError = null;
      _isSaving = true;
    });

    final OutboundTransaction transaction = OutboundTransaction(
      itemId: item.id ?? 0,
      representativeId: representative.id ?? 0,
      representativeNameSnapshot: representative.name,
      adminOrderNumber: _adminOrderNumber.text.trim(),
      serialFrom: isPetrol ? null : _intValue(_serialFrom),
      serialTo: isPetrol ? null : _intValue(_serialTo),
      bookQuantity: 0,
      cans20L: isPetrol ? _intValue(_cans20) : 0,
      cans15L: isPetrol ? _intValue(_cans15) : 0,
      looseLiters: isPetrol ? _doubleValue(_looseLiters) : 0,
      totalLiters: 0,
      deliveredBy: _deliveredBy.text.trim(),
      notes: _optionalText(_notes),
      transactionDate: _capturedAt,
      dayName: DateFormatter.dayName(_capturedAt),
      delivererSignature: _delivererSignature,
      receiverSignature: _receiverSignature,
      createdAt: DateTime.now(),
    );

    final int? id = await inventory.recordOutbound(transaction);
    if (!mounted) {
      return;
    }

    if (id == null) {
      final String message = inventory.errorMessage ?? AppStrings.requiredField;
      inventory.clearError();
      setState(() {
        _isSaving = false;
        _submitError = message;
      });
      return;
    }

    setState(() => _isSaving = false);
    await _showSuccessDialog(id);
  }

  Future<void> _showSuccessDialog(int savedId) async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    final AppSettings settings = context.read<SettingsProvider>().settings;

    final bool? another = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.outboundSaved),
          content: const Text(AppStrings.updateBalances),
          actionsOverflowButtonSpacing: 6,
          actions: <Widget>[
            TextButton(
              key: const Key('outbound-print-pdf'),
              onPressed: () => openPdfPreviewScreen(
                dialogContext,
                title: AppStrings.outboundVoucherTitle,
                fileName: 'outbound_voucher_'
                    '${PdfService.fileStamp(_capturedAt)}.pdf',
                pageFormat: PdfPageFormat.a5,
                buildPdf: () async {
                  final OutboundTransaction? stored =
                      await inventory.getOutboundById(savedId);
                  if (stored == null) {
                    throw StateError('سند الصرف غير موجود.');
                  }
                  return PdfService.instance.generateOutboundVoucherPdf(
                    transaction: stored,
                    settings: settings,
                  );
                },
              ),
              child: const Text(AppStrings.printPdfA5),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(AppStrings.backToHome),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(AppStrings.recordAnother),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      return;
    }

    if (another == true) {
      _resetForm();
      return;
    }

    Navigator.of(context).pop();
  }

  void _resetForm() {
    final String keeper =
        context.read<SettingsProvider>().warehouseKeeperName;
    setState(() {
      _serialFrom.clear();
      _serialTo.clear();
      _cans20.text = '0';
      _cans15.text = '0';
      _looseLiters.text = '0';
      _adminOrderNumber.clear();
      _notes.clear();
      _selectedRepresentative = null;
      _delivererSignature = null;
      _receiverSignature = null;
      _validationIsValid = false;
      _validationMessage = null;
      _submitError = null;
    });
    _deliveredBy.text = keeper;
  }

  static String? _optionalText(TextEditingController controller) {
    final String value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  @override
  Widget build(BuildContext context) {
    final InventoryProvider inventory = context.watch<InventoryProvider>();
    final RepresentativeProvider representatives =
        context.watch<RepresentativeProvider>();
    final InventoryItem? item = _selectedItem(inventory);
    final String code = item?.code ?? InventoryItem.receiptBooksCode;
    final bool isPetrol = item?.isPetrol ?? false;
    final bool hasRepresentatives = representatives.activeRepresentatives.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.outboundFormTitle),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: <Widget>[
              const Text(
                AppStrings.outboundFormSubtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              TimestampCard(moment: _capturedAt),
              const SizedBox(height: 12),
              FormSectionCard(
                title: AppStrings.representativeLabel,
                icon: Icons.groups_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (!hasRepresentatives)
                      _NoRepresentativesCard(
                        onOpenRepresentatives: _openRepresentatives,
                      )
                    else
                      DropdownButtonFormField<Representative>(
                        key: const Key('outbound-representative'),
                        isExpanded: true,
                        value: _selectedRepresentative,
                        items: representatives.activeRepresentatives
                            .map(
                              (Representative representative) =>
                                  DropdownMenuItem<Representative>(
                                value: representative,
                                child: Text(
                                  representative.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (Representative? value) => setState(() {
                          _selectedRepresentative = value;
                          _submitError = null;
                        }),
                        validator: (Representative? value) => value == null
                            ? AppStrings.representativeRequired
                            : null,
                        decoration: const InputDecoration(
                          labelText: AppStrings.representativeLabel,
                          hintText: AppStrings.selectRepresentative,
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('outbound-admin-order'),
                      controller: _adminOrderNumber,
                      textInputAction: TextInputAction.next,
                      validator: _required,
                      decoration: const InputDecoration(
                        labelText: AppStrings.adminOrderNumber,
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ItemSelectorCard(
                items: inventory.items,
                summaries: inventory.stockSummaries,
                selectedCode: code,
                balanceLabel: AppStrings.availableBalance,
                onChanged: (String value) {
                  setState(() {
                    _selectedCode = value;
                    _validationIsValid = false;
                    _validationMessage = null;
                    _submitError = null;
                  });
                  _runValidation();
                },
              ),
              const SizedBox(height: 12),
              FormSectionCard(
                title: isPetrol
                    ? AppStrings.issuedPetrolTotal
                    : AppStrings.bookQuantityLabel,
                icon: Icons.numbers,
                child: isPetrol
                    ? _petrolQuantityFields()
                    : _serialRangeFields(item),
              ),
              if (_validationMessage != null) ...<Widget>[
                const SizedBox(height: 8),
                ValidationBanner(
                  isValid: _validationIsValid,
                  message: _validationMessage!,
                ),
              ],
              const SizedBox(height: 12),
              FormSectionCard(
                title: AppStrings.partiesAndNotes,
                icon: Icons.person_outline,
                child: Column(
                  children: <Widget>[
                    TextFormField(
                      key: const Key('outbound-delivered-by'),
                      controller: _deliveredBy,
                      textInputAction: TextInputAction.next,
                      validator: _required,
                      decoration: const InputDecoration(
                        labelText: AppStrings.delivererKeeper,
                        prefixIcon: Icon(Icons.person_pin_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('outbound-notes'),
                      controller: _notes,
                      minLines: 2,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: AppStrings.extraNotes,
                        hintText: AppStrings.extraNotesHint,
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SignatureSectionCard(
                delivererLabel: AppStrings.delivererKeeperSignatureLabel,
                receiverLabel: AppStrings.receiverRepresentativeSignatureLabel,
                delivererSignature: _delivererSignature,
                receiverSignature: _receiverSignature,
                delivererIsKeeper: true,
                onDelivererChanged: (Uint8List? bytes) =>
                    setState(() => _delivererSignature = bytes),
                onReceiverChanged: (Uint8List? bytes) =>
                    setState(() => _receiverSignature = bytes),
              ),
              if (_submitError != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  key: const Key('outbound-error-banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.error),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _submitError!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            height: 1.5,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('outbound-submit'),
                onPressed: _isSaving ? null : _submit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.output_outlined),
                label: Text(
                  _isSaving ? AppStrings.saving : AppStrings.saveOutbound,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openRepresentatives() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RepresentativesScreen(),
      ),
    );
  }

  /// حقلا نطاق أرقام الدفاتر.
  Widget _serialRangeFields(InventoryItem? item) {
    final int sheets = item?.sheetsPerBook ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          AppStrings.serialNote,
          style: const TextStyle(
            fontSize: 11,
            height: 1.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: TextFormField(
                key: const Key('outbound-serial-from'),
                controller: _serialFrom,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: _validateSerialFrom,
                decoration: const InputDecoration(
                  labelText: AppStrings.serialFromLabel,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                key: const Key('outbound-serial-to'),
                controller: _serialTo,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: _validateSerialTo,
                decoration: const InputDecoration(
                  labelText: AppStrings.serialToLabel,
                ),
              ),
            ),
          ],
        ),
        if (sheets > 0) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            '${AppStrings.sheetsPerBook}: $sheets ${AppStrings.sheetUnit}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  /// حقول كميات البترول + إجمالي اللترات الفوري.
  Widget _petrolQuantityFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextFormField(
          key: const Key('outbound-cans20'),
          controller: _cans20,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: const InputDecoration(
            labelText: AppStrings.cans20Label,
            prefixIcon: Icon(Icons.water_drop_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('outbound-cans15'),
          controller: _cans15,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: const InputDecoration(
            labelText: AppStrings.cans15Label,
            prefixIcon: Icon(Icons.water_drop_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('outbound-loose-liters'),
          controller: _looseLiters,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: const InputDecoration(
            labelText: AppStrings.looseLitersLabel,
            hintText: 'مثال: 7 أو 7.5',
            prefixIcon: Icon(Icons.opacity_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TotalSummaryBox(
          key: const Key('outbound-petrol-total'),
          label: AppStrings.issuedPetrolTotal,
          value: NumberFormatter.liters(_petrolTotalLiters),
        ),
      ],
    );
  }

  static String? _required(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return AppStrings.requiredField;
    }
    return null;
  }

  String? _validateSerialFrom(String? value) {
    final int? parsed = int.tryParse((value ?? '').trim());
    if (parsed == null) {
      return AppStrings.invalidInteger;
    }
    if (parsed <= 0) {
      return AppStrings.quantityPositive;
    }
    return null;
  }

  String? _validateSerialTo(String? value) {
    final int? parsed = int.tryParse((value ?? '').trim());
    if (parsed == null) {
      return AppStrings.invalidInteger;
    }
    final int from = _intValue(_serialFrom);
    if (from > 0 && parsed < from) {
      return AppStrings.serialToInvalid;
    }
    return null;
  }
}

/// تحذير بعدم وجود مناديب نشطين مع زر الانتقال لشاشة المناديب.
class _NoRepresentativesCard extends StatelessWidget {
  const _NoRepresentativesCard({required this.onOpenRepresentatives});

  final VoidCallback onOpenRepresentatives;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  AppStrings.noActiveRepresentatives,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('open-representatives'),
            onPressed: onOpenRepresentatives,
            icon: const Icon(Icons.groups_outlined, size: 18),
            label: const Text(AppStrings.openRepresentativesScreen),
          ),
        ],
      ),
    );
  }
}
