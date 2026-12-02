import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../sales/domain/entities/shop_profile.dart';
import '../../domain/usecases/get_shop_profile.dart';
import '../../domain/usecases/save_shop_profile.dart';

final class ShopProfileState extends Equatable {
  const ShopProfileState({this.loaded = false, this.profile, this.saving = false, this.errorMessage});

  /// False until the first read of the database finished.
  final bool loaded;
  final ShopProfile? profile;
  final bool saving;
  final String? errorMessage;

  @override
  List<Object?> get props => [loaded, profile, saving, errorMessage];
}

/// App-wide: the whole app reads the shop identity from here.
final class ShopProfileCubit extends Cubit<ShopProfileState> {
  ShopProfileCubit(this._get, this._save) : super(const ShopProfileState());

  final GetShopProfile _get;
  final SaveShopProfile _save;

  Future<void> load() async {
    try {
      emit(ShopProfileState(loaded: true, profile: await _get()));
    } on Object {
      emit(const ShopProfileState(loaded: true));
    }
  }

  /// Returns true when saved; otherwise the state carries [ShopProfileState.errorMessage].
  Future<bool> save({
    required String name,
    required String ownerName,
    required String phone,
    required String address,
    String rc = '',
    String nif = '',
    String nis = '',
    String ai = '',
  }) async {
    emit(ShopProfileState(loaded: true, profile: state.profile, saving: true));
    try {
      final profile = await _save(
        name: name,
        ownerName: ownerName,
        phone: phone,
        address: address,
        rc: rc,
        nif: nif,
        nis: nis,
        ai: ai,
      );
      emit(ShopProfileState(loaded: true, profile: profile));
      return true;
    } on DomainException catch (error) {
      emit(ShopProfileState(loaded: true, profile: state.profile, errorMessage: error.message));
    } on Object {
      emit(ShopProfileState(loaded: true, profile: state.profile, errorMessage: "Erreur inattendue, les informations n'ont pas été enregistrées."));
    }
    return false;
  }
}
