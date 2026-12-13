import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/factory_info.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/app_settings_model.dart';
import '../models/inbound_transaction_model.dart';
import '../models/item_model.dart';
import '../models/outbound_transaction_model.dart';
import '../models/representative_model.dart';
import '../models/representative_statement_summary.dart';
import '../models/stock_summary_model.dart';

/// خدمة توليد ملفات PDF (PDF generation engine).
///
/// تُنتج نوعين من المستندات:
/// - **قسائم فردية A5:** سند استلام مخزني (وارد) وسند صرف مخزني (منصرف).
/// - **تقارير مجمّعة A4:** التقرير اليومي، تقرير فترة (شهري/مخصص)، وكشف
///   مسحوبات مندوب.
///
/// قواعد ثابتة:
/// - الخط العربي Cairo-Regular يُستخدم كـ `base` و`bold` معًا حتى لا يرجع
///   أي نص عربي إلى خط Helvetica (الذي لا يدعم العربية).
/// - كل محتوى الصفحة داخل اتجاه RTL، وأعمدة الجداول تُعرض من اليمين لليسار.
/// - التوقيع غير الرقمي يبقى مربعًا فارغًا بخط توقيع للتوقيع بالقلم.
/// - لا أرقام قسائم تلقائية ولا أكواد QR في هذه المرحلة.
class PdfService {
  PdfService({AssetBundle? assetBundle}) : _bundle = assetBundle ?? rootBundle;

  /// النسخة المشتركة المستخدمة في الواجهات.
  static final PdfService instance = PdfService();

  final AssetBundle _bundle;

  // تخزين مؤقت للخط والشعار حتى لا يُعاد تحميلهما مع كل مستند.
  static Future<pw.Font>? _fontFuture;
  static pw.Font? _cairoFont;
  static Future<pw.MemoryImage?>? _logoFuture;

  // ألوان هوية رواء داخل PDF (مأخوذة من [AppColors]).
  static final PdfColor _primary =
      PdfColor.fromInt(AppColors.primary.toARGB32());
  static final PdfColor _accent =
      PdfColor.fromInt(AppColors.accent.toARGB32());
  static final PdfColor _textPrimary =
      PdfColor.fromInt(AppColors.textPrimary.toARGB32());
  static final PdfColor _textSecondary =
      PdfColor.fromInt(AppColors.textSecondary.toARGB32());
  static final PdfColor _border = PdfColor.fromInt(AppColors.border.toARGB32());
  static final PdfColor _success =
      PdfColor.fromInt(AppColors.success.toARGB32());
  static final PdfColor _warning =
      PdfColor.fromInt(AppColors.warning.toARGB32());
  /// خلفية خانات العناوين في الجداول المحاسبية (`#EEF3FA`).
  static final PdfColor _labelTint = PdfColor.fromInt(0xFFEEF3FA);

  /// خلفية الصفوف المتناوبة في الجداول (`#F8FAFC`).
  static final PdfColor _zebraTint = PdfColor.fromInt(0xFFF8FAFC);

  /// هامش القسائم A5 (نظيف ومضبوط للطباعة).
  static const pw.EdgeInsets _voucherMargin = pw.EdgeInsets.all(16);

  /// هامش التقارير A4.
  static const pw.EdgeInsets _reportMargin =
      pw.EdgeInsets.fromLTRB(28, 22, 28, 26);

  // ---------------------------------------------------------------------------
  // القسائم الفردية A5 — Individual A5 vouchers
  // ---------------------------------------------------------------------------

  /// سند استلام مخزني (وارد) — صفحة A5 واحدة.
  Future<Uint8List> generateInboundVoucherPdf({
    required InboundTransaction transaction,
    required AppSettings settings,
  }) async {
    final pw.Document document =
        await _createDocument(AppStrings.inboundVoucherTitle);
    final pw.MemoryImage? logo = await _ensureLogo();
    final bool isPetrol = _isPetrolInbound(transaction);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        margin: _voucherMargin,
        textDirection: pw.TextDirection.rtl,
        build: (pw.Context context) => <pw.Widget>[
          _letterhead(settings: settings, logo: logo),
          _documentTitle(AppStrings.inboundVoucherTitle),
          _metadataGrid(<List<String>>[
            <String>[
              AppStrings.dateLabel,
              DateFormatter.formatDate(transaction.transactionDate),
            ],
            <String>[
              AppStrings.dayLabel,
              _dayName(transaction.dayName, transaction.transactionDate),
            ],
            <String>[
              AppStrings.timeLabel,
              DateFormatter.formatTime(transaction.transactionDate),
            ],
            <String>[
              AppStrings.selectItem,
              transaction.itemName ??
                  (isPetrol ? AppStrings.petrol : AppStrings.receiptBooks),
            ],
            <String>[AppStrings.delivererFromAdmin, transaction.deliveredBy],
            <String>[AppStrings.receiverKeeper, transaction.receivedBy],
          ]),
          pw.SizedBox(height: 9),
          _sectionLabel(AppStrings.quantityDetails),
          pw.SizedBox(height: 4),
          _rtlTable(
            headers: const <String>[
              AppStrings.summaryColumn,
              AppStrings.valueColumn,
            ],
            rows: isPetrol
                ? <List<String>>[
                    <String>[
                      AppStrings.petrolQuantityLabel,
                      NumberFormatter.liters(transaction.totalLiters),
                    ],
                  ]
                : <List<String>>[
                    <String>[
                      AppStrings.bookQuantityLabel,
                      NumberFormatter.books(transaction.bookQuantity),
                    ],
                    <String>[AppStrings.unitLabel, AppStrings.bookUnit],
                  ],
            columnWidths: const <int>[3, 2],
            totalsRow: isPetrol
                ? <String>[
                    AppStrings.totalRow,
                    NumberFormatter.liters(transaction.totalLiters),
                  ]
                : <String>[
                    AppStrings.totalRow,
                    '${NumberFormatter.count(transaction.bookQuantity)} '
                        '${AppStrings.bookUnit}',
                  ],
          ),
          if (_hasText(transaction.notes)) ...<pw.Widget>[
            pw.SizedBox(height: 8),
            _notesBox(transaction.notes!),
          ],
          pw.SizedBox(height: 14),
          _signaturesRow(
            rightLabel: AppStrings.delivererSignatureLabel,
            rightName: transaction.deliveredBy,
            rightSignature: transaction.delivererSignature,
            leftLabel: AppStrings.receiverKeeperSignatureLabel,
            leftName: transaction.receivedBy,
            leftSignature: transaction.receiverSignature,
          ),
          pw.SizedBox(height: 8),
          _footerNote(settings),
        ],
      ),
    );

    return document.save();
  }

  /// سند صرف مخزني (منصرف) — صفحة A5 واحدة.
  Future<Uint8List> generateOutboundVoucherPdf({
    required OutboundTransaction transaction,
    required AppSettings settings,
  }) async {
    final pw.Document document =
        await _createDocument(AppStrings.outboundVoucherTitle);
    final pw.MemoryImage? logo = await _ensureLogo();
    final bool isPetrol = _isPetrolOutbound(transaction);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        margin: _voucherMargin,
        textDirection: pw.TextDirection.rtl,
        build: (pw.Context context) => <pw.Widget>[
          _letterhead(settings: settings, logo: logo),
          _documentTitle(AppStrings.outboundVoucherTitle),
          _metadataGrid(<List<String>>[
            <String>[
              AppStrings.dateLabel,
              DateFormatter.formatDate(transaction.transactionDate),
            ],
            <String>[
              AppStrings.dayLabel,
              _dayName(transaction.dayName, transaction.transactionDate),
            ],
            <String>[
              AppStrings.timeLabel,
              DateFormatter.formatTime(transaction.transactionDate),
            ],
            <String>[
              AppStrings.adminOrderNumber,
              transaction.adminOrderNumber,
            ],
            <String>[
              AppStrings.selectItem,
              transaction.itemName ??
                  (isPetrol ? AppStrings.petrol : AppStrings.receiptBooks),
            ],
            <String>[
              AppStrings.representativeLabel,
              transaction.representativeNameSnapshot,
            ],
            <String>[AppStrings.delivererKeeper, transaction.deliveredBy],
          ]),
          pw.SizedBox(height: 9),
          _sectionLabel(AppStrings.quantityDetails),
          pw.SizedBox(height: 4),
          _rtlTable(
            headers: const <String>[
              AppStrings.summaryColumn,
              AppStrings.valueColumn,
            ],
            rows: isPetrol
                ? <List<String>>[
                    <String>[
                      AppStrings.petrolQuantityLabel,
                      NumberFormatter.liters(transaction.totalLiters),
                    ],
                  ]
                : <List<String>>[
                    <String>[
                      AppStrings.serialFromLabel,
                      NumberFormatter.count(transaction.serialFrom ?? 0),
                    ],
                    <String>[
                      AppStrings.serialToLabel,
                      NumberFormatter.count(transaction.serialTo ?? 0),
                    ],
                    <String>[
                      AppStrings.bookQuantityLabel,
                      NumberFormatter.books(transaction.bookQuantity),
                    ],
                  ],
            columnWidths: const <int>[3, 2],
            totalsRow: isPetrol
                ? <String>[
                    AppStrings.totalRow,
                    NumberFormatter.liters(transaction.totalLiters),
                  ]
                : <String>[
                    AppStrings.totalRow,
                    '${NumberFormatter.count(transaction.bookQuantity)} '
                        '${AppStrings.bookUnit}',
                  ],
          ),
          if (_hasText(transaction.notes)) ...<pw.Widget>[
            pw.SizedBox(height: 8),
            _notesBox(transaction.notes!),
          ],
          pw.SizedBox(height: 14),
          _signaturesRow(
            rightLabel: AppStrings.delivererKeeperSignatureLabel,
            rightName: transaction.deliveredBy,
            rightSignature: transaction.delivererSignature,
            leftLabel: AppStrings.receiverRepresentativeSignatureLabel,
            leftName: transaction.representativeNameSnapshot,
            leftSignature: transaction.receiverSignature,
          ),
          pw.SizedBox(height: 8),
          _footerNote(settings),
        ],
      ),
    );

    return document.save();
  }

  // ---------------------------------------------------------------------------
  // التقارير المجمّعة A4 — Consolidated A4 reports
  // ---------------------------------------------------------------------------

  /// التقرير اليومي A4: الأرصدة الحالية + وارد اليوم + منصرف اليوم.
  Future<Uint8List> generateDailyReportPdf({
    required DateTime date,
    required List<ItemStockSummary> stockSummaries,
    PetrolStockDetail? petrolDetail,
    required List<InboundTransaction> inboundList,
    required List<OutboundTransaction> outboundList,
    required AppSettings settings,
    InventoryItem? filterItem,
  }) async {
    final List<ItemStockSummary> summaries =
        _filterSummaries(stockSummaries, filterItem);
    final List<InboundTransaction> inbound =
        _filterInbound(inboundList, filterItem);
    final List<OutboundTransaction> outbound =
        _filterOutbound(outboundList, filterItem);
    final String title = _titleForItem(AppStrings.dailyReportTitle, filterItem);

    final pw.Document document = await _createDocument(title);
    final pw.MemoryImage? logo = await _ensureLogo();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: _reportMargin,
        textDirection: pw.TextDirection.rtl,
        header: (pw.Context context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: _letterhead(settings: settings, logo: logo, compact: true),
        ),
        footer: (pw.Context context) => _pageFooter(context),
        build: (pw.Context context) => <pw.Widget>[
          _reportTitle(
            title,
            _dateLine(date),
          ),
          _sectionLabel(AppStrings.stockSummarySection),
          pw.SizedBox(height: 4),
          _stockTable(summaries),
          pw.SizedBox(height: 12),
          _sectionLabel(AppStrings.inboundSection),
          pw.SizedBox(height: 4),
          _inboundTable(inbound, emptyMessage: AppStrings.noDailyInbound),
          pw.SizedBox(height: 12),
          _sectionLabel(AppStrings.outboundSection),
          pw.SizedBox(height: 4),
          _outboundTable(
            outbound,
            emptyMessage: AppStrings.noDailyOutbound,
          ),
        ],
      ),
    );

    return document.save();
  }

  /// تقرير فترة A4 (شهري أو مخصص): إجماليات الفترة + حركات الوارد والمنصرف.
  Future<Uint8List> generatePeriodReportPdf({
    required String title,
    required DateTime fromDate,
    required DateTime toDate,
    required List<ItemStockSummary> stockSummaries,
    required List<InboundTransaction> inboundList,
    required List<OutboundTransaction> outboundList,
    required AppSettings settings,
    InventoryItem? filterItem,
  }) async {
    final List<ItemStockSummary> summaries =
        _filterSummaries(stockSummaries, filterItem);
    final List<InboundTransaction> inbound =
        _filterInbound(inboundList, filterItem);
    final List<OutboundTransaction> outbound =
        _filterOutbound(outboundList, filterItem);
    final String reportTitle = _titleForItem(title, filterItem);

    final pw.Document document = await _createDocument(reportTitle);
    final pw.MemoryImage? logo = await _ensureLogo();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: _reportMargin,
        textDirection: pw.TextDirection.rtl,
        header: (pw.Context context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: _letterhead(settings: settings, logo: logo, compact: true),
        ),
        footer: (pw.Context context) => _pageFooter(context),
        build: (pw.Context context) => <pw.Widget>[
          _reportTitle(
            reportTitle,
            '${AppStrings.periodLabel}: '
            '${DateFormatter.formatDate(fromDate)} — '
            '${DateFormatter.formatDate(toDate)}',
          ),
          _sectionLabel(AppStrings.summaryTotalsSection),
          pw.SizedBox(height: 4),
          _periodSummaryBoxes(
            summaries: summaries,
            inboundList: inbound,
            outboundList: outbound,
          ),
          pw.SizedBox(height: 12),
          _sectionLabel(AppStrings.periodTotalsSection),
          pw.SizedBox(height: 4),
          _periodTotalsTable(
            stockSummaries: summaries,
            inboundList: inbound,
            outboundList: outbound,
          ),
          pw.SizedBox(height: 12),
          _sectionLabel(AppStrings.inboundSection),
          pw.SizedBox(height: 4),
          _inboundTable(inbound, emptyMessage: AppStrings.noPeriodInbound),
          pw.SizedBox(height: 12),
          _sectionLabel(AppStrings.outboundSection),
          pw.SizedBox(height: 4),
          _outboundTable(
            outbound,
            emptyMessage: AppStrings.noPeriodOutbound,
          ),
        ],
      ),
    );

    return document.save();
  }

  /// كشف مسحوبات مندوب A4: بيانات المندوب + الإجماليات + تفاصيل الحركات.
  Future<Uint8List> generateRepresentativeStatementPdf({
    required Representative representative,
    required RepresentativeStatementSummary summary,
    required AppSettings settings,
    DateTime? fromDate,
    DateTime? toDate,
    InventoryItem? filterItem,
  }) async {
    final String title = _titleForItem(
      AppStrings.representativeStatementTitle,
      filterItem,
    );
    final pw.Document document = await _createDocument(title);
    final pw.MemoryImage? logo = await _ensureLogo();

    final String periodText = (fromDate == null && toDate == null)
        ? AppStrings.allPeriods
        : (fromDate == null || toDate == null)
            ? DateFormatter.formatDate(fromDate ?? toDate!)
            : '${DateFormatter.formatDate(fromDate)} — '
                '${DateFormatter.formatDate(toDate)}';

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: _reportMargin,
        textDirection: pw.TextDirection.rtl,
        header: (pw.Context context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: _letterhead(settings: settings, logo: logo, compact: true),
        ),
        footer: (pw.Context context) => _pageFooter(context),
        build: (pw.Context context) => <pw.Widget>[
          _reportTitle(
            title,
            '${AppStrings.periodLabel}: $periodText',
          ),
          _representativeCard(representative),
          pw.SizedBox(height: 8),
          _sectionLabel(AppStrings.summaryTotalsSection),
          pw.SizedBox(height: 4),
          _statementSummaryBoxes(summary, filterItem),
          pw.SizedBox(height: 12),
          _sectionLabel(AppStrings.statementMovements),
          pw.SizedBox(height: 4),
          ..._statementTables(summary, filterItem),
        ],
      ),
    );

    return document.save();
  }

  // ---------------------------------------------------------------------------
  // المستند والخط — Document & fonts
  // ---------------------------------------------------------------------------

  Future<pw.Document> _createDocument(String title) async {
    final pw.ThemeData theme = await _pdfTheme();
    return pw.Document(
      theme: theme,
      title: title,
      author: AppStrings.appName,
      creator: AppStrings.appName,
    );
  }

  /// ثيم PDF بخط Cairo للعادي والعريض معًا (منع رجوع العربية إلى Helvetica).
  Future<pw.ThemeData> _pdfTheme() async {
    final pw.Font font = await _ensureFont();
    return pw.ThemeData.withFont(
      base: font,
      bold: font,
      italic: font,
      boldItalic: font,
    );
  }

  Future<pw.Font> _ensureFont() {
    return _fontFuture ??= _loadCairoFont();
  }

  Future<pw.Font> _loadCairoFont() async {
    if (_cairoFont != null) {
      return _cairoFont!;
    }
    final ByteData data = await _bundle.load(FactoryInfo.fontAsset);
    final pw.Font font = pw.Font.ttf(data);
    _cairoFont = font;
    return font;
  }

  Future<pw.MemoryImage?> _ensureLogo() {
    return _logoFuture ??= _loadLogo();
  }

  /// تحميل شعار رواء مع تراجع آمن (بدون شعار) إذا غاب الملف.
  Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final ByteData data = await _bundle.load(FactoryInfo.logoAsset);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // الترويسة الرسمية — Official letterhead
  // ---------------------------------------------------------------------------

  /// ترويسة مصنع رواء بثلاثة أعمدة: عربي (يمين)، شعار (وسط)، إنجليزي (يسار)،
  /// ثم خط فاصل أزرق يفصلها عن جسم المستند.
  pw.Widget _letterhead({
    required AppSettings settings,
    required pw.MemoryImage? logo,
    bool compact = false,
  }) {
    final double fontSize = compact ? 7.2 : 7.8;

    final pw.Widget arabicColumn = pw.Expanded(
      flex: 4,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            settings.factoryNameAr,
            style: pw.TextStyle(
              fontSize: fontSize + 0.8,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
          pw.Text(
            settings.factoryBranchAr,
            style: pw.TextStyle(fontSize: fontSize, color: _textPrimary),
          ),
          pw.Text(
            settings.factoryAddressAr,
            style: pw.TextStyle(fontSize: fontSize, color: _textPrimary),
          ),
          pw.Text(
            '${AppStrings.factoryPhone}: ${settings.factoryPhone} | '
            '${AppStrings.factoryMobile}: ${settings.factoryMobile}',
            style: pw.TextStyle(fontSize: fontSize, color: _textSecondary),
          ),
        ],
      ),
    );

    final pw.Widget centerColumn = pw.Expanded(
      flex: 3,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: <pw.Widget>[
          if (logo != null)
            pw.Image(
              logo,
              height: compact ? 26 : 34,
              fit: pw.BoxFit.contain,
            )
          else
            pw.SizedBox(height: compact ? 26 : 34),
          pw.SizedBox(height: 2),
          pw.Text(
            FactoryInfo.sloganSecondary,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _accent,
            ),
          ),
        ],
      ),
    );

    final pw.Widget englishColumn = pw.Expanded(
      flex: 4,
      child: pw.Directionality(
        textDirection: pw.TextDirection.ltr,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Text(
              _englishAddress(settings.factoryAddressEn),
              style: pw.TextStyle(fontSize: fontSize, color: _textPrimary),
            ),
            pw.Text(
              '${AppStrings.pdfTelePhone} ${settings.factoryPhone}',
              style: pw.TextStyle(fontSize: fontSize, color: _textPrimary),
            ),
            pw.Text(
              '${AppStrings.pdfMobilePhone} ${settings.factoryMobile}',
              style: pw.TextStyle(fontSize: fontSize, color: _textPrimary),
            ),
            pw.Text(
              '${AppStrings.pdfPoBox} ${settings.factoryPoBox}',
              style: pw.TextStyle(fontSize: fontSize, color: _textSecondary),
            ),
          ],
        ),
      ),
    );

    // إطار محاسبي رسمي حول الترويسة + خطا تمييز سفليان.
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(7, 5, 7, 5),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _primary, width: 0.9),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: <pw.Widget>[
              arabicColumn,
              pw.SizedBox(width: 8),
              centerColumn,
              pw.SizedBox(width: 8),
              englishColumn,
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Container(height: 1.4, color: _primary),
          pw.SizedBox(height: 1.5),
          pw.Container(height: 0.5, color: _accent),
        ],
      ),
    );
  }

  /// العنوان الإنجليزي وحده (يُفصَل عن أرقام الهاتف إن كانت مدمجة في السطر).
  static String _englishAddress(String raw) {
    final String first = raw.split('|').first.trim();
    return first.isEmpty ? raw : first;
  }

  // ---------------------------------------------------------------------------
  // مكوّنات مشتركة — Shared blocks
  // ---------------------------------------------------------------------------

  /// شريط عنوان المستند المحاسبي (محدّد وخلفية ملوّنة خفيفة).
  pw.Widget _documentTitle(String title, {String? subtitle}) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 8, bottom: 7),
      padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      decoration: pw.BoxDecoration(
        color: _labelTint,
        border: pw.Border.all(color: _primary, width: 0.8),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: <pw.Widget>[
          pw.Text(
            title,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 12.5,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
          if (_hasText(subtitle)) ...<pw.Widget>[
            pw.SizedBox(height: 1),
            pw.Text(
              subtitle!,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 8, color: _textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _reportTitle(String title, String subtitle) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      decoration: pw.BoxDecoration(
        color: _labelTint,
        border: pw.Border.all(color: _primary, width: 0.8),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: <pw.Widget>[
          pw.Text(
            title,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            subtitle,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 8.5, color: _textSecondary),
          ),
        ],
      ),
    );
  }

  /// شبكة بيانات المستند (مفتاح/قيمة) داخل جدول محاسبي محدّد،
  /// خانة العنوان بخلفية فاتحة (`#EEF3FA`) والقيمة بخط عريض.
  pw.Widget _metadataGrid(List<List<String>> pairs) {
    final List<pw.TableRow> rows = <pw.TableRow>[];
    for (int i = 0; i < pairs.length; i += 2) {
      final List<String> first = pairs[i];
      final List<String>? second = i + 1 < pairs.length ? pairs[i + 1] : null;
      rows.add(
        pw.TableRow(
          children: <pw.Widget>[
            _metaLabel(first[0]),
            _metaValue(first[1]),
            if (second != null) ...<pw.Widget>[
              _metaLabel(second[0]),
              _metaValue(second[1]),
            ] else ...<pw.Widget>[
              _metaLabel(''),
              _metaValue(''),
            ],
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(2),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(2),
        3: pw.FlexColumnWidth(3),
      },
      children: rows,
    );
  }

  pw.Widget _metaLabel(String text) {
    return pw.Container(
      color: _labelTint,
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: pw.FontWeight.bold,
          color: _textSecondary,
        ),
      ),
    );
  }

  pw.Widget _metaValue(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
      child: pw.Text(
        text.trim().isEmpty ? '—' : text,
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(
          fontSize: 8.2,
          fontWeight: pw.FontWeight.bold,
          color: _textPrimary,
        ),
      ),
    );
  }

  pw.Widget _sectionLabel(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: pw.BoxDecoration(
        color: _tint(_primary, 0.08),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: _primary,
        ),
      ),
    );
  }

  pw.Widget _notesBox(String notes) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border, width: 0.5),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            AppStrings.notes,
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _textSecondary,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            notes.trim(),
            style: pw.TextStyle(fontSize: 8.5, color: _textPrimary),
          ),
        ],
      ),
    );
  }

  /// مربعا التوقيع جنبًا إلى جنب: اليمين ثم اليسار.
  pw.Widget _signaturesRow({
    required String rightLabel,
    required String rightName,
    required Uint8List? rightSignature,
    required String leftLabel,
    required String leftName,
    required Uint8List? leftSignature,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Expanded(
          child: _signatureBox(
            label: rightLabel,
            name: rightName,
            signature: rightSignature,
          ),
        ),
        pw.SizedBox(width: 10),
        pw.Expanded(
          child: _signatureBox(
            label: leftLabel,
            name: leftName,
            signature: leftSignature,
          ),
        ),
      ],
    );
  }

  pw.Widget _signatureBox({
    required String label,
    required String name,
    required Uint8List? signature,
  }) {
    final pw.MemoryImage? image = _safeImage(signature);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Container(
          height: 54,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _textSecondary, width: 0.7),
            borderRadius: pw.BorderRadius.circular(3),
          ),
          child: image == null
              ? pw.Align(
                  alignment: pw.Alignment.bottomCenter,
                  child: pw.Container(
                    height: 0.6,
                    margin: const pw.EdgeInsets.only(
                      left: 10,
                      right: 10,
                      bottom: 10,
                    ),
                    color: _border,
                  ),
                )
              : pw.Padding(
                  padding: const pw.EdgeInsets.all(3),
                  child: pw.Image(image, fit: pw.BoxFit.contain, height: 46),
                ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          label,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: _textPrimary,
          ),
        ),
        if (name.trim().isNotEmpty)
          pw.Text(
            name.trim(),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 7.5, color: _textSecondary),
          ),
      ],
    );
  }

  pw.Widget _footerNote(AppSettings settings) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Text(
          '${AppStrings.generatedBy}: ${settings.warehouseKeeperName}',
          style: pw.TextStyle(fontSize: 7, color: _textSecondary),
        ),
        pw.Text(
          DateFormatter.formatDateTime(DateTime.now()),
          style: pw.TextStyle(fontSize: 7, color: _textSecondary),
        ),
      ],
    );
  }

  /// تذييل محاسبي على كل صفحة A4: اسم النظام وتاريخ الطباعة يمينًا،
  /// ورقم الصفحة يسارًا.
  pw.Widget _pageFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 4),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _primary, width: 0.6)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(
            '${AppStrings.printedBySystem} | '
            '${AppStrings.printDateLabel}: '
            '${DateFormatter.formatDateTime(DateTime.now())}',
            style: pw.TextStyle(fontSize: 6.8, color: _textSecondary),
          ),
          pw.Text(
            '${AppStrings.pdfPage} ${context.pageNumber} '
            '${AppStrings.pdfOf} ${context.pagesCount}',
            style: pw.TextStyle(
              fontSize: 6.8,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // جداول التقارير — Report tables
  // ---------------------------------------------------------------------------

  pw.Widget _stockTable(List<ItemStockSummary> summaries) {
    final List<List<String>> rows = summaries
        .map(
          (ItemStockSummary summary) => <String>[
            summary.itemName,
            '${NumberFormatter.quantity(summary.totalInbound)} '
                '${summary.unit}',
            '${NumberFormatter.quantity(summary.totalOutbound)} '
                '${summary.unit}',
            '${NumberFormatter.quantity(summary.remainingBalance)} '
                '${summary.unit}',
            NumberFormatter.quantity(summary.minStockThreshold),
          ],
        )
        .toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        _rtlTable(
          headers: const <String>[
            AppStrings.itemColumn,
            AppStrings.totalInboundColumn,
            AppStrings.totalOutboundColumn,
            AppStrings.remainingColumn,
            AppStrings.thresholdColumn,
          ],
          rows: rows,
          columnWidths: const <int>[4, 3, 3, 3, 2],
        ),
      ],
    );
  }

  pw.Widget _periodTotalsTable({
    required List<ItemStockSummary> stockSummaries,
    required List<InboundTransaction> inboundList,
    required List<OutboundTransaction> outboundList,
  }) {
    final List<List<String>> rows = <List<String>>[];

    for (final ItemStockSummary summary in stockSummaries) {
      double inboundTotal = 0;
      for (final InboundTransaction transaction in inboundList) {
        if (transaction.itemCode == summary.itemCode) {
          inboundTotal += _inboundQuantity(transaction);
        }
      }
      double outboundTotal = 0;
      for (final OutboundTransaction transaction in outboundList) {
        if (transaction.itemCode == summary.itemCode) {
          outboundTotal += _outboundQuantity(transaction);
        }
      }

      rows.add(<String>[
        summary.itemName,
        '${NumberFormatter.quantity(inboundTotal)} ${summary.unit}',
        '${NumberFormatter.quantity(outboundTotal)} ${summary.unit}',
        '${NumberFormatter.quantity(summary.remainingBalance)} '
            '${summary.unit}',
      ]);
    }

    return _rtlTable(
      headers: const <String>[
        AppStrings.itemColumn,
        AppStrings.totalInboundColumn,
        AppStrings.totalOutboundColumn,
        AppStrings.remainingColumn,
      ],
      rows: rows,
      columnWidths: const <int>[4, 3, 3, 3],
    );
  }

  pw.Widget _inboundTable(
    List<InboundTransaction> transactions, {
    required String emptyMessage,
  }) {
    if (transactions.isEmpty) {
      return _emptyTableMessage(emptyMessage);
    }

    final List<List<String>> rows = transactions
        .map(
          (InboundTransaction transaction) => <String>[
            DateFormatter.formatDate(transaction.transactionDate),
            DateFormatter.formatTime(transaction.transactionDate),
            transaction.itemName ?? '—',
            _inboundQuantityLabel(transaction),
            transaction.deliveredBy,
            transaction.receivedBy,
            (transaction.notes ?? '').trim(),
          ],
        )
        .toList();

    double total = 0;
    bool allPetrol = true;
    for (final InboundTransaction transaction in transactions) {
      total += _inboundQuantity(transaction);
      if (!_isPetrolInbound(transaction)) {
        allPetrol = false;
      }
    }

    return _rtlTable(
      headers: const <String>[
        AppStrings.dateLabel,
        AppStrings.timeColumn,
        AppStrings.itemColumn,
        AppStrings.quantityColumn,
        AppStrings.delivererFromAdmin,
        AppStrings.receiverKeeper,
        AppStrings.notesColumn,
      ],
      rows: rows,
      columnWidths: const <int>[2, 2, 3, 2, 3, 3, 3],
      fontSize: 6.8,
      rightAligned: true,
      totalsRow: <String>[
        AppStrings.totalRow,
        '',
        '',
        allPetrol
            ? NumberFormatter.liters(total)
            : '${NumberFormatter.quantity(total)} ${AppStrings.bookUnit}',
        '',
        '',
        '',
      ],
    );
  }

  pw.Widget _outboundTable(
    List<OutboundTransaction> transactions, {
    required String emptyMessage,
  }) {
    if (transactions.isEmpty) {
      return _emptyTableMessage(emptyMessage);
    }

    final List<List<String>> rows = transactions
        .map(
          (OutboundTransaction transaction) => <String>[
            DateFormatter.formatDate(transaction.transactionDate),
            DateFormatter.formatTime(transaction.transactionDate),
            transaction.representativeNameSnapshot,
            transaction.itemName ?? '—',
            transaction.adminOrderNumber,
            _outboundQuantityLabel(transaction),
            (transaction.notes ?? '').trim(),
          ],
        )
        .toList();

    double total = 0;
    bool allPetrol = true;
    for (final OutboundTransaction transaction in transactions) {
      total += _outboundQuantity(transaction);
      if (!_isPetrolOutbound(transaction)) {
        allPetrol = false;
      }
    }

    return _rtlTable(
      headers: const <String>[
        AppStrings.dateLabel,
        AppStrings.timeColumn,
        AppStrings.representativeLabel,
        AppStrings.itemColumn,
        AppStrings.adminOrderNumber,
        AppStrings.quantityColumn,
        AppStrings.notesColumn,
      ],
      rows: rows,
      columnWidths: const <int>[2, 2, 3, 3, 2, 3, 3],
      fontSize: 6.8,
      rightAligned: true,
      totalsRow: <String>[
        AppStrings.totalRow,
        '',
        '',
        '',
        '',
        allPetrol
            ? NumberFormatter.liters(total)
            : '${NumberFormatter.quantity(total)} ${AppStrings.bookUnit}',
        '',
      ],
    );
  }

  pw.Widget _emptyTableMessage(String message) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border, width: 0.5),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Text(
        message,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 8, color: _textSecondary),
      ),
    );
  }

  /// جدول باتجاه RTL: العمود الأول في القائمة يظهر في أقصى اليمين.
  pw.Widget _rtlTable({
    required List<String> headers,
    required List<List<String>> rows,
    List<int>? columnWidths,
    double fontSize = 7.5,
    List<String>? totalsRow,
    bool rightAligned = false,
  }) {
    final int columnCount = headers.length;
    final List<int> widths =
        columnWidths ?? List<int>.filled(columnCount, 1);

    // عكس الأعمدة لأن محرّك الجداول في pdf يرتّبها من اليسار لليمين دائمًا.
    final List<String> displayHeaders = headers.reversed.toList();
    final Map<int, pw.TableColumnWidth> pdfWidths =
        <int, pw.TableColumnWidth>{
      for (int i = 0; i < columnCount; i++)
        i: pw.FlexColumnWidth(widths[columnCount - 1 - i].toDouble()),
    };

    final pw.TextStyle headerStyle = pw.TextStyle(
      fontSize: fontSize,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    );
    final pw.TextStyle cellStyle = pw.TextStyle(
      fontSize: fontSize,
      color: _textPrimary,
    );

    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: pw.BoxDecoration(color: _primary),
        children: displayHeaders
            .map(
              (String header) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 3,
                ),
                child: pw.Text(
                  header,
                  textAlign: pw.TextAlign.center,
                  style: headerStyle,
                ),
              ),
            )
            .toList(),
      ),
    ];

    final pw.TextAlign cellAlign =
        rightAligned ? pw.TextAlign.right : pw.TextAlign.center;

    for (int rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      final List<String> row = rows[rowIndex].reversed.toList();
      tableRows.add(
        pw.TableRow(
          decoration: rowIndex.isOdd
              ? pw.BoxDecoration(color: _zebraTint)
              : null,
          children: row
              .map(
                (String cell) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  child: pw.Text(
                    cell.isEmpty ? '—' : cell,
                    textAlign: cellAlign,
                    style: cellStyle,
                  ),
                ),
              )
              .toList(),
        ),
      );
    }

    // صف الإجمالي: خلفية زرقاء فاتحة ونص عريض في آخر الجدول.
    final List<String>? totals = totalsRow;
    if (totals != null && totals.length == columnCount) {
      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _labelTint),
          children: totals.reversed
              .map(
                (String cell) => pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: _primary, width: 0.8),
                    ),
                  ),
                  child: pw.Text(
                    cell.isEmpty ? '—' : cell,
                    textAlign: cellAlign,
                    style: cellStyle.copyWith(
                      fontWeight: pw.FontWeight.bold,
                      color: _primary,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.5),
      columnWidths: pdfWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: tableRows,
    );
  }

  pw.Widget _representativeCard(Representative representative) {
    final List<String> lines = <String>[
      '${AppStrings.representativeName}: ${representative.name}',
      if (_hasText(representative.phone))
        '${AppStrings.phone}: ${representative.phone!.trim()}',
      if (_hasText(representative.routeOrVehicle))
        '${AppStrings.routeOrVehicle}: '
            '${representative.routeOrVehicle!.trim()}',
    ];

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(7),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border, width: 0.5),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Wrap(
        spacing: 14,
        runSpacing: 3,
        children: lines
            .map(
              (String line) => pw.Text(
                line,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  color: _textPrimary,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  /// إجماليات كشف المندوب: أربعة صناديق لجميع الأصناف، أو صندوق واحد
  /// للصنف المفلتر.
  pw.Widget _statementSummaryBoxes(
    RepresentativeStatementSummary summary,
    InventoryItem? filterItem,
  ) {
    if (filterItem != null) {
      if (filterItem.isPetrol) {
        return _totalBox(
          AppStrings.totalLitersRow,
          NumberFormatter.liters(
            _petrolLitersIn(summary.transactions, filterItem),
          ),
          _warning,
        );
      }
      return _totalBox(
        AppStrings.totalBooksRow,
        '${NumberFormatter.count(_booksIn(summary.transactions, filterItem))} '
        '${AppStrings.bookUnit}',
        _primary,
      );
    }

    final List<pw.Widget> boxes = <pw.Widget>[
      _totalBox(
        AppStrings.receiptBooksShort,
        '${NumberFormatter.count(summary.totalReceiptBooks)} '
        '${AppStrings.bookUnit}',
        _primary,
      ),
      _totalBox(
        AppStrings.invoiceBooksShort,
        '${NumberFormatter.count(summary.totalInvoiceBooks)} '
        '${AppStrings.bookUnit}',
        _accent,
      ),
      _totalBox(
        AppStrings.petrolLitersShort,
        NumberFormatter.liters(summary.totalPetrolLiters),
        _warning,
      ),
      _totalBox(
        AppStrings.totalBooksLabel,
        '${NumberFormatter.count(summary.totalBooks)} ${AppStrings.bookUnit}',
        _success,
      ),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Row(
          children: <pw.Widget>[
            pw.Expanded(child: boxes[0]),
            pw.SizedBox(width: 6),
            pw.Expanded(child: boxes[1]),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          children: <pw.Widget>[
            pw.Expanded(child: boxes[2]),
            pw.SizedBox(width: 6),
            pw.Expanded(child: boxes[3]),
          ],
        ),
      ],
    );
  }

  /// جداول كشف المندوب: جدول واحد للصنف المفلتر، أو جدول لكل صنف
  /// عند عرض جميع الأصناف.
  List<pw.Widget> _statementTables(
    RepresentativeStatementSummary summary,
    InventoryItem? filterItem,
  ) {
    if (filterItem != null) {
      final List<OutboundTransaction> transactions =
          _filterOutbound(summary.transactions, filterItem);
      if (transactions.isEmpty) {
        return <pw.Widget>[
          _emptyTableMessage(AppStrings.noStatementOutbound),
        ];
      }
      return <pw.Widget>[
        _sectionLabel(filterItem.name),
        pw.SizedBox(height: 4),
        _statementTableFor(transactions),
      ];
    }

    final List<pw.Widget> widgets = <pw.Widget>[];
    const List<String> codes = <String>[
      InventoryItem.receiptBooksCode,
      InventoryItem.invoiceBooksCode,
      InventoryItem.petrolCode,
    ];
    for (final String code in codes) {
      final List<OutboundTransaction> transactions = summary.transactions
          .where((OutboundTransaction t) => t.itemCode == code)
          .toList();
      if (transactions.isEmpty) {
        continue;
      }
      if (widgets.isNotEmpty) {
        widgets.add(pw.SizedBox(height: 10));
      }
      widgets.add(
        _sectionLabel(transactions.first.itemName ?? _fallbackItemName(code)),
      );
      widgets.add(pw.SizedBox(height: 4));
      widgets.add(_statementTableFor(transactions));
    }

    if (widgets.isEmpty) {
      return <pw.Widget>[
        _emptyTableMessage(AppStrings.noStatementOutbound),
      ];
    }
    return widgets;
  }

  pw.Widget _statementTableFor(List<OutboundTransaction> transactions) {
    final OutboundTransaction first = transactions.first;
    final bool isPetrol = first.itemCode == InventoryItem.petrolCode ||
        (first.itemCode == null && first.totalLiters > 0);
    return isPetrol
        ? _statementPetrolTable(transactions)
        : _statementBooksTable(transactions);
  }

  /// جدول مسحوبات الدفاتر: نطاق الأرقام وعدد الدفاتر.
  pw.Widget _statementBooksTable(List<OutboundTransaction> transactions) {
    int totalBooks = 0;
    final List<List<String>> rows = <List<String>>[];
    for (int i = 0; i < transactions.length; i++) {
      final OutboundTransaction transaction = transactions[i];
      totalBooks += transaction.bookQuantity;
      rows.add(<String>[
        '${i + 1}',
        _dateAndDay(transaction.transactionDate, transaction.dayName),
        transaction.adminOrderNumber,
        '${transaction.serialFrom ?? 0}',
        '${transaction.serialTo ?? 0}',
        NumberFormatter.count(transaction.bookQuantity),
        (transaction.notes ?? '').trim(),
      ]);
    }

    return _rtlTable(
      headers: const <String>[
        AppStrings.serialNumberColumn,
        AppStrings.dateAndDayColumn,
        AppStrings.adminOrderNumber,
        AppStrings.serialFromLabel,
        AppStrings.serialToLabel,
        AppStrings.booksCountColumn,
        AppStrings.notesColumn,
      ],
      rows: rows,
      columnWidths: const <int>[1, 3, 3, 2, 2, 2, 3],
      fontSize: 6.8,
      rightAligned: true,
      totalsRow: <String>[
        AppStrings.totalBooksRow,
        '',
        '',
        '',
        '',
        '${NumberFormatter.count(totalBooks)} ${AppStrings.bookUnit}',
        '',
      ],
    );
  }

  /// جدول مسحوبات البترول: الكمية باللتر فقط.
  pw.Widget _statementPetrolTable(List<OutboundTransaction> transactions) {
    double totalLiters = 0;
    final List<List<String>> rows = <List<String>>[];
    for (int i = 0; i < transactions.length; i++) {
      final OutboundTransaction transaction = transactions[i];
      totalLiters += transaction.totalLiters;
      rows.add(<String>[
        '${i + 1}',
        _dateAndDay(transaction.transactionDate, transaction.dayName),
        transaction.adminOrderNumber,
        NumberFormatter.liters(transaction.totalLiters),
        transaction.deliveredBy,
        (transaction.notes ?? '').trim(),
      ]);
    }

    return _rtlTable(
      headers: const <String>[
        AppStrings.serialNumberColumn,
        AppStrings.dateAndDayColumn,
        AppStrings.adminOrderNumber,
        AppStrings.petrolQuantityLabel,
        AppStrings.delivererKeeper,
        AppStrings.notesColumn,
      ],
      rows: rows,
      columnWidths: const <int>[1, 3, 3, 2, 3, 3],
      fontSize: 6.8,
      rightAligned: true,
      totalsRow: <String>[
        AppStrings.totalLitersRow,
        '',
        '',
        NumberFormatter.liters(totalLiters),
        '',
        '',
      ],
    );
  }

  /// صناديق ملخص الفترة: إجمالي الوارد والمنصرف والرصيد الحالي.
  pw.Widget _periodSummaryBoxes({
    required List<ItemStockSummary> summaries,
    required List<InboundTransaction> inboundList,
    required List<OutboundTransaction> outboundList,
  }) {
    double inboundTotal = 0;
    for (final InboundTransaction transaction in inboundList) {
      inboundTotal += _inboundQuantity(transaction);
    }
    double outboundTotal = 0;
    for (final OutboundTransaction transaction in outboundList) {
      outboundTotal += _outboundQuantity(transaction);
    }
    double remainingTotal = 0;
    for (final ItemStockSummary summary in summaries) {
      remainingTotal += summary.remainingBalance;
    }

    final String unit = summaries.length == 1
        ? summaries.first.unit
        : '';

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Expanded(
          child: _totalBox(
            AppStrings.totalInboundColumn,
            '${NumberFormatter.quantity(inboundTotal)} $unit'.trim(),
            _success,
          ),
        ),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: _totalBox(
            AppStrings.totalOutboundColumn,
            '${NumberFormatter.quantity(outboundTotal)} $unit'.trim(),
            _warning,
          ),
        ),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: _totalBox(
            AppStrings.remainingColumn,
            '${NumberFormatter.quantity(remainingTotal)} $unit'.trim(),
            _primary,
          ),
        ),
      ],
    );
  }

  static String _fallbackItemName(String code) {
    switch (code) {
      case InventoryItem.receiptBooksCode:
        return AppStrings.receiptBooks;
      case InventoryItem.invoiceBooksCode:
        return AppStrings.creditInvoiceBooks;
      default:
        return AppStrings.petrol;
    }
  }

  static String _dateAndDay(DateTime date, String dayName) {
    return '${DateFormatter.formatDate(date)} - '
        '${dayName.trim().isEmpty ? DateFormatter.dayName(date) : dayName}';
  }

  static double _petrolLitersIn(
    List<OutboundTransaction> transactions,
    InventoryItem item,
  ) {
    double total = 0;
    for (final OutboundTransaction transaction in transactions) {
      if (transaction.itemCode == item.code) {
        total += transaction.totalLiters;
      }
    }
    return total;
  }

  static int _booksIn(
    List<OutboundTransaction> transactions,
    InventoryItem item,
  ) {
    int total = 0;
    for (final OutboundTransaction transaction in transactions) {
      if (transaction.itemCode == item.code) {
        total += transaction.bookQuantity;
      }
    }
    return total;
  }

  // ---------------------------------------------------------------------------
  // تصفية حسب الصنف — Per-item filtering
  // ---------------------------------------------------------------------------

  static List<ItemStockSummary> _filterSummaries(
    List<ItemStockSummary> summaries,
    InventoryItem? item,
  ) {
    if (item == null) {
      return summaries;
    }
    return summaries
        .where((ItemStockSummary s) => s.itemCode == item.code)
        .toList();
  }

  static List<InboundTransaction> _filterInbound(
    List<InboundTransaction> transactions,
    InventoryItem? item,
  ) {
    if (item == null) {
      return transactions;
    }
    return transactions
        .where(
          (InboundTransaction t) =>
              t.itemCode == item.code ||
              (t.itemCode == null && t.itemId == item.id),
        )
        .toList();
  }

  static List<OutboundTransaction> _filterOutbound(
    List<OutboundTransaction> transactions,
    InventoryItem? item,
  ) {
    if (item == null) {
      return transactions;
    }
    return transactions
        .where(
          (OutboundTransaction t) =>
              t.itemCode == item.code ||
              (t.itemCode == null && t.itemId == item.id),
        )
        .toList();
  }

  /// يضيف اسم الصنف إلى عنوان التقرير عند التصفية.
  static String _titleForItem(String title, InventoryItem? item) {
    return item == null ? title : '$title - ${item.name}';
  }

  pw.Widget _totalBox(String label, String value, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: pw.BoxDecoration(
        color: _tint(color, 0.07),
        border: pw.Border.all(color: color, width: 0.6),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 7.5, color: _textSecondary),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // مساعدات — Helpers
  // ---------------------------------------------------------------------------

  static bool _isPetrolInbound(InboundTransaction transaction) {
    if (transaction.itemCode != null) {
      return transaction.itemCode == InventoryItem.petrolCode;
    }
    return transaction.totalLiters > 0;
  }

  static bool _isPetrolOutbound(OutboundTransaction transaction) {
    if (transaction.itemCode != null) {
      return transaction.itemCode == InventoryItem.petrolCode;
    }
    return transaction.totalLiters > 0 || transaction.serialFrom == null;
  }

  static double _inboundQuantity(InboundTransaction transaction) {
    return _isPetrolInbound(transaction)
        ? transaction.totalLiters
        : transaction.bookQuantity.toDouble();
  }

  static double _outboundQuantity(OutboundTransaction transaction) {
    return _isPetrolOutbound(transaction)
        ? transaction.totalLiters
        : transaction.bookQuantity.toDouble();
  }

  static String _inboundQuantityLabel(InboundTransaction transaction) {
    if (_isPetrolInbound(transaction)) {
      return NumberFormatter.liters(transaction.totalLiters);
    }
    return NumberFormatter.books(transaction.bookQuantity);
  }

  static String _outboundQuantityLabel(OutboundTransaction transaction) {
    if (_isPetrolOutbound(transaction)) {
      return NumberFormatter.liters(transaction.totalLiters);
    }
    final String range =
        '${transaction.serialFrom ?? 0} - ${transaction.serialTo ?? 0}';
    return '$range (${NumberFormatter.books(transaction.bookQuantity)})';
  }

  static String _dayName(String stored, DateTime date) {
    return stored.trim().isEmpty ? DateFormatter.dayName(date) : stored;
  }

  static String _dateLine(DateTime date) {
    return '${DateFormatter.formatDateWithDay(date)} — '
        '${DateFormatter.formatTime(DateTime.now())}';
  }

  static bool _hasText(String? value) => (value ?? '').trim().isNotEmpty;

  /// لون فاتح مشتق من لون أساسي (بديل `withAlpha` غير المتوفر في PDF).
  static PdfColor _tint(PdfColor base, double alpha) {
    return PdfColor(base.red, base.green, base.blue, alpha);
  }

  /// طابع زمني قصير لاسم ملف PDF: `20261209`.
  static String fileStamp(DateTime date) {
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '${date.year}$month$day';
  }

  /// صورة توقيع آمنة: تُرجع null إذا كانت البيانات غائبة أو غير صالحة.
  static pw.MemoryImage? _safeImage(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      return null;
    }
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }
}
