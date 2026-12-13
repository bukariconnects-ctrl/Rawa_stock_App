import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/pdf_filename_helper.dart';
import '../models/app_settings_model.dart';
import '../models/inbound_transaction_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../models/representative_statement_summary.dart';
import '../providers/inventory_provider.dart';
import '../providers/representative_provider.dart';
import '../providers/settings_provider.dart';
import '../services/pdf_service.dart';
import 'pdf_preview_screen.dart';

/// مركز التقارير (Reports hub).
///
/// ثلاثة أقسام فقط:
/// 1. التقرير اليومي A4 (تاريخ واحد).
/// 2. التقرير الشهري/فترة مخصصة A4 للوارد والمنصرف.
/// 3. كشف مسحوبات مندوب A4.
///
/// كل زر يجلب البيانات من المزوّدات ثم يفتح شاشة معاينة PDF (طباعة/مشاركة).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final PdfService _pdfService = PdfService.instance;

  late DateTime _dailyDate;

  late int _month;
  late int _year;
  bool _useCustomRange = false;
  DateTimeRange? _customRange;

  Representative? _selectedRepresentative;
  DateTime? _statementFrom;
  DateTime? _statementTo;

  // تصفية كل تقرير حسب صنف واحد (null = جميع الأصناف).
  InventoryItem? _dailyItem;
  InventoryItem? _periodItem;
  InventoryItem? _statementItem;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _dailyDate = DateTime(now.year, now.month, now.day);
    _month = now.month;
    _year = now.year;

    // تحميل المناديب إن لم تكن محمّلة بعد (لا منطق قاعدة بيانات هنا).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final RepresentativeProvider provider =
          context.read<RepresentativeProvider>();
      if (provider.allRepresentatives.isEmpty && !provider.isLoading) {
        provider.loadRepresentatives();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // توليد المستندات — Document generation
  // ---------------------------------------------------------------------------

  Future<void> _openDailyReport() async {
    final InventoryProvider inventory = context.read<InventoryProvider>();
    final AppSettings settings = context.read<SettingsProvider>().settings;

    await openPdfPreviewScreen(
      context,
      title: AppStrings.dailyReportSection,
      fileName: PdfFilenameHelper.dailyReport(
        itemName: _dailyItem?.name,
        date: _dailyDate,
      ),
      pageFormat: PdfPageFormat.a4,
      buildPdf: () async {
        final DateTime from = DateFormatter.startOfDay(_dailyDate);
        final DateTime to = DateFormatter.endOfDay(_dailyDate);

        final List<InboundTransaction> inbound = await inventory
            .fetchInboundHistory(fromDate: from, toDate: to, itemId: _dailyItem?.id);
        final List<OutboundTransaction> outbound = await inventory
            .fetchOutboundHistory(fromDate: from, toDate: to, itemId: _dailyItem?.id);

        return _pdfService.generateDailyReportPdf(
          date: _dailyDate,
          stockSummaries: inventory.stockSummaries,
          petrolDetail: inventory.petrolDetail,
          inboundList: inbound,
          outboundList: outbound,
          settings: settings,
          filterItem: _dailyItem,
        );
      },
    );
  }

  Future<void> _openPeriodReport() async {
    final DateTime from;
    final DateTime to;
    final String reportTitle;

    if (_useCustomRange) {
      final DateTimeRange? range = _customRange;
      if (range == null) {
        _showMessage(AppStrings.choosePeriod);
        return;
      }
      from = DateFormatter.startOfDay(range.start);
      to = DateFormatter.endOfDay(range.end);
      reportTitle =
          '${AppStrings.monthlyReportTitle} (${DateFormatter.formatDate(from)}'
          ' — ${DateFormatter.formatDate(to)})';
    } else {
      from = DateTime(_year, _month, 1);
      to = DateFormatter.endOfDay(DateTime(_year, _month + 1, 0));
      reportTitle = '${AppStrings.monthlyReportTitle}: '
          '${DateFormatter.monthName(_month)} $_year';
    }

    final InventoryProvider inventory = context.read<InventoryProvider>();
    final AppSettings settings = context.read<SettingsProvider>().settings;

    await openPdfPreviewScreen(
      context,
      title: AppStrings.monthlyReportSection,
      fileName: _useCustomRange
          ? PdfFilenameHelper.periodReport(
              itemName: _periodItem?.name,
              fromDate: from,
              toDate: to,
            )
          : PdfFilenameHelper.monthlyReport(
              itemName: _periodItem?.name,
              year: _year,
              month: _month,
            ),
      pageFormat: PdfPageFormat.a4,
      buildPdf: () async {
        final List<InboundTransaction> inbound = await inventory
            .fetchInboundHistory(fromDate: from, toDate: to, itemId: _periodItem?.id);
        final List<OutboundTransaction> outbound = await inventory
            .fetchOutboundHistory(fromDate: from, toDate: to, itemId: _periodItem?.id);

        return _pdfService.generatePeriodReportPdf(
          title: reportTitle,
          fromDate: from,
          toDate: to,
          stockSummaries: inventory.stockSummaries,
          inboundList: inbound,
          outboundList: outbound,
          settings: settings,
          filterItem: _periodItem,
        );
      },
    );
  }

  Future<void> _openStatement() async {
    final Representative? representative = _selectedRepresentative;
    if (representative == null || representative.id == null) {
      _showMessage(AppStrings.selectRepresentative);
      return;
    }

    final RepresentativeProvider representatives =
        context.read<RepresentativeProvider>();
    final AppSettings settings = context.read<SettingsProvider>().settings;

    await openPdfPreviewScreen(
      context,
      title: AppStrings.statementReportSection,
      fileName: PdfFilenameHelper.representativeStatement(
        repName: representative.name,
        itemName: _statementItem?.name,
      ),
      pageFormat: PdfPageFormat.a4,
      buildPdf: () async {
        final RepresentativeStatementSummary summary =
            await representatives.getRepresentativeStatement(
          representative.id!,
          fromDate: _statementFrom == null
              ? null
              : DateFormatter.startOfDay(_statementFrom!),
          toDate: _statementTo == null
              ? null
              : DateFormatter.endOfDay(_statementTo!),
        );

        return _pdfService.generateRepresentativeStatementPdf(
          representative: representative,
          summary: summary,
          settings: settings,
          fromDate: _statementFrom,
          toDate: _statementTo,
          filterItem: _statementItem,
        );
      },
    );
  }

  void _showMessage(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------------------
  // منتقيات التاريخ — Date pickers
  // ---------------------------------------------------------------------------

  Future<void> _pickDailyDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dailyDate,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      helpText: AppStrings.chooseDate,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() => _dailyDate = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickCustomRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _customRange,
      helpText: AppStrings.choosePeriod,
      saveText: AppStrings.confirm,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() => _customRange = picked);
  }

  Future<void> _pickStatementDate({required bool isFrom}) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _statementFrom : _statementTo) ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      helpText: isFrom ? AppStrings.fromDate : AppStrings.toDate,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      if (isFrom) {
        _statementFrom = picked;
      } else {
        _statementTo = picked;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // البناء — Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.reports),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          const Text(
            AppStrings.reportsHubSubtitle,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          _buildDailyCard(),
          const SizedBox(height: 12),
          _buildPeriodCard(),
          const SizedBox(height: 12),
          _buildStatementCard(),
        ],
      ),
    );
  }

  Widget _buildDailyCard() {
    return _ReportCard(
      key: const Key('daily-report-card'),
      icon: Icons.today_outlined,
      title: AppStrings.dailyReportSection,
      hint: AppStrings.dailyReportHint,
      children: <Widget>[
        _ItemFilterField(
          key: const Key('daily-report-item'),
          items: context.watch<InventoryProvider>().items,
          value: _dailyItem,
          onChanged: (InventoryItem? value) =>
              setState(() => _dailyItem = value),
        ),
        const SizedBox(height: 12),
        _DateTile(
          key: const Key('daily-report-date'),
          label: AppStrings.reportDateLabel,
          value: DateFormatter.formatDateWithDay(_dailyDate),
          onTap: _pickDailyDate,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('daily-report-button'),
          onPressed: _openDailyReport,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text(AppStrings.previewPrintDaily),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodCard() {
    final List<int> years = <int>[
      for (int i = 0; i < 4; i++) DateTime.now().year - i,
    ];

    return _ReportCard(
      key: const Key('period-report-card'),
      icon: Icons.calendar_month_outlined,
      title: AppStrings.monthlyReportSection,
      hint: AppStrings.monthlyReportHint,
      children: <Widget>[
        _ItemFilterField(
          key: const Key('period-report-item'),
          items: context.watch<InventoryProvider>().items,
          value: _periodItem,
          onChanged: (InventoryItem? value) =>
              setState(() => _periodItem = value),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: DropdownButtonFormField<int>(
                key: const Key('report-month'),
                isExpanded: true,
                value: _month,
                decoration: const InputDecoration(
                  labelText: AppStrings.monthLabel,
                ),
                items: <DropdownMenuItem<int>>[
                  for (int month = 1; month <= 12; month++)
                    DropdownMenuItem<int>(
                      value: month,
                      child: Text(DateFormatter.monthName(month)),
                    ),
                ],
                onChanged: (int? value) {
                  if (value == null) {
                    return;
                  }
                  setState(() => _month = value);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                key: const Key('report-year'),
                isExpanded: true,
                value: _year,
                decoration: const InputDecoration(
                  labelText: AppStrings.yearLabel,
                ),
                items: <DropdownMenuItem<int>>[
                  for (final int year in years)
                    DropdownMenuItem<int>(
                      value: year,
                      child: Text(year.toString()),
                    ),
                ],
                onChanged: (int? value) {
                  if (value == null) {
                    return;
                  }
                  setState(() => _year = value);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SwitchListTile(
          key: const Key('report-custom-range'),
          contentPadding: EdgeInsets.zero,
          value: _useCustomRange,
          onChanged: (bool value) {
            setState(() {
              _useCustomRange = value;
              if (!value) {
                _customRange = null;
              }
            });
          },
          title: const Text(
            AppStrings.customPeriod,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          subtitle: const Text(
            AppStrings.customPeriodHint,
            style: TextStyle(fontSize: 11),
          ),
        ),
        if (_useCustomRange) ...<Widget>[
          _DateTile(
            key: const Key('report-custom-period'),
            label: AppStrings.periodLabel,
            value: _customRange == null
                ? AppStrings.choosePeriod
                : '${DateFormatter.formatDate(_customRange!.start)} — '
                    '${DateFormatter.formatDate(_customRange!.end)}',
            onTap: _pickCustomRange,
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('period-report-button'),
          onPressed: _openPeriodReport,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text(AppStrings.previewPrintMonthly),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
          ),
        ),
      ],
    );
  }

  Widget _buildStatementCard() {
    final RepresentativeProvider provider =
        context.watch<RepresentativeProvider>();
    final List<Representative> representatives = provider.allRepresentatives;

    return _ReportCard(
      key: const Key('statement-report-card'),
      icon: Icons.person_search_outlined,
      title: AppStrings.statementReportSection,
      hint: AppStrings.statementReportHint,
      children: <Widget>[
        if (representatives.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              AppStrings.noRepresentativesAvailable,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          )
        else
          DropdownButtonFormField<Representative>(
            key: const Key('statement-representative'),
            isExpanded: true,
            value: _selectedRepresentative,
            decoration: const InputDecoration(
              labelText: AppStrings.representativeLabel,
              hintText: AppStrings.selectRepresentative,
            ),
            items: representatives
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
            onChanged: (Representative? value) =>
                setState(() => _selectedRepresentative = value),
          ),
        const SizedBox(height: 10),
        _ItemFilterField(
          key: const Key('statement-report-item'),
          items: context.watch<InventoryProvider>().items,
          value: _statementItem,
          onChanged: (InventoryItem? value) =>
              setState(() => _statementItem = value),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _DateTile(
                key: const Key('statement-from-date'),
                label: AppStrings.fromDate,
                value: _statementFrom == null
                    ? AppStrings.allPeriods
                    : DateFormatter.formatDate(_statementFrom!),
                onTap: () => _pickStatementDate(isFrom: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DateTile(
                key: const Key('statement-to-date'),
                label: AppStrings.toDate,
                value: _statementTo == null
                    ? AppStrings.allPeriods
                    : DateFormatter.formatDate(_statementTo!),
                onTap: () => _pickStatementDate(isFrom: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('statement-report-button'),
          onPressed: representatives.isEmpty ? null : _openStatement,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text(AppStrings.previewPrintStatement),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
          ),
        ),
      ],
    );
  }
}

/// قائمة اختيار صنف واحد للتقارير (null = جميع الأصناف).
class _ItemFilterField extends StatelessWidget {
  const _ItemFilterField({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final List<InventoryItem> items;
  final InventoryItem? value;
  final ValueChanged<InventoryItem?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      value: value?.code,
      decoration: const InputDecoration(
        labelText: AppStrings.itemFilterLabel,
        prefixIcon: Icon(Icons.filter_alt_outlined),
      ),
      items: <DropdownMenuItem<String>>[
        const DropdownMenuItem<String>(
          value: null,
          child: Text(
            AppStrings.allItemsOption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        for (final InventoryItem item in items)
          DropdownMenuItem<String>(
            value: item.code,
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (String? code) {
        if (code == null) {
          onChanged(null);
          return;
        }
        for (final InventoryItem item in items) {
          if (item.code == code) {
            onChanged(item);
            return;
          }
        }
      },
    );
  }
}

/// بطاقة قسم تقرير واحدة.
class _ReportCard extends StatelessWidget {
  const _ReportCard({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hint,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// صف اختيار تاريخ (قابل للضغط).
class _DateTile extends StatelessWidget {
  const _DateTile({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.date_range_outlined,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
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
                  const SizedBox(height: 1),
                  Text(
                    value,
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
          ],
        ),
      ),
    );
  }
}
