import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/number_formatter.dart';
import '../models/inbound_transaction_model.dart';
import '../models/outbound_transaction_model.dart';
import '../providers/settings_provider.dart';
import '../screens/pdf_preview_screen.dart';
import '../services/pdf_service.dart';

/// يفتح ورقة تفاصيل حركة وارد من أسفل الشاشة.
Future<void> showInboundDetailsSheet(
  BuildContext context,
  InboundTransaction transaction,
) {
  return _showSheet(
    context,
    child: _InboundDetails(transaction: transaction),
    signatureDeliverer: transaction.delivererSignature,
    signatureReceiver: transaction.receiverSignature,
    delivererLabel: AppStrings.delivererSignatureLabel,
    receiverLabel: AppStrings.receiverSignatureLabel,
    onPrintPdf: (BuildContext sheetContext) => openPdfPreviewScreen(
      sheetContext,
      title: AppStrings.inboundVoucherTitle,
      fileName:
          'inbound_voucher_${PdfService.fileStamp(transaction.transactionDate)}'
          '.pdf',
      pageFormat: PdfPageFormat.a5,
      buildPdf: () => PdfService.instance.generateInboundVoucherPdf(
        transaction: transaction,
        settings: context.read<SettingsProvider>().settings,
      ),
    ),
  );
}

/// يفتح ورقة تفاصيل حركة منصرف من أسفل الشاشة.
Future<void> showOutboundDetailsSheet(
  BuildContext context,
  OutboundTransaction transaction,
) {
  return _showSheet(
    context,
    child: _OutboundDetails(transaction: transaction),
    signatureDeliverer: transaction.delivererSignature,
    signatureReceiver: transaction.receiverSignature,
    delivererLabel: AppStrings.delivererKeeperSignatureLabel,
    receiverLabel: AppStrings.receiverRepresentativeSignatureLabel,
    onPrintPdf: (BuildContext sheetContext) => openPdfPreviewScreen(
      sheetContext,
      title: AppStrings.outboundVoucherTitle,
      fileName:
          'outbound_voucher_${PdfService.fileStamp(transaction.transactionDate)}'
          '.pdf',
      pageFormat: PdfPageFormat.a5,
      buildPdf: () => PdfService.instance.generateOutboundVoucherPdf(
        transaction: transaction,
        settings: context.read<SettingsProvider>().settings,
      ),
    ),
  );
}

Future<void> _showSheet(
  BuildContext context, {
  required Widget child,
  required Uint8List? signatureDeliverer,
  required Uint8List? signatureReceiver,
  required String delivererLabel,
  required String receiverLabel,
  required Future<void> Function(BuildContext sheetContext) onPrintPdf,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.background,
    builder: (BuildContext sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (BuildContext _, ScrollController controller) {
          return SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  AppStrings.transactionDetails,
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                ),
                const SizedBox(height: 12),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: child,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const _SectionLabel(AppStrings.signaturesOptional),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: _SignaturePreview(
                                label: delivererLabel,
                                signature: signatureDeliverer,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SignaturePreview(
                                label: receiverLabel,
                                signature: signatureReceiver,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('details-print-pdf'),
                  onPressed: () => onPrintPdf(sheetContext),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text(AppStrings.printPdfA5),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// تفاصيل حركة وارد.
class _InboundDetails extends StatelessWidget {
  const _InboundDetails({required this.transaction});

  final InboundTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final bool isPetrol = transaction.itemCode == 'petrol';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _DetailRow(
          label: AppStrings.selectItem,
          value: transaction.itemName ?? '—',
        ),
        if (isPetrol) ...<Widget>[
          _DetailRow(
            label: AppStrings.cans20Label,
            value: NumberFormatter.cans(transaction.cans20L),
          ),
          _DetailRow(
            label: AppStrings.cans15Label,
            value: NumberFormatter.cans(transaction.cans15L),
          ),
          _DetailRow(
            label: AppStrings.totalLiters,
            value: NumberFormatter.liters(transaction.totalLiters),
          ),
        ] else
          _DetailRow(
            label: AppStrings.bookQuantityLabel,
            value: NumberFormatter.books(transaction.bookQuantity),
          ),
        _DetailRow(
          label: AppStrings.dateLabel,
          value: DateFormatter.formatDate(transaction.transactionDate),
        ),
        _DetailRow(
          label: AppStrings.timeLabel,
          value: DateFormatter.formatTime(transaction.transactionDate),
        ),
        _DetailRow(
          label: AppStrings.dayLabel,
          value: transaction.dayName.isEmpty
              ? DateFormatter.dayName(transaction.transactionDate)
              : transaction.dayName,
        ),
        _DetailRow(
          label: AppStrings.delivererFromAdmin,
          value: transaction.deliveredBy,
        ),
        _DetailRow(
          label: AppStrings.receiverKeeper,
          value: transaction.receivedBy,
        ),
        if ((transaction.notes ?? '').trim().isNotEmpty)
          _DetailRow(
            label: AppStrings.extraNotes,
            value: transaction.notes!.trim(),
          ),
      ],
    );
  }
}

/// تفاصيل حركة منصرف.
class _OutboundDetails extends StatelessWidget {
  const _OutboundDetails({required this.transaction});

  final OutboundTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final bool isPetrol = transaction.itemCode == 'petrol';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _DetailRow(
          label: AppStrings.representativeLabel,
          value: transaction.representativeNameSnapshot,
        ),
        _DetailRow(
          label: AppStrings.adminOrderNumber,
          value: transaction.adminOrderNumber,
        ),
        _DetailRow(
          label: AppStrings.selectItem,
          value: transaction.itemName ?? '—',
        ),
        if (isPetrol) ...<Widget>[
          _DetailRow(
            label: AppStrings.cans20Label,
            value: NumberFormatter.cans(transaction.cans20L),
          ),
          _DetailRow(
            label: AppStrings.cans15Label,
            value: NumberFormatter.cans(transaction.cans15L),
          ),
          if (transaction.looseLiters > 0)
            _DetailRow(
              label: AppStrings.looseLitersLabel,
              value: NumberFormatter.liters(transaction.looseLiters),
            ),
          _DetailRow(
            label: AppStrings.totalLiters,
            value: NumberFormatter.liters(transaction.totalLiters),
          ),
        ] else ...<Widget>[
          _DetailRow(
            label: AppStrings.serialFromLabel,
            value: transaction.serialFrom?.toString() ?? '—',
          ),
          _DetailRow(
            label: AppStrings.serialToLabel,
            value: transaction.serialTo?.toString() ?? '—',
          ),
          _DetailRow(
            label: AppStrings.bookQuantityLabel,
            value: NumberFormatter.books(transaction.bookQuantity),
          ),
        ],
        _DetailRow(
          label: AppStrings.dateLabel,
          value: DateFormatter.formatDate(transaction.transactionDate),
        ),
        _DetailRow(
          label: AppStrings.timeLabel,
          value: DateFormatter.formatTime(transaction.transactionDate),
        ),
        _DetailRow(
          label: AppStrings.dayLabel,
          value: transaction.dayName.isEmpty
              ? DateFormatter.dayName(transaction.transactionDate)
              : transaction.dayName,
        ),
        _DetailRow(
          label: AppStrings.delivererKeeper,
          value: transaction.deliveredBy,
        ),
        if ((transaction.notes ?? '').trim().isNotEmpty)
          _DetailRow(
            label: AppStrings.extraNotes,
            value: transaction.notes!.trim(),
          ),
      ],
    );
  }
}

/// سطر «عنوان: قيمة» داخل ورقة التفاصيل.
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }
}

/// معاينة توقيع داخل ورقة التفاصيل.
class _SignaturePreview extends StatelessWidget {
  const _SignaturePreview({required this.label, required this.signature});

  final String label;
  final Uint8List? signature;

  @override
  Widget build(BuildContext context) {
    final bool isSigned = signature != null && signature!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        Container(
          height: 70,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: isSigned
              ? Padding(
                  padding: const EdgeInsets.all(4),
                  child: Image.memory(signature!, fit: BoxFit.contain),
                )
              : const Center(
                  child: Text(
                    AppStrings.unsignedBox,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
