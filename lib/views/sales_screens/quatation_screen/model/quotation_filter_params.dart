class QuotationFilterParams {
  final String customerName;
  /// Interpreted as start date (inclusive) for quotationDate.
  final DateTime? fromDate;
  /// Interpreted as end date (inclusive) for quotationDate.
  final DateTime? toDate;

  const QuotationFilterParams({
    this.customerName = '',
    this.fromDate,
    this.toDate,
  });

  bool get isEmpty =>
      customerName.trim().isEmpty && fromDate == null && toDate == null;

  QuotationFilterParams copyWith({
    String? customerName,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    return QuotationFilterParams(
      customerName: customerName ?? this.customerName,
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
    );
  }
}
