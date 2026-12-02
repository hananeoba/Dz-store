import '../entities/invoice.dart';
import '../repositories/sale_repository.dart';

final class GetRecentInvoices {
  const GetRecentInvoices(this._sales);

  final SaleRepository _sales;

  Future<List<Invoice>> call({int limit = 50}) => _sales.recent(limit: limit);
}
