import '../../../../core/errors/exceptions.dart';
import '../entities/product.dart';
import '../repositories/product_repository.dart';

final class AddProduct {
  const AddProduct(this._products);

  final ProductRepository _products;

  Future<void> call(Product product) {
    _validate(product);
    return _products.add(product);
  }

  void _validate(Product product) {
    if (product.name.trim().isEmpty) {
      throw const InvalidProductException('Le nom du produit est obligatoire.');
    }
    if (product.salePriceHt.centimes < 0 || product.purchasePrice.centimes < 0) {
      throw const InvalidProductException('Les prix ne peuvent pas être négatifs.');
    }
    if (product.quantity < 0 || product.lowStockThreshold < 0) {
      throw const InvalidProductException('Les quantités ne peuvent pas être négatives.');
    }
  }
}
