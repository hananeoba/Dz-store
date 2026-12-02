import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// "−  2  +" control used by the purchase and sale screens.
/// Both buttons are 44 dp wide to be easy to hit on a busy counter.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: 'Diminuer',
          onPressed: onDecrement,
          icon: const Icon(Icons.remove),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        IconButton.filled(
          tooltip: 'Augmenter',
          onPressed: onIncrement,
          style: IconButton.styleFrom(backgroundColor: AppColors.green),
          icon: const Icon(Icons.add),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        ),
      ],
    );
  }
}
