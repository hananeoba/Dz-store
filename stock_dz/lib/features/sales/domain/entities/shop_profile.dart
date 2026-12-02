/// The shop's identity, entered by its owner and printed on every invoice.
/// RC = registre du commerce, NIF = identification fiscale,
/// NIS = identification statistique, AI = article d'imposition.
/// The four legal numbers may be empty; empty ones are simply not printed.
final class ShopProfile {
  const ShopProfile({
    required this.name,
    required this.ownerName,
    required this.phone,
    required this.address,
    this.rc = '',
    this.nif = '',
    this.nis = '',
    this.ai = '',
  });

  final String name;
  final String ownerName;
  final String phone;
  final String address;
  final String rc;
  final String nif;
  final String nis;
  final String ai;

  /// "RC : … · NIF : …" with only the numbers that were filled in.
  String get legalLine => [
        if (rc.isNotEmpty) 'RC : $rc',
        if (nif.isNotEmpty) 'NIF : $nif',
        if (nis.isNotEmpty) 'NIS : $nis',
        if (ai.isNotEmpty) 'AI : $ai',
      ].join(' · ');
}
