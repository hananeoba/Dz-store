import 'package:flutter/material.dart';

/// Brand palette inspired by the Algerian flag.
///
/// Green is the primary colour (trust, money, "OK"). Red is reserved for
/// alerts (low stock, overdue debts, errors) so that it keeps its meaning.
/// Amber means "money still owed, not late yet".
abstract final class AppColors {
  static const green = Color(0xFF0B6B3A);
  static const greenDark = Color(0xFF0A5A31);
  static const greenTint = Color(0xFFE6F2EA);
  static const red = Color(0xFFB3122B);
  static const darkRed = Color(0xFF8A0F22);
  static const redTint = Color(0xFFFBE9EC);
  static const redBorder = Color(0xFFF1C3CB);
  static const amber = Color(0xFF7A4B00);
  static const amberTint = Color(0xFFFFF1D0);
  static const amberBorder = Color(0xFFF0D58F);
  static const background = Color(0xFFF7F5F0);
  static const surface = Colors.white;
  static const border = Color(0xFFE3DFD3);
  static const fieldBorder = Color(0xFFCFCABB);
  static const neutralTint = Color(0xFFECEAE2);
  static const ink = Color(0xFF1B2A22);
  static const muted = Color(0xFF5B675F);
}
