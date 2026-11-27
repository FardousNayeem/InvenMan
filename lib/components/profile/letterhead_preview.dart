import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_font_cache.dart';
import 'package:invenman/services/invoice/invoice_pdf_renderer.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';

/// A sample invoice built from the unsaved form, so the owner can judge the
/// letterhead before saving anything.
InvoiceSnapshot sampleInvoiceFor(ShopProfile p) {
  const phone = 'Samsung Galaxy A15 (6/128)';
  return InvoiceSnapshot(
    invoiceNumber: ShopProfileRepository.formatInvoiceNumber(
      p.invoicePrefix,
      p.nextInvoiceNumber,
    ),
    issuedAt: DateTime.now(),
    seller: InvoiceSeller(
      name: p.hasShopName ? p.shopName.trim() : 'Your shop name',
      tagline: p.tagline.trim(),
      phone: p.phone.trim(),
      email: p.email.trim(),
      address: p.address.trim(),
      website: p.website.trim(),
      taxId: p.taxId.trim(),
    ),
    buyer: const InvoiceBuyer(name: 'Sample customer', phone: '01700 000000'),
    lines: const [
      InvoiceLine(
        description: phone,
        detail: 'IMEI 350000000000000',
        quantity: 1,
        unitPrice: 18500,
        listPrice: 19500,
      ),
      InvoiceLine(
        description: 'Tempered glass',
        quantity: 2,
        unitPrice: 150,
        listPrice: 150,
      ),
    ],
    paymentType: PaymentTypes.direct,
    warranties: p.showWarranty ? const {phone: 12} : const {},
    currencyLabel: p.currencyLabel.trim().isEmpty
        ? 'Tk'
        : p.currencyLabel.trim(),
    terms: p.invoiceTerms.trim(),
    footer: p.invoiceFooter.trim(),
    accentColor: p.accentColor,
    letterheadLayout: p.letterheadLayout,
    paperFormat: p.paperFormat,
    logoPath: p.logoPath,
  );
}

Future<void> showLetterheadPreview(BuildContext context, ShopProfile profile) {
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog.fullscreen(
      child: _LetterheadPreview(snapshot: sampleInvoiceFor(profile)),
    ),
  );
}

class _LetterheadPreview extends StatefulWidget {
  final InvoiceSnapshot snapshot;

  const _LetterheadPreview({required this.snapshot});

  @override
  State<_LetterheadPreview> createState() => _LetterheadPreviewState();
}

class _LetterheadPreviewState extends State<_LetterheadPreview> {
  late final Future<Uint8List> _pdf = _render();

  Future<Uint8List> _render() async {
    final fonts = await InvoiceFontCache.instance.fonts();
    Uint8List? logo;
    final path = widget.snapshot.logoPath;
    if (path != null) {
      final file = File(path);
      if (await file.exists()) logo = await file.readAsBytes();
    }
    return InvoicePdfRenderer.render(
      widget.snapshot,
      fonts: fonts,
      logoBytes: logo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Letterhead preview'),
        leading: IconButton(
          tooltip: 'Close preview',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: FutureBuilder<Uint8List>(
        future: _pdf,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  errorText(snap.error!),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.error),
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final bytes = snap.data!;
          return PdfPreview(
            build: (_) async => bytes,
            initialPageFormat:
                widget.snapshot.paperFormat == PaperFormats.receipt80
                ? PdfPageFormat.roll80
                : PdfPageFormat.a4,
            useActions: false,
            allowPrinting: false,
            allowSharing: false,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            scrollViewDecoration: BoxDecoration(color: cs.surfaceContainer),
          );
        },
      ),
    );
  }
}
