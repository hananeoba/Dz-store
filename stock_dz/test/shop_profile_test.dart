import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/errors/exceptions.dart';
import 'package:stock_dz/features/sales/domain/entities/shop_profile.dart';
import 'package:stock_dz/features/shop/domain/repositories/shop_profile_repository.dart';
import 'package:stock_dz/features/shop/domain/usecases/save_shop_profile.dart';

class _FakeShopRepository implements ShopProfileRepository {
  ShopProfile? saved;

  @override
  Future<ShopProfile?> find() async => saved;

  @override
  Future<void> save(ShopProfile profile) async => saved = profile;
}

void main() {
  test('saves a trimmed profile; legal numbers are optional', () async {
    final repo = _FakeShopRepository();
    final profile = await SaveShopProfile(repo)(
      name: '  Supérette Nour ',
      ownerName: 'Karim B.',
      phone: '0550 12 34 56',
      address: 'Bab Ezzouar, Alger',
      nif: '123',
    );

    expect(repo.saved, same(profile));
    expect(profile.name, 'Supérette Nour');
    expect(profile.legalLine, 'NIF : 123');
  });

  test('rejects a missing required field', () {
    expect(
      () => SaveShopProfile(_FakeShopRepository())(name: '', ownerName: 'K', phone: '1', address: 'A'),
      throwsA(isA<InvalidShopProfileException>()),
    );
  });
}
