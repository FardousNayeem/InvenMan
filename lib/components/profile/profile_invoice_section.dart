import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:invenman/components/profile/profile_form_bits.dart';
import 'package:invenman/components/profile/profile_switch_row.dart';
import 'package:invenman/controllers/shop_profile_controller.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';
import 'package:invenman/theme/app_ui.dart';

class ProfileInvoiceSection extends StatelessWidget {
  final ShopProfileController controller;

  const ProfileInvoiceSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = controller;
    final f = c.fields;
    final minNext = c.loaded!.nextInvoiceNumber;
    final previewNumber = ShopProfileRepository.formatInvoiceNumber(
      f.prefix.text.toUpperCase(),
      f.typedNextNumber ?? minNext,
    );

    return AppSectionCard(
      title: 'Invoice details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: f.currency,
                  decoration: const InputDecoration(
                    labelText: 'Currency label',
                    hintText: 'Tk',
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    return t.isEmpty || t.length > 6
                        ? 'Use 1 to 6 characters.'
                        : null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: f.prefix,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
                    LengthLimitingTextInputFormatter(12),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Invoice prefix',
                    hintText: 'INV',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter a prefix.' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Next invoice: $previewNumber',
            style: AppUi.figure(
              TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.nextNumber,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppUi.figure(const TextStyle(fontWeight: FontWeight.w600)),
            decoration: const InputDecoration(
              labelText: 'Next number',
              helperText:
                  'Use this to continue your paper invoice book. It can only go up.',
              helperMaxLines: 2,
            ),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              if (n == null) return 'Enter a whole number.';
              if (n < minNext) return 'Must be $minNext or higher.';
              if (n > ShopProfileController.maxInvoiceNumber) {
                return 'That number is too large.';
              }
              return null;
            },
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.terms,
            minLines: 2,
            maxLines: 5,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              labelText: 'Terms',
              hintText:
                  'Goods once sold are exchangeable within 7 days with the receipt.',
              hintMaxLines: 2,
            ),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.footer,
            decoration: const InputDecoration(
              labelText: 'Footer note',
              hintText: 'Thank you for your purchase.',
            ),
          ),
          const SizedBox(height: 14),
          ProfileSwitchRow(
            title: 'Show warranty',
            subtitle: 'Lists each item\'s warranty period on the invoice.',
            value: c.showWarranty,
            onChanged: c.setShowWarranty,
          ),
        ],
      ),
    );
  }
}
