// اختبارات أسماء ملفات PDF العربية (Phase 9 Arabic PDF file names).
//
// تتحقق من صيغة كل اسم (يبدأ بالعربية وينتهي بـ `.pdf`) ومن تنقية الأحرف
// الممنوعة في أنظمة الملفات (`/ \ : * ? " < > |`).

import 'package:flutter_test/flutter_test.dart';
import 'package:rawa_stock_app/core/utils/pdf_filename_helper.dart';

void main() {
  group('PdfFilenameHelper — أسماء عربية', () {
    test('سند الاستلام يحمل الصنف والتاريخ', () {
      expect(
        PdfFilenameHelper.inboundVoucher(
          itemName: 'بترول',
          date: DateTime(2026, 12, 13),
        ),
        'سند_استلام_بترول_2026-12-13.pdf',
      );
    });

    test('سند الصرف يحمل الصنف والمندوب والتاريخ', () {
      expect(
        PdfFilenameHelper.outboundVoucher(
          itemName: 'دفاتر سندات قبض',
          repName: 'سالم العبسي',
          date: DateTime(2026, 12, 5),
        ),
        'سند_صرف_دفاتر_سندات_قبض_سالم_العبسي_2026-12-05.pdf',
      );
    });

    test('التقرير اليومي بجميع الأصناف وبصنف محدد', () {
      expect(
        PdfFilenameHelper.dailyReport(date: DateTime(2026, 1, 2)),
        'تقرير_الحركة_اليومي_جميع_الأصناف_2026-01-02.pdf',
      );
      expect(
        PdfFilenameHelper.dailyReport(
          itemName: 'بترول',
          date: DateTime(2026, 1, 2),
        ),
        'تقرير_الحركة_اليومي_بترول_2026-01-02.pdf',
      );
    });

    test('التقرير الشهري بشهر من رقمين', () {
      expect(
        PdfFilenameHelper.monthlyReport(year: 2026, month: 3),
        'التقرير_الشهري_جميع_الأصناف_2026-03.pdf',
      );
      expect(
        PdfFilenameHelper.monthlyReport(
          itemName: 'دفاتر فواتير بيع آجل',
          year: 2026,
          month: 12,
        ),
        'التقرير_الشهري_دفاتر_فواتير_بيع_آجل_2026-12.pdf',
      );
    });

    test('تقرير الفترة يحمل تاريخ البداية والنهاية', () {
      expect(
        PdfFilenameHelper.periodReport(
          fromDate: DateTime(2026, 12, 1),
          toDate: DateTime(2026, 12, 31),
        ),
        'تقرير_فترة_جميع_الأصناف_2026-12-01_إلى_2026-12-31.pdf',
      );
    });

    test('كشف المندوب يحمل اسم المندوب والصنف', () {
      expect(
        PdfFilenameHelper.representativeStatement(repName: 'علي الصالحي'),
        'كشف_مسحوبات_المندوب_علي_الصالحي_جميع_الأصناف.pdf',
      );
      expect(
        PdfFilenameHelper.representativeStatement(
          repName: 'علي الصالحي',
          itemName: 'بترول',
        ),
        'كشف_مسحوبات_المندوب_علي_الصالحي_بترول.pdf',
      );
    });

    test('تنقية الأحرف الممنوعة والمسافات', () {
      expect(
        PdfFilenameHelper.sanitize('بترول/20:لتر*?"<>|'),
        'بترول_20_لتر',
      );
      expect(PdfFilenameHelper.sanitize('  دفتر   سندات  '), 'دفتر_سندات');
      expect(PdfFilenameHelper.sanitize('   '), 'مستند');
    });

    test('كل الأسماء تنتهي بـ .pdf ولا تحتوي أحرفًا ممنوعة', () {
      final List<String> names = <String>[
        PdfFilenameHelper.inboundVoucher(
          itemName: 'بترول',
          date: DateTime(2026, 12, 13),
        ),
        PdfFilenameHelper.outboundVoucher(
          itemName: 'بترول',
          repName: 'مندوب/اختبار',
          date: DateTime(2026, 12, 13),
        ),
        PdfFilenameHelper.periodReport(
          itemName: 'بترول',
          fromDate: DateTime(2026, 1, 1),
          toDate: DateTime(2026, 1, 31),
        ),
        PdfFilenameHelper.representativeStatement(
          repName: 'مندوب:اختبار',
          itemName: 'بترول',
        ),
      ];

      for (final String name in names) {
        expect(name.endsWith('.pdf'), isTrue, reason: name);
        expect(RegExp(r'[/\\:*?"<>|]').hasMatch(name), isFalse, reason: name);
      }
    });
  });
}
