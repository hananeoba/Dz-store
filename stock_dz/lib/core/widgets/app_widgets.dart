import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../domain/money.dart';
import '../domain/money_formatter.dart';
import '../domain/money_parser.dart';
import '../theme/app_colors.dart';

const _money = MoneyFormatter();

String formatMoney(Money amount) => _money.format(amount);

String formatDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

/// White rounded card used for every list row.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(12),
    this.borderColor = AppColors.border,
    this.color = AppColors.surface,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: borderColor)),
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Small pill with a text label. Colour is never the only signal: the label
/// always says what the state is.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, required this.background, required this.foreground});

  const StatusBadge.green(this.label, {super.key})
      : background = AppColors.greenTint,
        foreground = AppColors.greenDark;

  const StatusBadge.amber(this.label, {super.key})
      : background = AppColors.amberTint,
        foreground = AppColors.amber;

  const StatusBadge.red(this.label, {super.key})
      : background = AppColors.redTint,
        foreground = AppColors.darkRed;

  const StatusBadge.neutral(this.label, {super.key})
      : background = AppColors.neutralTint,
        foreground = AppColors.ink;

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: foreground),
      ),
    );
  }
}

/// Amount input ("1 200", "1200,50"). Reports the parsed value on every key.
class MoneyFormField extends StatelessWidget {
  const MoneyFormField({
    super.key,
    required this.controller,
    required this.label,
    this.required = true,
    this.hint,
    this.onChanged,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final bool required;
  final String? hint;
  final ValueChanged<Money?>? onChanged;
  final String? Function(Money? value)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, hintText: hint, suffixText: 'DA'),
      onChanged: (text) => onChanged?.call(parseMoney(text)),
      validator: (text) {
        final value = parseMoney(text ?? '');
        if ((text ?? '').trim().isEmpty) return required ? 'Obligatoire' : null;
        if (value == null) return 'Montant invalide';
        return validator?.call(value);
      },
    );
  }
}

/// Date input that opens the Material date picker.
class DatePickerField extends StatelessWidget {
  const DatePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final today = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? today,
          firstDate: DateTime(today.year, today.month, today.day),
          lastDate: today.add(const Duration(days: 365 * 3)),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
        ),
        child: Text(value == null ? 'Choisir une date' : formatDate(value!)),
      ),
    );
  }
}

/// Big green header used by the dashboard and the clients list.
class GreenHeader extends StatelessWidget {
  const GreenHeader({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 22),
      decoration: const BoxDecoration(
        color: AppColors.green,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Shown while the first load is running.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// Shown when a list is empty.
class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
      ),
    );
  }
}
