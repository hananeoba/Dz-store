import '../../../../core/errors/exceptions.dart';
import '../../../sales/domain/entities/shop_profile.dart';
import '../repositories/shop_profile_repository.dart';

/// Name, owner, phone and address are required; the legal numbers are optional.
final class SaveShopProfile {
  const SaveShopProfile(this._repository);

  final ShopProfileRepository _repository;

  Future<ShopProfile> call({
    required String name,
    required String ownerName,
    required String phone,
    required String address,
    String rc = '',
    String nif = '',
    String nis = '',
    String ai = '',
  }) async {
    final profile = ShopProfile(
      name: name.trim(),
      ownerName: ownerName.trim(),
      phone: phone.trim(),
      address: address.trim(),
      rc: rc.trim(),
      nif: nif.trim(),
      nis: nis.trim(),
      ai: ai.trim(),
    );

    if (profile.name.isEmpty) throw const InvalidShopProfileException('Le nom du commerce est obligatoire.');
    if (profile.ownerName.isEmpty) throw const InvalidShopProfileException('Votre nom est obligatoire.');
    if (profile.phone.isEmpty) throw const InvalidShopProfileException('Le téléphone est obligatoire.');
    if (profile.address.isEmpty) throw const InvalidShopProfileException("L'adresse est obligatoire.");

    await _repository.save(profile);
    return profile;
  }
}
