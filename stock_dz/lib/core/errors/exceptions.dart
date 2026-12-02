import '../domain/money.dart';

/// Business-rule violations. The presentation layer turns [message] into
/// localised text; the domain only states *what* went wrong.
sealed class DomainException implements Exception {
  const DomainException(this.message);
  final String message;

  @override
  String toString() => message;
}

final class InsufficientStockException extends DomainException {
  InsufficientStockException({
    required this.productName,
    required this.requested,
    required this.available,
  }) : super('Stock insuffisant pour $productName '
            '($available disponible, $requested demandé).');

  final String productName;
  final int requested;
  final int available;
}

final class ProductNotFoundException extends DomainException {
  const ProductNotFoundException(String productId)
      : super('Produit introuvable : $productId');
}

final class EmptyCartException extends DomainException {
  const EmptyCartException() : super('Ajoutez au moins un produit.');
}

final class InvalidProductException extends DomainException {
  const InvalidProductException(super.message);
}

final class InvalidClientException extends DomainException {
  const InvalidClientException(super.message);
}

/// Wrong payment data: missing client or due date, a versement that is not
/// strictly between 0 and the total, a repayment larger than the debt…
final class InvalidPaymentException extends DomainException {
  const InvalidPaymentException(super.message);
}

/// The sale would push the client's debt above their credit limit.
/// This is a *warning*: the UI shows [projectedBalance] vs [limit] and lets
/// the shop owner continue by re-submitting with `allowOverLimit: true`.
final class CreditLimitExceededException extends DomainException {
  CreditLimitExceededException({
    required this.clientName,
    required this.limit,
    required this.projectedBalance,
  }) : super('Ce client dépasserait son plafond de crédit.');

  final String clientName;
  final Money limit;
  final Money projectedBalance;
}

final class InvalidShopProfileException extends DomainException {
  const InvalidShopProfileException(super.message);
}
