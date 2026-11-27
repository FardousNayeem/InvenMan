import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/theme/app_ui.dart';

class EmailInvoiceResult {
  final String recipient;
  final DeliveryReport report;

  const EmailInvoiceResult({required this.recipient, required this.report});
}

/// Asks for an address and sends the invoice. Pops with the result once a
/// send was attempted; validation and service errors stay in the dialog.
Future<EmailInvoiceResult?> showEmailInvoiceDialog(
  BuildContext context, {
  required Invoice invoice,
}) {
  return showDialog<EmailInvoiceResult>(
    context: context,
    builder: (_) => _EmailInvoiceDialog(invoice: invoice),
  );
}

class _EmailInvoiceDialog extends StatefulWidget {
  final Invoice invoice;

  const _EmailInvoiceDialog({required this.invoice});

  @override
  State<_EmailInvoiceDialog> createState() => _EmailInvoiceDialogState();
}

class _EmailInvoiceDialogState extends State<_EmailInvoiceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.invoice.snapshot.buyer.email,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter an email address';
    return EmailAddress.isValid(text) ? null : 'Enter a valid email address';
  }

  Future<void> _send() async {
    if (_sending) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    final recipient = _controller.text.trim();
    try {
      final report = await InvoiceService.emailInvoice(
        invoice: widget.invoice,
        recipient: recipient,
      );
      if (!mounted) return;
      Navigator.pop(
        context,
        EmailInvoiceResult(recipient: recipient, report: report),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hidden = context.watch<PrivacyProvider>().hideSensitiveValues;

    return AlertDialog(
      title: const Text('Email invoice'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invoice ${widget.invoice.invoiceNumber} is sent as a PDF attachment.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                enabled: !_sending,
                autofocus: _controller.text.isEmpty,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                enableSuggestions: false,
                obscureText: hidden,
                obscuringCharacter: '•',
                textInputAction: TextInputAction.send,
                onFieldSubmitted: (_) => _send(),
                validator: _validate,
                decoration: const InputDecoration(labelText: 'Email address'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _sending ? null : _send,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppUi.controlRadius),
            ),
          ),
          child: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Send'),
        ),
      ],
    );
  }
}
