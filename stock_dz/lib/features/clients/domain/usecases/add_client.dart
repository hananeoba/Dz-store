import '../../../../core/domain/id_generator.dart';
import '../../../../core/domain/money.dart';
import '../../../../core/errors/exceptions.dart';
import '../entities/client.dart';
import '../repositories/client_repository.dart';

/// Creates a client. Only name and phone are required.
final class AddClient {
  const AddClient(this._clients, this._ids);

  final ClientRepository _clients;
  final IdGenerator _ids;

  Future<Client> call({
    required String name,
    required String phone,
    String? address,
    String? nif,
    String? rc,
    Money? creditLimit,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const InvalidClientException('Le nom du client est obligatoire.');
    }

    final cleanPhone = normalizePhone(phone);
    if (cleanPhone == null) {
      throw const InvalidClientException('Numéro de téléphone invalide (ex. 0550 12 34 56).');
    }

    if (creditLimit != null && creditLimit.centimes < 0) {
      throw const InvalidClientException('Le plafond de crédit ne peut pas être négatif.');
    }

    final existing = await _clients.findByPhone(cleanPhone);
    if (existing != null) {
      throw InvalidClientException('Ce numéro appartient déjà à ${existing.name}.');
    }

    final client = Client(
      id: _ids.next(),
      name: cleanName,
      phone: cleanPhone,
      address: _blankToNull(address),
      nif: _blankToNull(nif),
      rc: _blankToNull(rc),
      creditLimit: creditLimit,
    );
    await _clients.add(client);
    return client;
  }

  /// "+213 550 12 34 56" and "0550 12 34 56" both become "0550123456".
  /// Returns null when the number cannot be an Algerian phone number
  /// (0 + 8 or 9 digits: mobile 05/06/07, landline 02x…).
  static String? normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[\s.\-()]'), '');
    if (digits.startsWith('+213')) {
      digits = '0${digits.substring(4)}';
    } else if (digits.startsWith('00213')) {
      digits = '0${digits.substring(5)}';
    }
    return RegExp(r'^0[1-9]\d{7,8}$').hasMatch(digits) ? digits : null;
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
