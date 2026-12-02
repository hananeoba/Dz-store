import '../entities/client.dart';

abstract interface class ClientRepository {
  Future<void> add(Client client);
  Future<List<Client>> getAll();

  /// [phone] must already be normalised (see `AddClient`).
  Future<Client?> findByPhone(String phone);
}
