import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../core/constants/app_strings.dart';

/// شاشة معاينة PDF مع الطباعة والمشاركة المباشرة.
///
/// تُولَّد الملف مرة واحدة عند فتح الشاشة (مع مؤشّر تحميل)، ثم تُعرض
/// المعاينة مع أزرار الطباعة والمشاركة من حزمة `printing`.
class PdfPreviewScreen extends StatefulWidget {
  const PdfPreviewScreen({
    super.key,
    required this.title,
    required this.fileName,
    required this.pageFormat,
    required this.buildPdf,
  });

  /// عنوان الشاشة (يظهر في شريط التطبيق).
  final String title;

  /// اسم ملف PDF عند المشاركة أو الحفظ (مثال: `inbound_voucher_20261209.pdf`).
  final String fileName;

  /// مقاس الصفحة: A5 للقسائم وA4 للتقارير.
  final PdfPageFormat pageFormat;

  /// دالة توليد الملف (تعيد بايتات PDF).
  final Future<Uint8List> Function() buildPdf;

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  Uint8List? _bytes;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    setState(() {
      _bytes = null;
      _errorMessage = null;
    });
    try {
      final Uint8List bytes = await widget.buildPdf();
      if (!mounted) {
        return;
      }
      setState(() => _bytes = bytes);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = AppStrings.pdfError);
    }
  }

  Future<void> _share() async {
    final Uint8List? bytes = _bytes;
    if (bytes == null) {
      return;
    }
    try {
      await Printing.sharePdf(bytes: bytes, filename: widget.fileName);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.pdfError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: <Widget>[
          IconButton(
            key: const Key('pdf-share-action'),
            tooltip: AppStrings.sharePdf,
            onPressed: _bytes == null ? null : _share,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 40, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('pdf-retry'),
                onPressed: _generate,
                icon: const Icon(Icons.refresh),
                label: const Text(AppStrings.confirm),
              ),
            ],
          ),
        ),
      );
    }

    final Uint8List? bytes = _bytes;
    if (bytes == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              AppStrings.pdfGenerating,
              style: TextStyle(fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return PdfPreview(
      key: const Key('pdf-preview'),
      initialPageFormat: widget.pageFormat,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      allowPrinting: true,
      allowSharing: true,
      pdfFileName: widget.fileName,
      build: (PdfPageFormat _) async => bytes,
      loadingWidget: const Center(child: CircularProgressIndicator()),
    );
  }
}

/// يفتح شاشة معاينة PDF مع توليد الملف بداخلها.
Future<void> openPdfPreviewScreen(
  BuildContext context, {
  required String title,
  required String fileName,
  required PdfPageFormat pageFormat,
  required Future<Uint8List> Function() buildPdf,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PdfPreviewScreen(
        title: title,
        fileName: fileName,
        pageFormat: pageFormat,
        buildPdf: buildPdf,
      ),
    ),
  );
}
