import '../../../sales/domain/entities/shop_profile.dart';
import '../repositories/shop_profile_repository.dart';

final class GetShopProfile {
  const GetShopProfile(this._repository);

  final ShopProfileRepository _repository;

  Future<ShopProfile?> call() => _repository.find();
}
