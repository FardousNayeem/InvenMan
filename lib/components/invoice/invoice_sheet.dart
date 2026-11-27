import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/invoice/compose_email_dialog.dart';
import 'package:invenman/components/invoice/email_invoice_dialog.dart';
import 'package:invenman/components/invoice/invoice_delivery_list.dart';
import 'package:invenman/components/invoice/invoice_sheet_parts.dart';
import 'package:invenman/controllers/sale_invoice_controller.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/theme/app_ui.dart';

const double _wideBreakpoint = 760;

/// Opens the invoice of a sale: a full-height sheet on phones, a dialog on
/// wide screens. Issues the invoice first for sales recorded before invoicing.
Future<void> showInvoiceSheet(
  BuildContext context, {
  required int saleRecordId,
  ValueChanged<Invoice>? onInvoiceLoaded,
}) {
  final sheet = _InvoiceSheet(
    saleRecordId: saleRecordId,
    onInvoiceLoaded: onInvoiceLoaded,
  );

  if (MediaQuery.sizeOf(context).width >= _wideBreakpoint) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final height = MediaQuery.sizeOf(dialogContext).height;
        return Dialog(
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 720,
              maxHeight: height * 0.92,
            ),
            child: sheet,
          ),
        );
      },
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppUi.dialogRadius),
      ),
    ),
    builder: (sheetContext) =>
        SizedBox(height: MediaQuery.sizeOf(sheetContext).height, child: sheet),
  );
}

class _InvoiceSheet extends StatefulWidget {
  final int saleRecordId;
  final ValueChanged<Invoice>? onInvoiceLoaded;

  const _InvoiceSheet({required this.saleRecordId, this.onInvoiceLoaded});

  @override
  State<_InvoiceSheet> createState() => _InvoiceSheetState();
}

class _InvoiceSheetState extends State<_InvoiceSheet> {
  // Snackbars of the page behind would be covered by the sheet.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final SaleInvoiceController _c = SaleInvoiceController(
    widget.saleRecordId,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final invoice = await _c.load();
    if (invoice != null && mounted) widget.onInvoiceLoaded?.call(invoice);
  }

  void _toast(String message, {bool error = false}) {
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _run(
    InvoiceAction action,
    Future<void> Function() body, {
    int? deliveryId,
  }) async {
    try {
      await _c.run(action, body, deliveryId: deliveryId);
    } catch (e) {
      if (mounted) _toast(errorText(e), error: true);
    }
  }

  Future<void> _download() => _run(InvoiceAction.download, () async {
    final saved = await _c.download();
    if (saved && mounted) _toast('Invoice saved.');
  });

  Future<void> _print() => _run(InvoiceAction.print, _c.printPdf);

  Future<void> _share() => _run(InvoiceAction.share, _c.share);

  Future<void> _email() => _run(InvoiceAction.email, () async {
    final profiles = ShopProfileProvider.instance;
    await profiles.ensureLoaded();
    if (!mounted) return;
    final invoice = _c.invoice!;
    if (profiles.profile.emailMode == EmailModes.app) {
      final composed = await showComposeEmailDialog(context, invoice: invoice);
      if (composed == null || !mounted) return;
      _toast(
        composed.attached
            ? 'Opened in your email app. Tap Send there.'
            : 'Your mail app could not take the attachment. The PDF was saved; attach it before sending.',
      );
      return;
    }
    final result = await showEmailInvoiceDialog(context, invoice: invoice);
    if (result == null || !mounted) return;
    await _c.afterEmail();
    _reportDelivery(result.report, recipient: result.recipient);
  });

  Future<void> _retry(InvoiceDelivery delivery) =>
      _run(InvoiceAction.retry, () async {
        final report = await _c.retry(delivery);
        _reportDelivery(report, recipient: delivery.recipient);
      }, deliveryId: delivery.id);

  void _reportDelivery(DeliveryReport report, {required String recipient}) {
    if (!mounted) return;
    final hidden = context.read<PrivacyProvider>().hideSensitiveValues;
    if (report.notConfigured) {
      _toast(
        'Email is not set up. Add your mail account in Shop profile.',
        error: true,
      );
    } else if (report.failed > 0) {
      _toast(report.firstError ?? 'The email could not be sent.', error: true);
    } else if (report.sent > 0) {
      _toast(hidden ? 'Sent.' : 'Sent to $recipient');
    } else {
      // Another send (for example right after the sale) holds the queue.
      _toast('Another send is in progress. Check again in a moment.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: cs.surface,
        body: SafeArea(
          top: false,
          child: ListenableBuilder(
            listenable: _c,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InvoiceSheetHeader(invoice: _c.invoice),
                Divider(height: 1, color: cs.outlineVariant),
                Expanded(child: _body(cs)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(ColorScheme cs) {
    if (_c.loading) return const AppLoadingView();
    final invoice = _c.invoice;
    if (_c.loadError != null || invoice == null) {
      return InvoiceProblem(
        message: _c.loadError == null
            ? 'The invoice could not be opened.'
            : errorText(_c.loadError!),
        onRetry: _load,
      );
    }
    final enabled = _c.actionsEnabled;

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 560;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: PaperFormats.a4, label: Text('A4')),
                  ButtonSegment(
                    value: PaperFormats.receipt80,
                    label: Text('Receipt'),
                  ),
                ],
                selected: {_c.format},
                onSelectionChanged: _c.busy != null
                    ? null
                    : (value) => _c.selectFormat(value.first),
              ),
            ),
            Expanded(child: _preview(cs)),
            Divider(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: InvoiceActionGrid(
                columns: narrow ? 2 : 4,
                children: [
                  InvoiceActionButton(
                    label: 'Download PDF',
                    icon: Icons.download_rounded,
                    busy: _c.busy == InvoiceAction.download,
                    onPressed: enabled ? _download : null,
                  ),
                  InvoiceActionButton(
                    label: 'Print',
                    icon: Icons.print_rounded,
                    busy: _c.busy == InvoiceAction.print,
                    onPressed: enabled ? _print : null,
                  ),
                  if (_c.canShare)
                    InvoiceActionButton(
                      label: 'Share',
                      icon: Icons.share_rounded,
                      busy: _c.busy == InvoiceAction.share,
                      onPressed: enabled ? _share : null,
                    ),
                  InvoiceActionButton(
                    label: 'Email invoice',
                    icon: Icons.mail_outline_rounded,
                    primary: true,
                    busy: _c.busy == InvoiceAction.email,
                    onPressed: enabled && !invoice.isVoid ? _email : null,
                  ),
                ],
              ),
            ),
            if (invoice.isVoid)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(
                  'This sale was voided. The invoice can be kept or printed but not emailed.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (_c.deliveries.isNotEmpty)
              InvoiceDeliveryList(
                deliveries: _c.deliveries,
                canRetry: _c.busy == null && !invoice.isVoid,
                busyDeliveryId: _c.busyDeliveryId,
                onRetry: _retry,
              ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }

  Widget _preview(ColorScheme cs) {
    final renderError = _c.renderError;
    if (renderError != null) {
      return InvoiceProblem(
        message: errorText(renderError),
        onRetry: _c.render,
      );
    }
    final bytes = _c.currentBytes;
    if (bytes == null) return const AppLoadingView();
    return PdfPreview(
      key: ValueKey(_c.format),
      build: (_) async => bytes,
      initialPageFormat: _c.pageFormat,
      allowPrinting: false,
      allowSharing: false,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      useActions: false,
      pdfFileName: _c.fileName,
      maxPageWidth: 680,
      scrollViewDecoration: BoxDecoration(color: cs.surfaceContainerHighest),
      pdfPreviewPageDecoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: cs.outlineVariant),
      ),
      loadingWidget: const CircularProgressIndicator(),
      onError: (context, _) => const InvoiceProblem(
        message: 'The preview could not be shown. Download PDF still works.',
      ),
    );
  }
}
