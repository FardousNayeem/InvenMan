import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/components/sales/sell_form/sell_form_parts.dart';
import 'package:invenman/controllers/sell_form_controller.dart';

class SellCustomerSection extends StatelessWidget {
  final SellFormController controller;

  const SellCustomerSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = controller;
    final hint = c.emailHint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellSectionTitle('Customer details'),
        const SizedBox(height: 12),
        AppTextField(
          controller: c.customerName,
          label: 'Customer name',
          hint: 'Optional',
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: c.customerPhone,
          label: 'Phone number',
          hint: 'Optional',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: c.customerAddress,
          label: 'Address',
          hint: 'Optional',
          maxLines: 2,
        ),
        const SizedBox(height: 14),
        SellEmailField(
          controller: c.customerEmail,
          validator: c.validateEmail,
          obscure: context.watch<PrivacyProvider>().hideSensitiveValues,
        ),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(
            hint,
            style: TextStyle(
              fontSize: 12.5,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
