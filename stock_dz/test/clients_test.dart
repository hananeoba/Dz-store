import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/domain/id_generator.dart';
import 'package:stock_dz/core/domain/money.dart';
import 'package:stock_dz/core/errors/exceptions.dart';
import 'package:stock_dz/features/clients/domain/entities/client.dart';
import 'package:stock_dz/features/clients/domain/entities/client_summary.dart';
import 'package:stock_dz/features/clients/domain/entities/repayment.dart';
import 'package:stock_dz/features/clients/domain/repositories/client_repository.dart';
import 'package:stock_dz/features/clients/domain/repositories/repayment_repository.dart';
import 'package:stock_dz/features/clients/domain/services/repayment_allocator.dart';
import 'package:stock_dz/features/clients/domain/usecases/add_client.dart';
import 'package:stock_dz/features/clients/domain/usecases/record_repayment.dart';

class _FakeClients implements ClientRepository {
  final items = <Client>[];

  @override
  Future<void> add(Client client) async => items.add(client);

  @override
  Future<List<Client>> getAll() async => items;

  @override
  Future<Client?> findByPhone(String phone) async {
    for (final client in items) {
      if (client.phone == phone) return client;
    }
    return null;
  }
}

class _FixedId implements IdGenerator {
  @override
  String next() => 'id-1';
}

class _FakeRepayments implements RepaymentRepository {
  _FakeRepayments(this.open);
  final List<OpenInvoice> open;
  Repayment? savedRepayment;
  List<Allocation>? savedAllocations;

  @override
  Future<List<OpenInvoice>> openInvoices(String clientId) async => open;

  @override
  Future<void> save(Repayment repayment, List<Allocation> allocations) async {
    savedRepayment = repayment;
    savedAllocations = allocations;
  }
}

void main() {
  group('AddClient', () {
    late _FakeClients clients;
    late AddClient addClient;

    setUp(() {
      clients = _FakeClients();
      addClient = AddClient(clients, _FixedId());
    });

    test('only name and phone are required', () async {
      final client = await addClient(name: '  Karim Benali ', phone: '0550 12 34 56');

      expect(client.name, 'Karim Benali');
      expect(client.phone, '0550123456');
      expect(client.address, isNull);
      expect(client.creditLimit, isNull);
      expect(clients.items, [client]);
    });

    test('stores the optional fields and treats blanks as empty', () async {
      final client = await addClient(
        name: 'Épicerie Nour',
        phone: '+213 770 98 76 54',
        address: '  ',
        nif: '0012345',
        creditLimit: const Money.dinars(50000),
      );

      expect(client.phone, '0770987654');
      expect(client.address, isNull);
      expect(client.nif, '0012345');
      expect(client.creditLimit, const Money.dinars(50000));
    });

    test('rejects an empty name', () {
      expect(
        () => addClient(name: ' ', phone: '0550123456'),
        throwsA(isA<InvalidClientException>()),
      );
    });

    test('rejects an invalid phone number', () {
      expect(
        () => addClient(name: 'Karim', phone: '12345'),
        throwsA(isA<InvalidClientException>()),
      );
    });

    test('rejects a phone number already used', () async {
      await addClient(name: 'Karim', phone: '0550123456');

      expect(
        () => addClient(name: 'Autre', phone: '0550 12 34 56'),
        throwsA(isA<InvalidClientException>()),
      );
    });
  });

  group('RepaymentAllocator', () {
    final open = [
      OpenInvoice(number: 'FA-1', issuedAt: DateTime(2026, 11, 10), remaining: const Money.dinars(18000)),
      OpenInvoice(number: 'FA-2', issuedAt: DateTime(2026, 11, 25), remaining: const Money.dinars(10000)),
    ];

    test('pays the oldest invoice first', () {
      final result = const RepaymentAllocator().allocate(
        openInvoices: open,
        amount: const Money.dinars(10000),
      );

      expect(result, hasLength(1));
      expect(result.single.invoiceNumber, 'FA-1');
      expect(result.single.amount, const Money.dinars(10000));
    });

    test('overflows into the next invoice', () {
      final result = const RepaymentAllocator().allocate(
        openInvoices: open,
        amount: const Money.dinars(20000),
      );

      expect(result.map((a) => a.invoiceNumber), ['FA-1', 'FA-2']);
      expect(result[0].amount, const Money.dinars(18000));
      expect(result[1].amount, const Money.dinars(2000));
    });
  });

  group('RecordRepayment', () {
    final open = [
      OpenInvoice(number: 'FA-1', issuedAt: DateTime(2026, 11, 10), remaining: const Money.dinars(18000)),
      OpenInvoice(number: 'FA-2', issuedAt: DateTime(2026, 11, 25), remaining: const Money.dinars(10000)),
    ];

    test('saves the repayment with its allocations', () async {
      final repository = _FakeRepayments(open);
      final recordRepayment = RecordRepayment(repository, clock: () => DateTime(2026, 12, 2));

      final allocations = await recordRepayment(
        clientId: 'c1',
        amount: const Money.dinars(10000),
      );

      expect(allocations.single.invoiceNumber, 'FA-1');
      expect(repository.savedRepayment!.amount, const Money.dinars(10000));
      expect(repository.savedRepayment!.paidAt, DateTime(2026, 12, 2));
    });

    test('rejects a versement larger than the debt', () {
      final recordRepayment = RecordRepayment(_FakeRepayments(open));

      expect(
        () => recordRepayment(clientId: 'c1', amount: const Money.dinars(28001)),
        throwsA(isA<InvalidPaymentException>()),
      );
    });

    test('rejects a versement of zero', () {
      final recordRepayment = RecordRepayment(_FakeRepayments(open));

      expect(
        () => recordRepayment(clientId: 'c1', amount: Money.zero),
        throwsA(isA<InvalidPaymentException>()),
      );
    });
  });

  group('ClientSummary status', () {
    const client = Client(id: 'c1', name: 'Karim', phone: '0550123456', creditLimit: Money.dinars(50000));

    test('no balance means debt free', () {
      const summary = ClientSummary(client: client, balance: Money.zero, overdueAmount: Money.zero);
      expect(summary.status, DebtStatus.clear);
      expect(summary.matches(DebtFilter.clear), isTrue);
    });

    test('a balance not yet due is "owing"', () {
      const summary = ClientSummary(
        client: client,
        balance: Money.dinars(12000),
        overdueAmount: Money.zero,
      );
      expect(summary.status, DebtStatus.owing);
      expect(summary.matches(DebtFilter.withDebt), isTrue);
      expect(summary.matches(DebtFilter.overdue), isFalse);
    });

    test('an overdue part makes the client "overdue"', () {
      const summary = ClientSummary(
        client: client,
        balance: Money.dinars(28000),
        overdueAmount: Money.dinars(18000),
      );
      expect(summary.status, DebtStatus.overdue);
      expect(summary.matches(DebtFilter.overdue), isTrue);
    });

    test('knows when the balance is over the credit limit', () {
      const summary = ClientSummary(
        client: client,
        balance: Money.dinars(50001),
        overdueAmount: Money.zero,
      );
      expect(summary.isOverLimit, isTrue);
    });
  });
}
