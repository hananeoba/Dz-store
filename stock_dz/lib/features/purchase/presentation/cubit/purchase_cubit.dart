import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../stock/domain/entities/product.dart';
import '../../../stock/domain/usecases/get_products.dart';
import '../../domain/entities/purchase.dart';
import '../../domain/usecases/purchase_stock.dart';

final class PurchaseCartLine extends Equatable {
  const PurchaseCartLine({required this.product, required this.quantity, required this.unitCost});

  final Product product;
  final int quantity;
  final Money unitCost;

  Money get total => unitCost * quantity;

  PurchaseCartLine copyWith({int? quantity, Money? unitCost}) => PurchaseCartLine(
        product: product,
        quantity: quantity ?? this.quantity,
        unitCost: unitCost ?? this.unitCost,
      );

  @override
  List<Object?> get props => [product, quantity, unitCost];
}

enum PurchaseStatus { editing, saving, saved, failure }

final class PurchaseState extends Equatable {
  const PurchaseState({
    this.products = const [],
    this.lines = const [],
    this.supplier = '',
    this.status = PurchaseStatus.editing,
    this.errorMessage,
  });

  final List<Product> products;
  final List<PurchaseCartLine> lines;
  final String supplier;
  final PurchaseStatus status;
  final String? errorMessage;

  Money get totalHt => lines.map((line) => line.total).total;

  bool get canSubmit => lines.isNotEmpty && status != PurchaseStatus.saving;

  PurchaseState copyWith({
    List<Product>? products,
    List<PurchaseCartLine>? lines,
    String? supplier,
    PurchaseStatus? status,
    String? errorMessage,
  }) =>
      PurchaseState(
        products: products ?? this.products,
        lines: lines ?? this.lines,
        supplier: supplier ?? this.supplier,
        status: status ?? this.status,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [products, lines, supplier, status, errorMessage];
}

/// Cart of the purchase screen: goods received from a supplier, which will
/// increase the stock once confirmed.
final class PurchaseCubit extends Cubit<PurchaseState> {
  PurchaseCubit(this._getProducts, this._purchaseStock, {DateTime Function() clock = DateTime.now})
      : _clock = clock,
        super(const PurchaseState());

  static const defaultSupplier = 'Fournisseur';

  final GetProducts _getProducts;
  final PurchaseStock _purchaseStock;
  final DateTime Function() _clock;

  Future<void> load() async {
    try {
      emit(state.copyWith(products: await _getProducts()));
    } on Object {
      emit(state.copyWith(status: PurchaseStatus.failure, errorMessage: 'Impossible de charger les produits.'));
    }
  }

  void setSupplier(String supplier) => emit(state.copyWith(supplier: supplier));

  void addProduct(Product product) {
    if (state.lines.any((line) => line.product.id == product.id)) {
      increment(product.id);
      return;
    }
    emit(state.copyWith(
      lines: [...state.lines, PurchaseCartLine(product: product, quantity: 1, unitCost: product.purchasePrice)],
      status: PurchaseStatus.editing,
    ));
  }

  void increment(String productId) => _change(productId, (line) => line.copyWith(quantity: line.quantity + 1));

  /// Going below 1 removes the line.
  void decrement(String productId) {
    final lines = [
      for (final line in state.lines)
        if (line.product.id != productId || line.quantity > 1)
          line.product.id == productId ? line.copyWith(quantity: line.quantity - 1) : line,
    ];
    emit(state.copyWith(lines: lines, status: PurchaseStatus.editing));
  }

  void setUnitCost(String productId, Money cost) =>
      _change(productId, (line) => line.copyWith(unitCost: cost));

  Future<void> confirm() async {
    if (!state.canSubmit) return;

    emit(state.copyWith(status: PurchaseStatus.saving));
    try {
      final supplier = state.supplier.trim();
      await _purchaseStock(Purchase(
        supplierName: supplier.isEmpty ? defaultSupplier : supplier,
        purchasedAt: _clock(),
        lines: [
          for (final line in state.lines)
            PurchaseLine(productId: line.product.id, quantity: line.quantity, unitCost: line.unitCost),
        ],
      ));
      emit(state.copyWith(status: PurchaseStatus.saved));
    } on DomainException catch (error) {
      emit(state.copyWith(status: PurchaseStatus.failure, errorMessage: error.message));
    }
  }

  void _change(String productId, PurchaseCartLine Function(PurchaseCartLine) update) {
    emit(state.copyWith(
      lines: [for (final line in state.lines) line.product.id == productId ? update(line) : line],
      status: PurchaseStatus.editing,
    ));
  }
}
