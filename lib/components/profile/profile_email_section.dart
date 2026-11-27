import 'package:flutter/material.dart';

import 'package:invenman/components/profile/profile_form_bits.dart';
import 'package:invenman/components/profile/profile_smtp_fields.dart';
import 'package:invenman/components/profile/profile_switch_row.dart';
import 'package:invenman/controllers/shop_profile_controller.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/theme/app_ui.dart';

/// Email mode selector, then either the mail app options or the automatic
/// sending setup.
class ProfileEmailSection extends StatelessWidget {
  final ShopProfileController controller;
  final VoidCallback onSendTest;

  const ProfileEmailSection({
    super.key,
    required this.controller,
    required this.onSendTest,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = controller;
    final hasShopEmail = c.hasShopEmail;
    final automatic = c.automatic;

    return AppSectionCard(
      title: 'Email invoices',
      subtitle: automatic
          ? 'Invoices are sent in the background from your shop\'s mail account. The password stays in this device\'s keychain and is never in backups.'
          : 'Email opens a message you can edit, then hands it to your mail app with the invoice attached. You tap Send there. No setup needed.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: EmailModes.app, label: Text('My email app')),
              ButtonSegment(
                value: EmailModes.smtp,
                label: Text('Send automatically'),
              ),
            ],
            selected: {c.emailMode},
            onSelectionChanged: (v) => c.setEmailMode(v.first),
          ),
          const SizedBox(height: 14),
          if (!automatic)
            ProfileSwitchRow(
              title: 'Copy me in',
              subtitle: hasShopEmail
                  ? 'The shop email is added as CC on each invoice email.'
                  : 'Add a shop email above to be copied in.',
              value: hasShopEmail && c.emailShopCopy,
              onChanged: hasShopEmail ? c.setEmailShopCopy : null,
            ),
          if (automatic) ...[
            ProfileSmtpFields(controller: c),
            const SizedBox(height: 14),
            ProfileSwitchRow(
              title: 'Email the buyer when they give an address',
              value: c.emailBuyer,
              onChanged: c.setEmailBuyer,
            ),
            const Divider(height: 24),
            ProfileSwitchRow(
              title: 'Send me a copy',
              subtitle: hasShopEmail
                  ? 'A copy of each invoice goes to the shop email.'
                  : 'Add a shop email above to get copies.',
              value: hasShopEmail && c.emailShopCopy,
              onChanged: hasShopEmail ? c.setEmailShopCopy : null,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: c.testing ? null : onSendTest,
              icon: c.testing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined, size: 18),
              label: Text(c.testing ? 'Sending...' : 'Send test email'),
            ),
            if (c.testResult != null) ...[
              const SizedBox(height: 10),
              ProfileNotice(
                text: c.testResult!,
                color: c.testOk ? cs.primary : cs.error,
                icon: c.testOk
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
