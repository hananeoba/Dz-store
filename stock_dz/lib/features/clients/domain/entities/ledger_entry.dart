import '../../../../core/domain/money.dart';

enum LedgerKind { sale, repayment }

/// One line of a client's history (an invoice or a versement).
final class LedgerEntry {
  const LedgerEntry({
    required this.kind,
    required this.date,
    required this.reference,
    required this.amount,
    this.remaining = Money.zero,
    this.dueDate,
  });

  final LedgerKind kind;
  final DateTime date;

  /// Invoice number for a sale, empty for a repayment.
  final String reference;

  /// Invoice total for a sale, amount received for a repayment.
  final Money amount;

  /// What is still owed on this invoice (zero for a repayment).
  final Money remaining;

  final DateTime? dueDate;
}
