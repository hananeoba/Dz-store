import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/id_generator.dart';
import '../../../../core/domain/money.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/add_product.dart';

enum AddProductStatus { editing, saving, saved, failure }

final class AddProductState extends Equatable {
  const AddProductState({this.status = AddProductStatus.editing, this.errorMessage});

  final AddProductStatus status;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, errorMessage];
}

final class AddProductCubit extends Cubit<AddProductState> {
  AddProductCubit(this._addProduct, this._ids) : super(const AddProductState());

  final AddProduct _addProduct;
  final IdGenerator _ids;

  Future<void> submit({
    required String name,
    required String barcode,
    required String category,
    required Money purchasePrice,
    required Money salePriceHt,
    required int quantity,
    required int lowStockThreshold,
    required VatRate vatRate,
  }) async {
    emit(const AddProductState(status: AddProductStatus.saving));
    try {
      await _addProduct(Product(
        id: _ids.next(),
        name: name.trim(),
        barcode: barcode.trim(),
        category: category,
        purchasePrice: purchasePrice,
        salePriceHt: salePriceHt,
        quantity: quantity,
        lowStockThreshold: lowStockThreshold,
        vatRate: vatRate,
      ));
      emit(const AddProductState(status: AddProductStatus.saved));
    } on DomainException catch (error) {
      emit(AddProductState(status: AddProductStatus.failure, errorMessage: error.message));
    }
  }
}
