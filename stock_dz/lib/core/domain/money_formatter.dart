import 'package:intl/intl.dart';

import 'money.dart';

/// Formats amounts the way Algerian shops write them: "1 245 000 DA".
final class MoneyFormatter {
  const MoneyFormatter();

  static final _withoutDecimals = NumberFormat('#,##0', 'fr_FR');
  static final _withDecimals = NumberFormat('#,##0.00', 'fr_FR');

  String format(Money amount) {
    final hasCentimes = amount.centimes % 100 != 0;
    final formatter = hasCentimes ? _withDecimals : _withoutDecimals;
    return '${formatter.format(amount.centimes / 100)} DA';
  }
}
