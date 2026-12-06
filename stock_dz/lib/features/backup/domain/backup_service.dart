/// Raised with a message that can be shown to the shopkeeper as is.
final class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Saving the whole shop (products, clients, invoices, payments, profile) to a
/// single file, and getting it back. The file is what protects the data when
/// the phone is lost, reset, or the app has to be reinstalled.
abstract interface class BackupService {
  /// Writes a consistent copy of the data and returns the file path.
  Future<String> createBackup();

  /// Replaces ALL current data with the content of the backup at [path].
  /// Throws [BackupException] if the file is not a Stock DZ backup (nothing is
  /// changed in that case). The app must be restarted afterwards.
  Future<void> restore(String path);
}
