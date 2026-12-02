import '../../../../core/domain/money.dart';

/// Algerian invoices state the total in words
/// ("Arrêtée la présente facture à la somme de …").
abstract interface class AmountInWords {
  String convert(Money amount);
}
