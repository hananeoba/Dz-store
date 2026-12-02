import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/product.dart';
import '../../domain/usecases/get_products.dart';

enum StockFilter { all, low, out }

final class ProductsState extends Equatable {
  const ProductsState({
    this.products = const [],
    this.query = '',
    this.filter = StockFilter.all,
    this.loading = true,
    this.error,
  });

  final List<Product> products;
  final String query;
  final StockFilter filter;
  final bool loading;
  final String? error;

  /// Products matching the search text and the selected filter.
  List<Product> get visible {
    final text = query.trim().toLowerCase();
    return products.where((product) {
      final matchesText = text.isEmpty ||
          product.name.toLowerCase().contains(text) ||
          product.barcode.toLowerCase().contains(text);
      final matchesFilter = switch (filter) {
        StockFilter.all => true,
        StockFilter.low => product.isLowStock,
        StockFilter.out => product.isOutOfStock,
      };
      return matchesText && matchesFilter;
    }).toList();
  }

  ProductsState copyWith({
    List<Product>? products,
    String? query,
    StockFilter? filter,
    bool? loading,
    String? error,
  }) =>
      ProductsState(
        products: products ?? this.products,
        query: query ?? this.query,
        filter: filter ?? this.filter,
        loading: loading ?? this.loading,
        error: error,
      );

  @override
  List<Object?> get props => [products, query, filter, loading, error];
}

final class ProductsCubit extends Cubit<ProductsState> {
  ProductsCubit(this._getProducts) : super(const ProductsState());

  final GetProducts _getProducts;

  Future<void> load() async {
    try {
      final products = await _getProducts();
      emit(state.copyWith(products: products, loading: false));
    } on Object {
      emit(state.copyWith(loading: false, error: 'Impossible de charger les produits.'));
    }
  }

  void search(String query) => emit(state.copyWith(query: query));

  void setFilter(StockFilter filter) => emit(state.copyWith(filter: filter));
}
