/// Customer section for sale and installment details. Shows only the fields
/// that were given; every value is masked by PrivacyProvider. Phone and email
/// copy on tap when visible, and the phone gets call, SMS and WhatsApp
/// buttons.
library;

import 'package:flutter/material.dart';

import 'package:invenman/components/common/contact_actions.dart';
import 'package:invenman/components/common/copyable_text.dart';
import 'package:invenman/components/common/info_row.dart';
import 'package:invenman/theme/app_ui.dart';

class CustomerCard extends StatelessWidget {
  final String? name;
  final String? phone;
  final String? email;
  final String? address;
  final String title;

  /// When every field is empty: true renders nothing, false shows
  /// "Walk-in customer".
  final bool hideWhenEmpty;
  final double labelWidth;

  const CustomerCard({
    super.key,
    this.name,
    this.phone,
    this.email,
    this.address,
    this.title = 'Customer',
    this.hideWhenEmpty = false,
    this.labelWidth = 92,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = name?.trim() ?? '';
    final p = phone?.trim() ?? '';
    final e = email?.trim() ?? '';
    final a = address?.trim() ?? '';
    final empty = n.isEmpty && p.isEmpty && e.isEmpty && a.isEmpty;

    if (empty && hideWhenEmpty) return const SizedBox.shrink();

    final rows = <Widget>[
      if (n.isNotEmpty)
        InfoRow(
          label: 'Name',
          value: n,
          sensitive: true,
          labelWidth: labelWidth,
        ),
      if (p.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CopyableText(
              label: 'Phone',
              value: p,
              labelWidth: labelWidth,
              isSensitive: true,
            ),
            Padding(
              padding: EdgeInsets.only(left: labelWidth, top: 4),
              child: ContactActions(phone: p),
            ),
          ],
        ),
      if (e.isNotEmpty)
        CopyableText(
          label: 'Email',
          value: e,
          labelWidth: labelWidth,
          isSensitive: true,
        ),
      if (a.isNotEmpty)
        InfoRow(
          label: 'Address',
          value: a,
          sensitive: true,
          maxLines: 4,
          labelWidth: labelWidth,
        ),
    ];

    return AppSectionCard(
      title: title,
      child: empty
          ? Text(
              'Walk-in customer',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: cs.onSurfaceVariant,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  rows[i],
                ],
              ],
            ),
    );
  }
}
