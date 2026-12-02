import '../../../core/domain/money.dart';
import '../domain/services/amount_in_words.dart';

/// Writes amounts in French, e.g. 5593 DA →
/// "cinq mille cinq cent quatre-vingt-treize dinars algériens".
/// Supports amounts below one billion dinars.
final class FrenchAmountInWords implements AmountInWords {
  const FrenchAmountInWords();

  static const _units = [
    'zéro', 'un', 'deux', 'trois', 'quatre', 'cinq', 'six', 'sept', 'huit',
    'neuf', 'dix', 'onze', 'douze', 'treize', 'quatorze', 'quinze', 'seize',
    'dix-sept', 'dix-huit', 'dix-neuf',
  ];
  static const _tens = ['', '', 'vingt', 'trente', 'quarante', 'cinquante', 'soixante'];

  @override
  String convert(Money amount) {
    final dinars = amount.centimes ~/ 100;
    final centimes = amount.centimes % 100;

    final text = StringBuffer(
      '${_number(dinars)} dinar${dinars > 1 ? 's' : ''} algérien${dinars > 1 ? 's' : ''}',
    );
    if (centimes > 0) {
      text.write(' et ${_number(centimes)} centime${centimes > 1 ? 's' : ''}');
    }
    return text.toString();
  }

  String _number(int n) {
    if (n == 0) return _units[0];

    final millions = n ~/ 1000000;
    final thousands = (n ~/ 1000) % 1000;
    final rest = n % 1000;

    return [
      if (millions > 0)
        '${_belowThousand(millions, isFinal: false)} million${millions > 1 ? 's' : ''}',
      if (thousands > 0)
        thousands == 1 ? 'mille' : '${_belowThousand(thousands, isFinal: false)} mille',
      if (rest > 0) _belowThousand(rest, isFinal: true),
    ].join(' ');
  }

  /// [isFinal] is true when nothing follows: "deux cents", "quatre-vingts".
  String _belowThousand(int n, {required bool isFinal}) {
    final hundreds = n ~/ 100;
    final rest = n % 100;

    return [
      if (hundreds > 0)
        _hundreds(hundreds, plural: rest == 0 && isFinal && hundreds > 1),
      if (rest > 0) _belowHundred(rest, isFinal: isFinal),
    ].join(' ');
  }

  String _hundreds(int hundreds, {required bool plural}) {
    final base = hundreds == 1 ? 'cent' : '${_units[hundreds]} cent';
    return plural ? '${base}s' : base;
  }

  String _belowHundred(int n, {required bool isFinal}) {
    if (n < 20) return _units[n];

    final tens = n ~/ 10;
    final units = n % 10;

    return switch (tens) {
      7 => units == 1 ? 'soixante et onze' : 'soixante-${_units[10 + units]}',
      8 => units == 0
          ? (isFinal ? 'quatre-vingts' : 'quatre-vingt')
          : 'quatre-vingt-${_units[units]}',
      9 => 'quatre-vingt-${_units[10 + units]}',
      _ => units == 0
          ? _tens[tens]
          : units == 1
              ? '${_tens[tens]} et un'
              : '${_tens[tens]}-${_units[units]}',
    };
  }
}
