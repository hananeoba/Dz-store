import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/client.dart';
import '../../domain/usecases/add_client.dart';

enum AddClientStatus { editing, saving, saved, failure }

final class AddClientState extends Equatable {
  const AddClientState({this.status = AddClientStatus.editing, this.client, this.errorMessage});

  final AddClientStatus status;
  final Client? client;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, client, errorMessage];
}

final class AddClientCubit extends Cubit<AddClientState> {
  AddClientCubit(this._addClient) : super(const AddClientState());

  final AddClient _addClient;

  Future<void> submit({
    required String name,
    required String phone,
    String? address,
    String? nif,
    String? rc,
    Money? creditLimit,
  }) async {
    emit(const AddClientState(status: AddClientStatus.saving));
    try {
      final client = await _addClient(
        name: name,
        phone: phone,
        address: address,
        nif: nif,
        rc: rc,
        creditLimit: creditLimit,
      );
      emit(AddClientState(status: AddClientStatus.saved, client: client));
    } on DomainException catch (error) {
      emit(AddClientState(status: AddClientStatus.failure, errorMessage: error.message));
    } on Object {
      emit(const AddClientState(status: AddClientStatus.failure, errorMessage: "Erreur inattendue, le client n'a pas été enregistré."));
    }
  }
}
