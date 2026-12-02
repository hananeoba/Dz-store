/// Source of unique ids. An abstraction so use cases stay deterministic in tests.
abstract interface class IdGenerator {
  String next();
}
