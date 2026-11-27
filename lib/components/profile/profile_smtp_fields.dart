import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/components/profile/profile_form_bits.dart';
import 'package:invenman/controllers/shop_profile_controller.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/theme/app_ui.dart';

/// Mail server, port, security, username and password for automatic sending.
class ProfileSmtpFields extends StatelessWidget {
  final ShopProfileController controller;

  const ProfileSmtpFields({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final f = c.fields;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Gmail'),
              selected: c.preset == MailPreset.gmail,
              onSelected: (_) => c.applyPreset(MailPreset.gmail),
            ),
            ChoiceChip(
              label: const Text('Other'),
              selected: c.preset == MailPreset.other,
              onSelected: (_) => c.applyPreset(MailPreset.other),
            ),
          ],
        ),
        if (c.preset == MailPreset.gmail) ...[
          const SizedBox(height: 8),
          const ProfileHint(
            'Gmail needs an app password: Google Account, Security, 2-Step Verification, App passwords.',
          ),
        ],
        const SizedBox(height: 14),
        TextFormField(
          controller: f.smtpHost,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Mail server',
            hintText: 'smtp.example.com',
          ),
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isEmpty) return null;
            return RegExp(r'^[A-Za-z0-9.-]+$').hasMatch(t)
                ? null
                : 'Server name looks wrong, for example smtp.gmail.com.';
          },
        ),
        const ProfileGap(),
        TextFormField(
          controller: f.smtpPort,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppUi.figure(const TextStyle(fontWeight: FontWeight.w600)),
          decoration: const InputDecoration(labelText: 'Port'),
          validator: (v) {
            if (f.smtpHost.text.trim().isEmpty) return null;
            final n = int.tryParse((v ?? '').trim());
            if (n == null || n < 1 || n > 65535) {
              return 'Use a port from 1 to 65535.';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        const ProfileFieldLabel('Security'),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: SmtpSecurity.ssl, label: Text('SSL')),
            ButtonSegment(
              value: SmtpSecurity.starttls,
              label: Text('STARTTLS'),
            ),
          ],
          selected: {c.security},
          onSelectionChanged: (s) => c.setSecurity(s.first),
        ),
        const ProfileGap(),
        TextFormField(
          controller: f.smtpUser,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Username (email)'),
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isEmpty) return null;
            return EmailAddress.isValid(t)
                ? null
                : 'Enter a valid email address.';
          },
        ),
        const ProfileGap(),
        TextFormField(
          controller: f.password,
          obscureText: !c.showPassword,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: c.onPasswordTyped,
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: c.passwordStored ? 'Saved. Type to replace.' : null,
            suffixIcon: IconButton(
              tooltip: c.showPassword ? 'Hide password' : 'Show password',
              icon: Icon(
                c.showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: c.toggleShowPassword,
            ),
          ),
        ),
        if (c.hasStoredPassword) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: c.toggleRemovePassword,
              child: Text(
                c.removePassword ? 'Keep saved password' : 'Remove password',
              ),
            ),
          ),
          if (c.removePassword)
            const ProfileHint('The saved password is removed when you save.'),
        ],
      ],
    );
  }
}
