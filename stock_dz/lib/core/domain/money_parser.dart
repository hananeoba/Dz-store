import 'money.dart';

/// Reads what a shop owner types in an amount field: "1 245 000", "1245000",
/// "1 000,50", "1000.5 DA". Returns null when the text is not an amount.
Money? parseMoney(String input) {
  final cleaned = input
      .replaceAll(RegExp(r'[\s  ]'), '')
      .replaceAll(',', '.')
      .replaceAll(RegExp(r'DA$', caseSensitive: false), '');

  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;

  final dinars = int.parse(match.group(1)!);
  final centimes = int.parse((match.group(2) ?? '0').padRight(2, '0'));
  return Money.centimes(dinars * 100 + centimes);
}

/// The reverse, for pre-filling an input: 28000 DA → "28000", 10.5 DA → "10.50".
String moneyToInput(Money amount) {
  final dinars = amount.centimes ~/ 100;
  final centimes = amount.centimes % 100;
  return centimes == 0 ? '$dinars' : '$dinars.${centimes.toString().padLeft(2, '0')}';
}
