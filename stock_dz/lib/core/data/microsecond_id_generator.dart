import '../domain/id_generator.dart';

final class MicrosecondIdGenerator implements IdGenerator {
  const MicrosecondIdGenerator();

  @override
  String next() => DateTime.now().microsecondsSinceEpoch.toString();
}
