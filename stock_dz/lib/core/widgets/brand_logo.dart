import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The Stock DZ mark: a crate with a barcode on its front. Same drawing as
/// the launcher icon (branding/), so the app feels like one product.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 96, this.rounded = true});

  final double size;

  /// Draw the green rounded tile behind the crate (as on the launcher icon).
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LogoPainter(rounded: rounded)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.rounded});

  final bool rounded;

  static const _amber = Color(0xFFF2B33D);

  @override
  void paint(Canvas canvas, Size size) {
    // Work on the 108 x 108 grid of the icon, scaled to the widget size.
    canvas.scale(size.width / 108, size.height / 108);

    if (rounded) {
      final tile = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 108, 108), const Radius.circular(24));
      canvas.drawRRect(
        tile,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.green, Color(0xFF084D2A)],
          ).createShader(const Rect.fromLTWH(0, 0, 108, 108)),
      );
      // The crate is drawn larger on the tile than on the adaptive foreground.
      canvas.translate(54, 54);
      canvas.scale(1.3);
      canvas.translate(-54, -54);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(31, 33, 46, 11), const Radius.circular(2.5)),
      Paint()..color = _amber,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(34, 44, 40, 31), const Radius.circular(3)),
      Paint()..color = Colors.white,
    );

    final bar = Paint()..color = AppColors.green;
    const bars = [
      (39.0, 2.4), (43.4, 1.2), (46.6, 3.2), (51.8, 1.2),
      (55.0, 2.4), (59.4, 3.6), (65.0, 1.2), (68.2, 2.4),
    ];
    for (final (x, w) in bars) {
      canvas.drawRect(Rect.fromLTWH(x, 50, w, 19), bar);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.rounded != rounded;
}
