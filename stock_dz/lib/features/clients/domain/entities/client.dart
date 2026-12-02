import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';

/// Only [name] and [phone] are mandatory. [nif] / [rc] matter for business
/// clients who need them printed on the invoice. A null [creditLimit] means
/// "no limit".
final class Client extends Equatable {
  const Client({
    required this.id,
    required this.name,
    required this.phone,
    this.address,
    this.nif,
    this.rc,
    this.creditLimit,
  });

  final String id;
  final String name;
  final String phone;
  final String? address;
  final String? nif;
  final String? rc;
  final Money? creditLimit;

  @override
  List<Object?> get props => [id, name, phone, address, nif, rc, creditLimit];
}
