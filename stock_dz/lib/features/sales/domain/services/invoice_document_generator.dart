import 'dart:typed_data';

import '../entities/invoice.dart';
import '../entities/shop_profile.dart';

/// Turns an invoice into a printable document. The domain only knows this
/// abstraction; the PDF library stays in the data layer.
abstract interface class InvoiceDocumentGenerator {
  Future<Uint8List> generate(Invoice invoice, ShopProfile shop);
}
