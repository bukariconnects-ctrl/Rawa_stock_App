import 'outbound_transaction_model.dart';

/// ملخّص كشف حركة مندوب (immutable representative statement summary).
///
/// يجمع كل حركات المنصرف الخاصة بمندوب واحد مع الإجماليات محسوبة **حسب كود
/// العنصر**: دفاتر سندات القبض، دفاتر فواتير البيع الآجل، والبترول (لترات).
class RepresentativeStatementSummary {
  const RepresentativeStatementSummary({
    this.transactions = const <OutboundTransaction>[],
    this.totalReceiptBooks = 0,
    this.totalInvoiceBooks = 0,
    this.totalPetrolLiters = 0.0,
  });

  /// حركات المنصرف مرتبة من الأحدث إلى الأقدم.
  final List<OutboundTransaction> transactions;

  /// إجمالي دفاتر سندات القبض المصروفة.
  final int totalReceiptBooks;

  /// إجمالي دفاتر فواتير البيع الآجل المصروفة.
  final int totalInvoiceBooks;

  /// إجمالي لترات البترول المصروفة.
  final double totalPetrolLiters;

  /// إجمالي الدفاتر المصروفة (سندات قبض + فواتير).
  int get totalBooks => totalReceiptBooks + totalInvoiceBooks;

  /// عدد الحركات في الكشف.
  int get transactionCount => transactions.length;

  /// هل الكشف فارغ (لا توجد حركات)؟
  bool get isEmpty => transactions.isEmpty;

  /// هل يوجد أي صرف بترول في الكشف؟
  bool get hasPetrolMovement => totalPetrolLiters > 0;

  @override
  String toString() =>
      'RepresentativeStatementSummary(transactions: $transactionCount, '
      'receiptBooks: $totalReceiptBooks, invoiceBooks: $totalInvoiceBooks, '
      'petrolLiters: $totalPetrolLiters)';
}
