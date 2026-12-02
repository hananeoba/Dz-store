import '../../../sales/domain/entities/shop_profile.dart';

abstract interface class ShopProfileRepository {
  /// `null` until the owner has completed the first-run setup.
  Future<ShopProfile?> find();

  Future<void> save(ShopProfile profile);
}
