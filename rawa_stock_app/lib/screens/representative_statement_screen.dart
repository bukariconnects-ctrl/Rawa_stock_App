import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../core/utils/pdf_filename_helper.dart';
import '../models/app_settings_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../models/representative_statement_summary.dart';
import '../providers/inventory_provider.dart';
import '../providers/representative_provider.dart';
import '../providers/settings_provider.dart';
import '../services/pdf_service.dart';
import 'pdf_preview_screen.dart';

/// كشف مسحوبات مندوب (representative statement).
///
/// يعرض بيانات المندوب، تصفية بالفترة، بطاقات الإجماليات (دفاتر سندات قبض،
/// دفاتر فواتير بيع آجل، البترول باللتر)، وقائمة حركات المنصرف.
class RepresentativeStatementScreen extends StatefulWidget {
  const RepresentativeStatementScreen({
    super.key,
    required this.representative,
  });

  final Representative representative;

  @override
  State<RepresentativeStatementScreen> createState() =>
      _RepresentativeStatementScreenState();
}

class _RepresentativeStatementScreenState
    extends State<RepresentativeStatementScreen> {
  RepresentativeStatementSummary _summary =
      const RepresentativeStatementSummary();
  DateTimeRange? _range;
  bool _isLoading = true;

  /// الصنف المعروض (null = جميع الأصناف).
  InventoryItem? _filterItem;

  /// الحركات الظاهرة بعد تصفية الصنف.
  List<OutboundTransaction> get _visibleTransactions {
    final InventoryItem? item = _filterItem;
    if (item == null) {
      return _summary.transactions;
    }
    return _summary.transactions
        .where((OutboundTransaction t) => t.itemCode == item.code)
        .toList();
  }

  int get _receiptBooksTotal => _sumBooks(InventoryItem.receiptBooksCode);
  int get _invoiceBooksTotal => _sumBooks(InventoryItem.invoiceBooksCode);

  int _sumBooks(String code) {
    int total = 0;
    for (final OutboundTransaction transaction in _visibleTransactions) {
      if (transaction.itemCode == code) {
        total += transaction.bookQuantity;
      }
    }
    return total;
  }

  double get _petrolLitersTotal {
    double total = 0;
    for (final OutboundTransaction transaction in _visibleTransactions) {
      if (transaction.itemCode == InventoryItem.petrolCode) {
        total += transaction.totalLiters;
      }
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    // التحميل الأولي بعد أول إطار حتى يُتاح الوصول للمزوّد بأمان.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final int? id = widget.representative.id;
    if (id == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    setState(() => _isLoading = true);

    final RepresentativeStatementSummary summary = await context
        .read<RepresentativeProvider>()
        .getRepresentativeStatement(
          id,
          fromDate: _range == null
              ? null
              : DateFormatter.startOfDay(_range!.start),
          toDate: _range == null ? null : DateFormatter.endOfDay(_range!.end),
        );

    if (!mounted) {
      return;
    }
    setState(() {
      _summary = summary;
      _isLoading = false;
    });
  }

  Future<void> _pickRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _range,
      helpText: 'اختر فترة الكشف',
      saveText: 'تطبيق',
    );
    if (picked == null) {
      return;
    }
    setState(() => _range = picked);
    await _load();
  }

  Future<void> _clearRange() async {
    setState(() => _range = null);
    await _load();
  }

  /// يفتح كشف المندوب A4 كملف PDF (معاينة/طباعة/مشاركة).
  Future<void> _exportPdf() async {
    final AppSettings settings = context.read<SettingsProvider>().settings;
    final RepresentativeStatementSummary summary = _summary;
    final InventoryItem? filterItem = _filterItem;

    await openPdfPreviewScreen(
      context,
      title: filterItem == null
          ? AppStrings.representativeStatementTitle
          : '${AppStrings.representativeStatementTitle} - ${filterItem.name}',
      fileName: PdfFilenameHelper.representativeStatement(
        repName: widget.representative.name,
        itemName: filterItem?.name,
      ),
      pageFormat: PdfPageFormat.a4,
      buildPdf: () => PdfService.instance.generateRepresentativeStatementPdf(
        representative: widget.representative,
        summary: summary,
        settings: settings,
        fromDate: _range?.start,
        toDate: _range?.end,
        filterItem: filterItem,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.representativeStatement)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 8, bottom: 28),
          children: <Widget>[
            _RepresentativeHeader(representative: widget.representative),
            _buildItemFilter(context.watch<InventoryProvider>().items),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _buildRangeFilter(context),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...<Widget>[
              _buildSummaryCards(),
              const _SectionTitle(AppStrings.statementMovements),
              ..._buildTransactionList(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: OutlinedButton.icon(
                  key: const Key('statement-export-pdf'),
                  onPressed: _exportPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text(AppStrings.exportPdfA4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// شرائح اختيار الصنف: جميع الأصناف + العناصر الثلاثة.
  Widget _buildItemFilter(List<InventoryItem> items) {
    final List<InventoryItem?> options = <InventoryItem?>[null, ...items];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: options.map((InventoryItem? item) {
          final String code = item?.code ?? 'all';
          return ChoiceChip(
            key: Key('statement-item-$code'),
            label: Text(
              item?.name ?? AppStrings.allItemsOption,
              style: const TextStyle(fontSize: 11.5),
            ),
            selected: _filterItem?.code == item?.code,
            onSelected: (_) => setState(() => _filterItem = item),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRangeFilter(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            InkWell(
              onTap: _pickRange,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.date_range_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _range == null
                            ? 'كل الفترات (اضغط لاختيار فترة)'
                            : '${AppStrings.fromDate}: '
                                  '${DateFormatter.formatDate(_range!.start)} '
                                  '— ${AppStrings.toDate}: '
                                  '${DateFormatter.formatDate(_range!.end)}',
                        maxLines: 2,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (_range != null)
                      TextButton(
                        onPressed: _clearRange,
                        child: const Text(
                          AppStrings.clearFilter,
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    final InventoryItem? filter = _filterItem;
    final bool showBooks = filter == null || !filter.isPetrol;
    final bool showPetrol = filter == null || filter.isPetrol;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showBooks)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: _StatCard(
                      title: AppStrings.receiptBooks,
                      value: NumberFormatter.count(_receiptBooksTotal),
                      unit: AppStrings.bookUnit,
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      title: AppStrings.creditInvoiceBooks,
                      value: NumberFormatter.count(_invoiceBooksTotal),
                      unit: AppStrings.bookUnit,
                      icon: Icons.request_quote_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (showPetrol)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.local_gas_station_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.petrol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        NumberFormatter.liters(_petrolLitersTotal),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildTransactionList() {
    final List<OutboundTransaction> visible = _visibleTransactions;
    if (visible.isEmpty) {
      return <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            children: <Widget>[
              const Icon(
                Icons.inbox_outlined,
                size: 40,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.noStatementMovements,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return visible
        .map(
          (OutboundTransaction transaction) =>
              _TransactionCard(transaction: transaction),
        )
        .toList();
  }
}

/// ترويسة بيانات المندوب.
class _RepresentativeHeader extends StatelessWidget {
  const _RepresentativeHeader({required this.representative});

  final Representative representative;

  @override
  Widget build(BuildContext context) {
    final bool isActive = representative.isActive;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                  child: const Icon(
                    Icons.person_outline,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        representative.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isActive
                            ? AppStrings.activeStatus
                            : AppStrings.inactiveStatus,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isActive
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (representative.phone != null ||
                representative.routeOrVehicle != null) ...<Widget>[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: <Widget>[
                  if (representative.phone != null)
                    _InlineInfo(
                      icon: Icons.phone_outlined,
                      text: representative.phone!,
                    ),
                  if (representative.routeOrVehicle != null)
                    _InlineInfo(
                      icon: Icons.local_shipping_outlined,
                      text: representative.routeOrVehicle!,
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

class _InlineInfo extends StatelessWidget {
  const _InlineInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// بطاقة إحصائية صغيرة.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
  });

  final String title;
  final String value;
  final String unit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownChip extends StatelessWidget {
  const _BreakdownChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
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
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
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

/// بطاقة حركة منصرف واحدة داخل الكشف.
class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.transaction});

  final OutboundTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final bool isPetrol = transaction.itemCode == InventoryItem.petrolCode;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    transaction.itemName ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isPetrol
                      ? NumberFormatter.liters(transaction.totalLiters)
                      : NumberFormatter.books(transaction.bookQuantity),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${AppStrings.adminOrderNumber}: '
              '${transaction.adminOrderNumber}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              DateFormatter.formatDateTime(transaction.transactionDate),
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
            if (!isPetrol) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _BreakdownChip(
                    label: AppStrings.serialFromLabel,
                    value: NumberFormatter.count(transaction.serialFrom ?? 0),
                  ),
                  _BreakdownChip(
                    label: AppStrings.serialToLabel,
                    value: NumberFormatter.count(transaction.serialTo ?? 0),
                  ),
                  _BreakdownChip(
                    label: AppStrings.bookUnit,
                    value: NumberFormatter.count(transaction.bookQuantity),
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

/// عنوان قسم.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
