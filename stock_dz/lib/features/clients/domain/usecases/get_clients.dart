import '../entities/client.dart';
import '../repositories/client_repository.dart';

final class GetClients {
  const GetClients(this._clients);

  final ClientRepository _clients;

  Future<List<Client>> call() => _clients.getAll();
}
