import 'package:flutter/material.dart';

import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/components/profile/profile_form_bits.dart';
import 'package:invenman/components/profile/shop_profile_fields.dart';
import 'package:invenman/theme/app_ui.dart';

class ProfileShopDetailsSection extends StatelessWidget {
  final ShopProfileFields fields;

  const ProfileShopDetailsSection({super.key, required this.fields});

  @override
  Widget build(BuildContext context) {
    final f = fields;

    return AppSectionCard(
      title: 'Shop details',
      subtitle: 'Printed at the top of every invoice.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: f.shopName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Shop name'),
          ),
          if (f.shopName.text.trim().isEmpty) ...[
            const SizedBox(height: 6),
            const ProfileHint(
              'Invoices need a shop name. You can add it later.',
            ),
          ],
          const ProfileGap(),
          TextFormField(
            controller: f.tagline,
            decoration: const InputDecoration(
              labelText: 'Tagline',
              hintText: 'Mobile phones and accessories',
            ),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.owner,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Owner name'),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone'),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (v) {
              if ((v ?? '').trim().isEmpty) return null;
              return EmailAddress.isValid(v)
                  ? null
                  : 'Enter a valid email address.';
            },
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.address,
            minLines: 2,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(labelText: 'Address'),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.website,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Website'),
          ),
          const ProfileGap(),
          TextFormField(
            controller: f.taxId,
            decoration: const InputDecoration(labelText: 'Tax ID (BIN / VAT)'),
          ),
        ],
      ),
    );
  }
}
