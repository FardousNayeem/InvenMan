import 'dart:async';

import 'package:flutter/material.dart';

import 'package:invenman/app/actions/sell_item_action.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/invoice/compose_email_dialog.dart';
import 'package:invenman/components/invoice/invoice_sheet.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_service.dart';

/// Confirms a sale with its invoice number. With automatic email the queued
/// emails are sent in the background; with the email app mode, the action
/// opens the compose box when the buyer gave an address.
Future<void> announceSaleInvoice(
  BuildContext context,
  SaleOutcome outcome,
) async {
  ShopProfile? profile;
  Invoice? invoice;
  try {
    await ShopProfileProvider.instance.ensureLoaded();
    profile = ShopProfileProvider.instance.profile;
    invoice = await InvoiceService.findForSale(outcome.saleRecordId);
  } catch (_) {}
  if (!context.mounted) return;

  final offerCompose =
      profile?.emailMode == EmailModes.app &&
      invoice != null &&
      invoice.snapshot.buyer.email.isNotEmpty;

  final messenger = ScaffoldMessenger.of(context);
  // The caller's screen may be gone by the time View is tapped, so the sheet
  // opens from the navigator instead.
  final navigator = Navigator.of(context);

  void view() {
    if (!navigator.mounted) return;
    showInvoiceSheet(navigator.context, saleRecordId: outcome.saleRecordId);
  }

  void compose() {
    if (!navigator.mounted || invoice == null) return;
    showComposeEmailDialog(navigator.context, invoice: invoice);
  }

  messenger.showSnackBar(
    SnackBar(
      content: Text('Sale recorded. Invoice ${outcome.invoiceNumber}.'),
      action: offerCompose
          ? SnackBarAction(label: 'Email', onPressed: compose)
          : SnackBarAction(label: 'View', onPressed: view),
      persist: false,
      duration: const Duration(seconds: 8),
    ),
  );

  if (profile?.sendsAutomatically ?? false) {
    unawaited(_deliverInBackground(messenger, outcome, view));
  }
}

Future<void> _deliverInBackground(
  ScaffoldMessengerState messenger,
  SaleOutcome outcome,
  VoidCallback view,
) async {
  final DeliveryReport report;
  try {
    report = await InvoiceService.deliverPending(invoiceId: outcome.invoiceId);
  } catch (_) {
    // The rows stay queued and show as waiting in the invoice sheet.
    return;
  }
  if (report.sent > 0 || report.failed > 0) {
    DataChanges.instance.notify({DataScope.sales});
  }
  if (!messenger.mounted) return;

  if (report.failed > 0) {
    final reason = trimEndStop(
      report.firstError ?? 'the mail server refused it',
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Invoice email failed: $reason. Open the invoice to try again.',
        ),
        action: SnackBarAction(label: 'View', onPressed: view),
        persist: false,
        duration: const Duration(seconds: 8),
      ),
    );
  } else if (report.sent > 0) {
    messenger.showSnackBar(const SnackBar(content: Text('Invoice emailed.')));
  }
}

String trimEndStop(String text) {
  final trimmed = text.trim();
  return trimmed.endsWith('.')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
}
