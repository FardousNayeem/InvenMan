import 'package:flutter/material.dart';

import 'package:invenman/components/common/warranty_card.dart';
import 'package:invenman/theme/app_ui.dart';

class SellSectionTitle extends StatelessWidget {
  final String title;

  const SellSectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    );
  }
}

/// Label on the left, figure on the right, for the installment breakdown.
class SellBreakdownLine extends StatelessWidget {
  final String label;
  final String value;

  const SellBreakdownLine({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            color: cs.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: AppUi.figure(
            const TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Same look as AppTextField, which has no way to obscure its value.
class SellEmailField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?) validator;
  final bool obscure;

  const SellEmailField({
    super.key,
    required this.controller,
    required this.validator,
    required this.obscure,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      enableSuggestions: false,
      obscureText: obscure,
      obscuringCharacter: '•',
      validator: validator,
      decoration: InputDecoration(
        labelText: 'Customer email',
        hintText: 'Optional',
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppUi.innerRadius),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppUi.innerRadius),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}

/// Warranty terms the buyer gets with the item.
class SellWarrantyChips extends StatelessWidget {
  final Map<String, int> warranties;

  const SellWarrantyChips({super.key, required this.warranties});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in warranties.entries)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.onSurface.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppUi.pillRadius),
            ),
            child: Text(
              '${entry.key}: ${warrantyTermLabel(entry.value)}',
              style: AppUi.figure(const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }
}
