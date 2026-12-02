import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';

/// Money received from a client *after* the sale (a "versement").
final class Repayment {
  const Repayment({
    required this.clientId,
    required this.amount,
    required this.method,
    required this.paidAt,
  });

  final String clientId;
  final Money amount;
  final PaymentMethod method;
  final DateTime paidAt;
}

/// An invoice that is not fully paid yet.
final class OpenInvoice {
  const OpenInvoice({
    required this.number,
    required this.issuedAt,
    required this.remaining,
  });

  final String number;
  final DateTime issuedAt;
  final Money remaining;
}

/// Part of a [Repayment] applied to one invoice.
final class Allocation {
  const Allocation({required this.invoiceNumber, required this.amount});

  final String invoiceNumber;
  final Money amount;
}
