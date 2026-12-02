import 'package:flutter/material.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../domain/entities/product.dart';

/// "Épuisé" / "3 restants" / "142 en stock": the label says it, colour backs it up.
class StockBadge extends StatelessWidget {
  const StockBadge(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    if (product.isOutOfStock) return const StatusBadge.neutral('Épuisé');
    if (product.isLowStock) return StatusBadge.red('${product.quantity} restants');
    return StatusBadge.green('${product.quantity} en stock');
  }
}
