import 'package:flutter/material.dart';

import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/services/invoice/email_app_composer.dart';
import 'package:invenman/services/invoice/invoice_service.dart';

/// Lets the user check and edit the email, then hands it to their mail app.
/// Returns the compose result, or null if cancelled.
Future<ComposeResult?> showComposeEmailDialog(
  BuildContext context, {
  required Invoice invoice,
}) async {
  final profiles = ShopProfileProvider.instance;
  await profiles.ensureLoaded();
  if (!context.mounted) return null;
  final draft = EmailAppComposer.draft(
    invoice: invoice,
    profile: profiles.profile,
  );

  ComposeResult? result;
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _ComposeEmailDialog(
      invoice: invoice,
      draft: draft,
      onComposed: (value) => result = value,
    ),
  );
  return done == true ? result : null;
}

class _ComposeEmailDialog extends StatefulWidget {
  final Invoice invoice;
  final EmailDraft draft;
  final ValueChanged<ComposeResult> onComposed;

  const _ComposeEmailDialog({
    required this.invoice,
    required this.draft,
    required this.onComposed,
  });

  @override
  State<_ComposeEmailDialog> createState() => _ComposeEmailDialogState();
}

class _ComposeEmailDialogState extends State<_ComposeEmailDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _to = TextEditingController(
    text: widget.draft.to,
  );
  late final TextEditingController _cc = TextEditingController(
    text: widget.draft.cc,
  );
  late final TextEditingController _subject = TextEditingController(
    text: widget.draft.subject,
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.draft.body,
  );

  @override
  void dispose() {
    _to.dispose();
    _cc.dispose();
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  String? _optionalEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return EmailAddress.isValid(v) ? null : 'Enter a valid email address.';
  }

  Future<bool> _open() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    final result = await EmailAppComposer.compose(
      invoice: widget.invoice,
      draft: EmailDraft(
        to: _to.text,
        cc: _cc.text,
        subject: _subject.text,
        body: _body.text,
      ),
    );
    widget.onComposed(result);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AppFormDialog(
      title: 'Email invoice',
      primaryLabel: 'Open in email app',
      primaryIcon: Icons.open_in_new_rounded,
      onSubmit: _open,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _to,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'To',
                helperText: 'Leave empty to choose in your mail app.',
              ),
              validator: _optionalEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cc,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'CC'),
              validator: _optionalEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subject,
              decoration: const InputDecoration(labelText: 'Subject'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Add a subject.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _body,
              minLines: 5,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Message',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.attach_file_rounded,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${InvoiceService.fileName(widget.invoice)} is attached. '
                    'Your mail app opens with this message; tap Send there.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
