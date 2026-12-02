import '../entities/product.dart';

/// Read/create access to the catalogue. Stock *movements* live in the
/// purchase and sale repositories (interface segregation).
abstract interface class ProductRepository {
  Future<void> add(Product product);
  Future<List<Product>> getAll();
  Future<List<Product>> getByIds(Iterable<String> ids);
}
