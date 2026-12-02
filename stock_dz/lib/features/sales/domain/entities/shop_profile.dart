/// Legal identity printed on every invoice.
/// RC = registre du commerce, NIF = identification fiscale,
/// NIS = identification statistique, AI = article d'imposition.
final class ShopProfile {
  const ShopProfile({
    required this.name,
    required this.address,
    required this.rc,
    required this.nif,
    required this.nis,
    required this.ai,
  });

  final String name;
  final String address;
  final String rc;
  final String nif;
  final String nis;
  final String ai;
}
