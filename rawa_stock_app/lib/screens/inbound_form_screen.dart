import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/app_settings_model.dart';
import '../models/inbound_transaction_model.dart';
import '../models/item_model.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/signature_section_card.dart';
import '../widgets/transaction_form_widgets.dart';
import 'pdf_preview_screen.dart';

/// نموذج تسجيل حركة وارد (استلام من الإدارة).
///
/// يلتقط التاريخ/الوقت/اليوم تلقائيًا عند الفتح، ويسمح باختيار صنف واحد من
/// الثلاثة: دفاتر سندات قبض، دفاتر فواتير بيع آجل، أو بترول. للدفاتر تُدخَل
/// الكمية بالدفاتر فقط (بدون أرقام متسلسلة في الوارد)، وللبترول تُدخَل دبب
/// 20 و15 لترًا ويُحسب إجمالي اللترات مباشرة.
class InboundFormScreen extends StatefulWidget {
  const InboundFormScreen({super.key, this.initialItemCode});

  /// كود الصنف المختار مسبقًا عند الفتح من بطاقة رصيد.
  final String? initialItemCode;

  @override
  State<InboundFormScreen> createState() => _InboundFormScreenState();
}

class _InboundFormScreenState extends State<InboundFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _bookQuantity = TextEditingController();
  final TextEditingController _cans20 = TextEditingController(text: '0');
  final TextEditingController _cans15 = TextEditingController(text: '0');
  final TextEditingController _deliveredBy = TextEditingController();
  final TextEditingController _receivedBy = TextEditingController();
  final TextEditingController _notes = TextEditingController();

  /// لحظة فتح السند (وقت الحركة).
  late final DateTime _capturedAt;

  String? _selectedCode;
  Uint8List? _delivererSignature;
  Uint8List? _receiverSignature;
  String? _quantityError;
  bool _isSaving = false;
  bool _keeperPrefilled = false;

  @override
  void initState() {
    super.initState();
    _capturedAt = DateTime.now();
    _selectedCode = widget.initialItemCode;
    _cans20.addListener(_onPetrolChanged);
    _cans15.addListener(_onPetrolChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_keeperPrefilled) {
      final String keeper =
          context.read<SettingsProvider>().warehouseKeeperName;
      if (keeper.trim().isNotEmpty) {
        _receivedBy.text = keeper;
        _keeperPrefilled = true;
      }
    }
  }

  @override
  void dispose() {
    _cans20.removeListener(_onPetrolChanged);
    _cans15.removeListener(_onPetrolChanged);
    _bookQuantity.dispose();
    _cans20.dispose();
    _cans15.dispose();
    _deliveredBy.dispose();
    _receivedBy.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _onPetrolChanged() {
    if (!mounted) {
      return;
    }
    setState(() => _quantityError = null);
  }

  int _intValue(TextEditingController controller) {
    return int.tryParse(controller.text.trim()) ?? 0;
  }

  double get _petrolTotalLiters {
    return (_intValue(_cans20) * InventoryItem.can20Liters) +
        (_intValue(_cans15) * InventoryItem.can15Liters);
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

  String? _validateBookQuantity(String? value) {
    final int? parsed = int.tryParse((value ?? '').trim());
    if (parsed == null) {
      return AppStrings.invalidInteger;
    }
    if (parsed <= 0) {
      return AppStrings.quantityPositive;
    }
    return null;
  }

  String? _validateNonNegative(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return null;
    }
    final int? parsed = int.tryParse(value!.trim());
    if (parsed == null) {
      return AppStrings.invalidInteger;
    }
    if (parsed < 0) {
      return AppStrings.quantityNegative;
    }
    return null;
  }

  Future<void> _submit() async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    final InventoryItem? item = _selectedItem(inventory);
    if (item == null || _isSaving) {
      return;
    }

    final bool formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) {
      return;
    }

    final bool isPetrol = item.isPetrol;
    if (isPetrol) {
      if (_intValue(_cans20) < 0 || _intValue(_cans15) < 0) {
        setState(() => _quantityError = AppStrings.quantityNegative);
        return;
      }
      if (_petrolTotalLiters <= 0) {
        setState(() => _quantityError = AppStrings.petrolTotalPositive);
        return;
      }
    }

    setState(() {
      _quantityError = null;
      _isSaving = true;
    });

    final InboundTransaction transaction = InboundTransaction(
      itemId: item.id ?? 0,
      bookQuantity: isPetrol ? 0 : _intValue(_bookQuantity),
      cans20L: isPetrol ? _intValue(_cans20) : 0,
      cans15L: isPetrol ? _intValue(_cans15) : 0,
      totalLiters: isPetrol ? _petrolTotalLiters : 0,
      deliveredBy: _deliveredBy.text.trim(),
      receivedBy: _receivedBy.text.trim(),
      notes: _optionalText(_notes),
      transactionDate: _capturedAt,
      dayName: DateFormatter.dayName(_capturedAt),
      delivererSignature: _delivererSignature,
      receiverSignature: _receiverSignature,
      createdAt: DateTime.now(),
    );

    final int? id = await inventory.recordInbound(transaction);
    if (!mounted) {
      return;
    }

    if (id == null) {
      final String message = inventory.errorMessage ?? AppStrings.saved;
      inventory.clearError();
      setState(() => _isSaving = false);
      _showError(message);
      return;
    }

    setState(() => _isSaving = false);
    await _showSuccessDialog(id);
  }

  void _showError(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.error,
        content: Text(message),
      ),
    );
  }

  Future<void> _showSuccessDialog(int savedId) async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    final AppSettings settings = context.read<SettingsProvider>().settings;

    final bool? another = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.inboundSaved),
          content: const Text(AppStrings.updateBalances),
          actionsOverflowButtonSpacing: 6,
          actions: <Widget>[
            TextButton(
              key: const Key('inbound-print-pdf'),
              onPressed: () => openPdfPreviewScreen(
                dialogContext,
                title: AppStrings.inboundVoucherTitle,
                fileName: 'inbound_voucher_'
                    '${PdfService.fileStamp(_capturedAt)}.pdf',
                pageFormat: PdfPageFormat.a5,
                buildPdf: () async {
                  final InboundTransaction? stored =
                      await inventory.getInboundById(savedId);
                  if (stored == null) {
                    throw StateError('سند الوارد غير موجود.');
                  }
                  return PdfService.instance.generateInboundVoucherPdf(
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
    setState(() {
      _bookQuantity.clear();
      _cans20.text = '0';
      _cans15.text = '0';
      _notes.clear();
      _delivererSignature = null;
      _receiverSignature = null;
      _quantityError = null;
    });
    final String keeper =
        context.read<SettingsProvider>().warehouseKeeperName;
    _receivedBy.text = keeper;
  }

  static String? _optionalText(TextEditingController controller) {
    final String value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  @override
  Widget build(BuildContext context) {
    final InventoryProvider inventory = context.watch<InventoryProvider>();
    final InventoryItem? item = _selectedItem(inventory);
    final String code = item?.code ?? InventoryItem.receiptBooksCode;
    final bool isPetrol = item?.isPetrol ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.inboundFormTitle),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: <Widget>[
              const _FormHint(text: AppStrings.inboundFormSubtitle),
              const SizedBox(height: 12),
              TimestampCard(moment: _capturedAt),
              const SizedBox(height: 12),
              ItemSelectorCard(
                items: inventory.items,
                summaries: inventory.stockSummaries,
                selectedCode: code,
                onChanged: (String value) => setState(() {
                  _selectedCode = value;
                  _quantityError = null;
                }),
              ),
              const SizedBox(height: 12),
              FormSectionCard(
                title: AppStrings.bookQuantityLabel,
                icon: Icons.numbers,
                child: isPetrol
                    ? _petrolQuantityFields()
                    : TextFormField(
                        key: const Key('inbound-book-quantity'),
                        controller: _bookQuantity,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: _validateBookQuantity,
                        decoration: const InputDecoration(
                          labelText: AppStrings.bookQuantityLabel,
                          hintText: 'مثال: 5',
                          prefixIcon: Icon(Icons.menu_book_outlined),
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              FormSectionCard(
                title: AppStrings.partiesAndNotes,
                icon: Icons.person_outline,
                child: Column(
                  children: <Widget>[
                    TextFormField(
                      key: const Key('inbound-delivered-by'),
                      controller: _deliveredBy,
                      textInputAction: TextInputAction.next,
                      validator: _required,
                      decoration: const InputDecoration(
                        labelText: AppStrings.delivererFromAdmin,
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('inbound-received-by'),
                      controller: _receivedBy,
                      textInputAction: TextInputAction.next,
                      validator: _required,
                      decoration: const InputDecoration(
                        labelText: AppStrings.receiverKeeper,
                        prefixIcon: Icon(Icons.person_pin_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('inbound-notes'),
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
                delivererLabel: AppStrings.delivererSignatureLabel,
                receiverLabel: AppStrings.receiverKeeperSignatureLabel,
                delivererSignature: _delivererSignature,
                receiverSignature: _receiverSignature,
                receiverIsKeeper: true,
                onDelivererChanged: (Uint8List? bytes) =>
                    setState(() => _delivererSignature = bytes),
                onReceiverChanged: (Uint8List? bytes) =>
                    setState(() => _receiverSignature = bytes),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('inbound-submit'),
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
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving ? AppStrings.saving : AppStrings.saveInbound,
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

  /// حقول كميات البترول + ملخّص إجمالي اللترات.
  Widget _petrolQuantityFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextFormField(
          key: const Key('inbound-cans20'),
          controller: _cans20,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          validator: _validateNonNegative,
          decoration: const InputDecoration(
            labelText: AppStrings.cans20Label,
            prefixIcon: Icon(Icons.water_drop_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const Key('inbound-cans15'),
          controller: _cans15,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          validator: _validateNonNegative,
          decoration: const InputDecoration(
            labelText: AppStrings.cans15Label,
            prefixIcon: Icon(Icons.water_drop_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TotalSummaryBox(
          key: const Key('inbound-petrol-total'),
          label: AppStrings.receivedPetrolTotal,
          value: NumberFormatter.liters(_petrolTotalLiters),
        ),
        if (_quantityError != null)
          InlineErrorText(
            _quantityError!,
            key: const Key('inbound-quantity-error'),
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
}

class _FormHint extends StatelessWidget {
  const _FormHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        color: AppColors.textSecondary,
      ),
    );
  }
}
