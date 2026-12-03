import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../stock/domain/entities/product.dart';

/// How the client settles the invoice.
///
/// * [cash]: paid in full now.
/// * [credit]: nothing paid now, the whole total becomes a debt.
/// * [installment]: "versement": part paid now, the rest becomes a debt.
enum PaymentMode { cash, credit, installment }

final class InvoiceLine {
  const InvoiceLine({
    required this.productId,
    required this.productName,
    required this.unitPriceHt,
    required this.quantity,
    required this.vatRate,
    required this.unitCost,
  });

  final String productId;
  final String productName;
  final Money unitPriceHt;
  final int quantity;
  final VatRate vatRate;

  /// Purchase price at the time of the sale, kept on the line so the profit of
  /// a past day does not change when the purchase price is edited later.
  final Money unitCost;

  /// Profit on this line: selling price HT minus purchase price (TVA is not profit).
  Money get profit => (unitPriceHt - unitCost) * quantity;

  Money get totalHt => unitPriceHt * quantity;
  Money get vatAmount => totalHt.percent(vatRate.percent);
  Money get totalTtc => totalHt + vatAmount;
}

final class Invoice {
  const Invoice({
    required this.number,
    required this.issuedAt,
    required this.customerName,
    required this.paymentMode,
    required this.paymentMethod,
    required this.amountPaid,
    required this.lines,
    this.client,
    this.dueDate,
  });

  final String number;
  final DateTime issuedAt;

  /// Null for a walk-in customer ("client de passage") paying cash.
  final Client? client;
  final String customerName;

  final PaymentMode paymentMode;

  /// How the money paid now was received (cash, CCP, cheque).
  final PaymentMethod paymentMethod;

  /// Money received at the time of the sale.
  final Money amountPaid;

  /// Deadline for [balanceDue]; null when the invoice is fully paid.
  final DateTime? dueDate;

  final List<InvoiceLine> lines;

  Money get subtotalHt => lines.map((line) => line.totalHt).total;
  Money get totalVat => lines.map((line) => line.vatAmount).total;
  Money get totalTtc => subtotalHt + totalVat;
  Money get profit => lines.map((line) => line.profit).total;

  /// What the client still owes on this invoice.
  Money get balanceDue => totalTtc - amountPaid;
  bool get isFullyPaid => balanceDue.isZero;
}
