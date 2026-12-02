import 'package:flutter/foundation.dart';

/// Amount of money in Algerian dinars, stored as an integer number of
/// centimes so that no floating-point error can ever reach an invoice.
@immutable
final class Money implements Comparable<Money> {
  const Money.centimes(this.centimes);
  const Money.dinars(int dinars) : centimes = dinars * 100;

  static const zero = Money.centimes(0);

  final int centimes;

  bool get isZero => centimes == 0;
  bool get isPositive => centimes > 0;

  Money operator +(Money other) => Money.centimes(centimes + other.centimes);

  Money operator -(Money other) => Money.centimes(centimes - other.centimes);

  Money operator *(int quantity) => Money.centimes(centimes * quantity);

  bool operator >(Money other) => centimes > other.centimes;

  bool operator <(Money other) => centimes < other.centimes;

  /// [rate] is a whole percentage, e.g. 19 for 19 % TVA.
  Money percent(int rate) => Money.centimes((centimes * rate / 100).round());

  @override
  int compareTo(Money other) => centimes.compareTo(other.centimes);

  @override
  bool operator ==(Object other) => other is Money && other.centimes == centimes;

  @override
  int get hashCode => centimes.hashCode;

  @override
  String toString() => '${centimes / 100} DA';
}

extension MoneySum on Iterable<Money> {
  Money get total => fold(Money.zero, (sum, value) => sum + value);
}
