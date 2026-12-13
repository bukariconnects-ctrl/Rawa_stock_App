// اختبارات محرّك PDF (Phase 6 PDF service tests).
//
// تتحقق من أن كل مستند يُولَّد كبايتات PDF صالحة غير فارغة تبدأ بـ `%PDF-`
// دون أي استثناء: قسائم A5 (وارد/منصرف، دفاتر/بترول، بتوقيع وبدونه)،
// والتقارير المجمّعة A4 (يومي فارغ/ممتلئ، فترة، كشف مندوب).

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rawa_stock_app/core/constants/app_strings.dart';
import 'package:rawa_stock_app/models/app_settings_model.dart';
import 'package:rawa_stock_app/models/inbound_transaction_model.dart';
import 'package:rawa_stock_app/models/item_model.dart';
import 'package:rawa_stock_app/models/outbound_transaction_model.dart';
import 'package:rawa_stock_app/models/representative_model.dart';
import 'package:rawa_stock_app/models/representative_statement_summary.dart';
import 'package:rawa_stock_app/models/stock_summary_model.dart';
import 'package:rawa_stock_app/services/pdf_service.dart';

/// أصغر صورة PNG صالحة (1×1) لتغطية مسار «توقيع رقمي».
Uint8List _tinyPng() {
  return base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8'
    'BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );
}

const InventoryItem _receiptItem = InventoryItem(
  id: 1,
  code: InventoryItem.receiptBooksCode,
  name: AppStrings.receiptBooks,
  unit: AppStrings.bookUnit,
  minStockThreshold: 5,
  sheetsPerBook: 50,
);

const InventoryItem _invoiceItem = InventoryItem(
  id: 2,
  code: InventoryItem.invoiceBooksCode,
  name: AppStrings.creditInvoiceBooks,
  unit: AppStrings.bookUnit,
  minStockThreshold: 5,
  sheetsPerBook: 50,
);

const InventoryItem _petrolItem = InventoryItem(
  id: 3,
  code: InventoryItem.petrolCode,
  name: AppStrings.petrol,
  unit: AppStrings.literUnit,
  minStockThreshold: 100,
);

const List<ItemStockSummary> _summaries = <ItemStockSummary>[
  ItemStockSummary(
    item: _receiptItem,
    totalInbound: 10,
    totalOutbound: 5,
    remainingBalance: 5,
    isLowStock: true,
  ),
  ItemStockSummary(
    item: _invoiceItem,
    totalInbound: 8,
    totalOutbound: 3,
    remainingBalance: 5,
    isLowStock: false,
  ),
  ItemStockSummary(
    item: _petrolItem,
    totalInbound: 162,
    totalOutbound: 62,
    remainingBalance: 100,
    isLowStock: false,
  ),
];

const PetrolStockDetail _petrolDetail = PetrolStockDetail(
  totalInboundLiters: 162,
  totalOutboundLiters: 62,
  remainingLiters: 100,
);

InboundTransaction _inboundBooks({Uint8List? signature}) {
  return InboundTransaction(
    id: 11,
    itemId: 1,
    bookQuantity: 5,
    deliveredBy: 'إدارة المخزن',
    receivedBy: 'أمين المخزن',
    notes: 'ملاحظة تجريبية على سند الوارد',
    transactionDate: DateTime(2026, 12, 9, 9, 30),
    dayName: 'الأربعاء',
    delivererSignature: signature,
    receiverSignature: signature,
    createdAt: DateTime(2026, 12, 9, 9, 31),
    itemName: AppStrings.receiptBooks,
    itemCode: InventoryItem.receiptBooksCode,
  );
}

InboundTransaction _inboundPetrol() {
  return InboundTransaction(
    id: 12,
    itemId: 3,
    totalLiters: 85,
    deliveredBy: 'إدارة المخزن',
    receivedBy: 'أمين المخزن',
    transactionDate: DateTime(2026, 12, 9, 10, 15),
    dayName: 'الأربعاء',
    createdAt: DateTime(2026, 12, 9, 10, 16),
    itemName: AppStrings.petrol,
    itemCode: InventoryItem.petrolCode,
  );
}

OutboundTransaction _outboundBooks({Uint8List? signature}) {
  return OutboundTransaction(
    id: 21,
    itemId: 1,
    representativeId: 1,
    representativeNameSnapshot: 'مندوب الاختبار',
    adminOrderNumber: 'أمر 55',
    serialFrom: 1,
    serialTo: 100,
    bookQuantity: 2,
    deliveredBy: 'أمين المخزن',
    notes: 'ملاحظة تجريبية على سند الصرف',
    transactionDate: DateTime(2026, 12, 9, 11, 45),
    dayName: 'الأربعاء',
    delivererSignature: signature,
    receiverSignature: signature,
    createdAt: DateTime(2026, 12, 9, 11, 46),
    itemName: AppStrings.receiptBooks,
    itemCode: InventoryItem.receiptBooksCode,
  );
}

OutboundTransaction _outboundPetrol() {
  return OutboundTransaction(
    id: 22,
    itemId: 3,
    representativeId: 1,
    representativeNameSnapshot: 'مندوب الاختبار',
    adminOrderNumber: 'أمر 77',
    totalLiters: 62,
    deliveredBy: 'أمين المخزن',
    transactionDate: DateTime(2026, 12, 9, 13, 10),
    dayName: 'الأربعاء',
    createdAt: DateTime(2026, 12, 9, 13, 11),
    itemName: AppStrings.petrol,
    itemCode: InventoryItem.petrolCode,
  );
}

Representative _representative() {
  return Representative(
    id: 1,
    name: 'مندوب الاختبار',
    phone: '777000111',
    routeOrVehicle: 'خط الحوبان',
    createdAt: DateTime(2026, 1, 1),
  );
}

RepresentativeStatementSummary _statement() {
  return RepresentativeStatementSummary(
    transactions: <OutboundTransaction>[
      _outboundBooks(),
      _outboundPetrol(),
    ],
    totalReceiptBooks: 2,
    totalInvoiceBooks: 0,
    totalPetrolLiters: 62,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final PdfService service = PdfService();
  final AppSettings settings = AppSettings.defaults();

  /// يتأكد أن الناتج بايتات PDF صالحة وغير فارغة.
  void expectValidPdf(Uint8List bytes) {
    expect(bytes, isNotEmpty);
    expect(
      bytes.sublist(0, 4),
      <int>[0x25, 0x50, 0x44, 0x46],
      reason: 'ملف PDF يجب أن يبدأ بـ %PDF',
    );
  }

  group('قسائم A5 — A5 vouchers', () {
    test('خط Cairo مضمّن ولا رجوع إلى Helvetica', () async {
      final Uint8List bytes = await service.generateInboundVoucherPdf(
        transaction: _inboundBooks(signature: _tinyPng()),
        settings: settings,
      );
      final String raw = String.fromCharCodes(bytes);

      // الخط العربي مضمّن في الملف حتى يُطبع بنفس الشكل على أي جهاز.
      expect(raw.contains('Cairo'), isTrue);
      // Helvetica لا يدعم العربية؛ وجودها يعني رجوعًا خطيرًا في التنسيق.
      expect(raw.contains('Helvetica'), isFalse);
    });

    test('سند الوارد يبقى في صفحة A5 واحدة', () async {
      final Uint8List bytes = await service.generateInboundVoucherPdf(
        transaction: _inboundBooks(signature: _tinyPng()),
        settings: settings,
      );
      final String raw = String.fromCharCodes(bytes);
      final int pages = RegExp(r'/Type\s*/Page[^s]').allMatches(raw).length;
      expect(pages, 1);
    });

    test('وارد الدفاتر بدون توقيع', () async {
      final Uint8List bytes = await service.generateInboundVoucherPdf(
        transaction: _inboundBooks(),
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('وارد الدفاتر بتوقيع رقمي', () async {
      final Uint8List bytes = await service.generateInboundVoucherPdf(
        transaction: _inboundBooks(signature: _tinyPng()),
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('وارد البترول باللترات', () async {
      final Uint8List bytes = await service.generateInboundVoucherPdf(
        transaction: _inboundPetrol(),
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('منصرف الدفاتر بنطاق أرقام بدون توقيع', () async {
      final Uint8List bytes = await service.generateOutboundVoucherPdf(
        transaction: _outboundBooks(),
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('منصرف الدفاتر بتوقيع رقمي', () async {
      final Uint8List bytes = await service.generateOutboundVoucherPdf(
        transaction: _outboundBooks(signature: _tinyPng()),
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('منصرف البترول 62 لترًا', () async {
      final Uint8List bytes = await service.generateOutboundVoucherPdf(
        transaction: _outboundPetrol(),
        settings: settings,
      );
      expectValidPdf(bytes);
    });
  });

  group('تقارير A4 — A4 reports', () {
    test('التقرير اليومي بدون حركات', () async {
      final Uint8List bytes = await service.generateDailyReportPdf(
        date: DateTime(2026, 12, 9),
        stockSummaries: _summaries,
        petrolDetail: _petrolDetail,
        inboundList: const <InboundTransaction>[],
        outboundList: const <OutboundTransaction>[],
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('التقرير اليومي مع حركات', () async {
      final Uint8List bytes = await service.generateDailyReportPdf(
        date: DateTime(2026, 12, 9),
        stockSummaries: _summaries,
        petrolDetail: _petrolDetail,
        inboundList: <InboundTransaction>[_inboundBooks(), _inboundPetrol()],
        outboundList: <OutboundTransaction>[
          _outboundBooks(),
          _outboundPetrol(),
        ],
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('تقرير فترة (شهري) للوارد والمنصرف', () async {
      final Uint8List bytes = await service.generatePeriodReportPdf(
        title: AppStrings.monthlyReportTitle,
        fromDate: DateTime(2026, 12, 1),
        toDate: DateTime(2026, 12, 31),
        stockSummaries: _summaries,
        inboundList: <InboundTransaction>[_inboundBooks(), _inboundPetrol()],
        outboundList: <OutboundTransaction>[
          _outboundBooks(),
          _outboundPetrol(),
        ],
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('كشف مسحوبات مندوب', () async {
      final Uint8List bytes = await service.generateRepresentativeStatementPdf(
        representative: _representative(),
        summary: _statement(),
        settings: settings,
        fromDate: DateTime(2026, 12, 1),
        toDate: DateTime(2026, 12, 31),
      );
      expectValidPdf(bytes);
    });

    test('كشف مندوب بدون حركات وبدون فترة', () async {
      final Uint8List bytes = await service.generateRepresentativeStatementPdf(
        representative: _representative(),
        summary: const RepresentativeStatementSummary(),
        settings: settings,
      );
      expectValidPdf(bytes);
    });

    test('كشف المندوب مفلترًا بدفاتر سندات القبض', () async {
      final Uint8List bytes = await service.generateRepresentativeStatementPdf(
        representative: _representative(),
        summary: _statement(),
        settings: settings,
        filterItem: _receiptItem,
      );
      expectValidPdf(bytes);
    });

    test('كشف المندوب مفلترًا بدفاتر فواتير الآجل', () async {
      final Uint8List bytes = await service.generateRepresentativeStatementPdf(
        representative: _representative(),
        summary: _statement(),
        settings: settings,
        filterItem: _invoiceItem,
      );
      expectValidPdf(bytes);
    });

    test('كشف المندوب مفلترًا بالبترول', () async {
      final Uint8List bytes = await service.generateRepresentativeStatementPdf(
        representative: _representative(),
        summary: _statement(),
        settings: settings,
        filterItem: _petrolItem,
      );
      expectValidPdf(bytes);
    });

    test('كشف المندوب لجميع الأصناف (بدون فلتر)', () async {
      final Uint8List bytes = await service.generateRepresentativeStatementPdf(
        representative: _representative(),
        summary: _statement(),
        settings: settings,
        filterItem: null,
      );
      expectValidPdf(bytes);
    });

    test('التقرير اليومي مفلترًا بكل صنف', () async {
      for (final InventoryItem? item in <InventoryItem?>[
        null,
        _receiptItem,
        _petrolItem,
      ]) {
        final Uint8List bytes = await service.generateDailyReportPdf(
          date: DateTime(2026, 12, 9),
          stockSummaries: _summaries,
          petrolDetail: _petrolDetail,
          inboundList: <InboundTransaction>[_inboundBooks(), _inboundPetrol()],
          outboundList: <OutboundTransaction>[
            _outboundBooks(),
            _outboundPetrol(),
          ],
          settings: settings,
          filterItem: item,
        );
        expectValidPdf(bytes);
      }
    });

    test('تقرير الفترة مفلترًا بدفاتر القبض وبالبترول', () async {
      for (final InventoryItem item in <InventoryItem>[
        _receiptItem,
        _petrolItem,
      ]) {
        final Uint8List bytes = await service.generatePeriodReportPdf(
          title: AppStrings.monthlyReportTitle,
          fromDate: DateTime(2026, 12, 1),
          toDate: DateTime(2026, 12, 31),
          stockSummaries: _summaries,
          inboundList: <InboundTransaction>[_inboundBooks(), _inboundPetrol()],
          outboundList: <OutboundTransaction>[
            _outboundBooks(),
            _outboundPetrol(),
          ],
          settings: settings,
          filterItem: item,
        );
        expectValidPdf(bytes);
      }
    });
  });
}
