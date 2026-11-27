import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/files/file_export_service.dart';
import 'package:invenman/services/invoice/invoice_service.dart';

enum InvoiceAction { download, print, share, email, retry }

/// The invoice sheet's state: the invoice, one rendered PDF per paper format,
/// its email deliveries, and the one action running at a time.
class SaleInvoiceController extends ChangeNotifier {
  final int saleRecordId;

  SaleInvoiceController(this.saleRecordId);

  Invoice? _invoice;
  bool _loading = true;
  Object? _loadError;
  String _format = PaperFormats.a4;
  final Map<String, Uint8List> _bytes = {};
  final Set<String> _inFlight = {};
  final Map<String, Object> _renderErrors = {};
  List<InvoiceDelivery> _deliveries = const [];
  InvoiceAction? _busy;
  int? _busyDeliveryId;
  bool _disposed = false;

  Invoice? get invoice => _invoice;
  bool get loading => _loading;
  Object? get loadError => _loadError;
  String get format => _format;
  Uint8List? get currentBytes => _bytes[_format];
  Object? get renderError => _renderErrors[_format];
  List<InvoiceDelivery> get deliveries => _deliveries;
  InvoiceAction? get busy => _busy;
  int? get busyDeliveryId => _busyDeliveryId;
  bool get actionsEnabled => _busy == null && currentBytes != null;

  // share_plus cannot share files on Linux.
  bool get canShare => !Platform.isLinux;

  bool get isReceipt => _format == PaperFormats.receipt80;

  PdfPageFormat get pageFormat =>
      isReceipt ? PdfPageFormat.roll80 : PdfPageFormat.a4;

  String get fileName {
    final base = InvoiceService.fileName(_invoice!);
    if (!isReceipt) return base;
    return '${base.substring(0, base.length - 4)}_receipt.pdf';
  }

  /// Issues the invoice first for sales recorded before invoicing.
  Future<Invoice?> load() async {
    _loading = true;
    _loadError = null;
    _notify();
    try {
      final invoice = await InvoiceService.invoiceForSale(saleRecordId);
      if (_disposed) return null;
      _invoice = invoice;
      _format = invoice.snapshot.paperFormat == PaperFormats.receipt80
          ? PaperFormats.receipt80
          : PaperFormats.a4;
      _loading = false;
      _notify();
      render();
      loadDeliveries();
      return invoice;
    } catch (e) {
      _loading = false;
      _loadError = e;
      _notify();
      return null;
    }
  }

  Future<void> render() async {
    final invoice = _invoice;
    final format = _format;
    if (invoice == null) return;
    if (_bytes.containsKey(format) || _inFlight.contains(format)) return;

    _inFlight.add(format);
    _renderErrors.remove(format);
    _notify();
    try {
      _bytes[format] = await InvoiceService.pdfBytes(
        invoice,
        paperFormat: format,
      );
    } catch (e) {
      _renderErrors[format] = e;
    } finally {
      _inFlight.remove(format);
      _notify();
    }
  }

  /// The list is secondary, so a failed read leaves the old one.
  Future<void> loadDeliveries() async {
    final id = _invoice?.id;
    if (id == null) return;
    try {
      _deliveries = await InvoiceService.deliveries(id);
      _notify();
    } catch (_) {}
  }

  void selectFormat(String format) {
    if (format == _format || _busy != null) return;
    _format = format;
    _notify();
    render();
  }

  /// Runs [body] as [action] unless another action is running. Errors are
  /// rethrown after the busy state clears.
  Future<void> run(
    InvoiceAction action,
    Future<void> Function() body, {
    int? deliveryId,
  }) async {
    if (_busy != null) return;
    _busy = action;
    _busyDeliveryId = deliveryId;
    _notify();
    try {
      await body();
    } finally {
      _busy = null;
      _busyDeliveryId = null;
      _notify();
    }
  }

  /// True when the file was saved.
  Future<bool> download() => FileExportService.saveBytes(
    dialogTitle: 'Save invoice',
    fileName: fileName,
    allowedExtensions: const ['pdf'],
    bytes: currentBytes!,
  );

  Future<void> printPdf() {
    final bytes = currentBytes!;
    return Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: fileName,
      format: pageFormat,
    );
  }

  Future<void> share() async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            currentBytes!,
            name: fileName,
            mimeType: 'application/pdf',
          ),
        ],
        fileNameOverrides: [fileName],
        subject: 'Invoice ${_invoice!.invoiceNumber}',
      ),
    );
  }

  Future<DeliveryReport> retry(InvoiceDelivery delivery) async {
    final report = await InvoiceService.emailInvoice(
      invoice: _invoice!,
      recipient: delivery.recipient,
    );
    await afterEmail();
    return report;
  }

  /// Refreshes the delivery list and tells other screens an email went out.
  Future<void> afterEmail() async {
    await loadDeliveries();
    DataChanges.instance.notify({DataScope.sales});
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
