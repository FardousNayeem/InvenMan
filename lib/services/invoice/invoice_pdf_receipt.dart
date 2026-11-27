part of 'invoice_pdf_renderer.dart';

/// 80 mm roll receipt: one growing page, centred and compact.
extension _ReceiptLayout on _Renderer {
  pw.Page receiptPage() {
    const margin = 4 * PdfPageFormat.mm;
    return pw.Page(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.roll80.copyWith(
          marginLeft: margin,
          marginRight: margin,
          marginTop: margin,
          marginBottom: margin,
        ),
        theme: _theme(8),
      ),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          ..._receiptLetterhead(),
          pw.SizedBox(height: 5),
          pw.Divider(height: 1.2, thickness: 1.2, color: accent),
          pw.SizedBox(height: 5),
          ..._receiptMeta(),
          _receiptRule(),
          ..._receiptItems(),
          _receiptRule(),
          ..._receiptTotals(),
          ..._receiptNotes(),
          pw.SizedBox(height: 8),
          pw.Text(_footerText, style: _text(8), textAlign: pw.TextAlign.center),
        ],
      ),
    );
  }

  pw.Widget _receiptRule() => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Divider(
      height: 0.5,
      thickness: 0.5,
      color: InvoicePdfRenderer._hairline,
    ),
  );

  List<pw.Widget> _receiptLetterhead() {
    const c = pw.TextAlign.center;
    final small = _text(7.5, color: InvoicePdfRenderer._muted);
    final contact = _contactParts;
    return [
      if (logo != null) ...[
        pw.Center(child: _logo(36, 120)),
        pw.SizedBox(height: 4),
      ],
      pw.Text(s.seller.name, style: _bold(11), textAlign: c),
      if (s.seller.tagline.isNotEmpty)
        pw.Text(s.seller.tagline, style: small, textAlign: c),
      if (s.seller.address.isNotEmpty)
        pw.Text(s.seller.address, style: small, textAlign: c),
      for (final p in contact) pw.Text(p, style: small, textAlign: c),
      if (s.seller.taxId.isNotEmpty)
        pw.Text('Tax ID: ${s.seller.taxId}', style: small, textAlign: c),
    ];
  }

  pw.Widget _kv(String k, String v, {bool strong = false, double size = 8}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 1.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(
              k,
              style: strong
                  ? _bold(size)
                  : _text(size, color: InvoicePdfRenderer._muted),
            ),
          ),
          pw.SizedBox(width: 6),
          pw.Text(v, style: strong ? _bold(size) : _text(size)),
        ],
      ),
    );
  }

  List<pw.Widget> _receiptMeta() {
    final b = s.buyer;
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text('Invoice', style: _bold(10, color: accent)),
          if (isVoid) ...[
            pw.SizedBox(width: 6),
            pw.Text('VOID', style: _bold(10, color: InvoicePdfRenderer._void)),
          ],
        ],
      ),
      if (isVoid)
        pw.Text(
          'This invoice was voided.',
          style: _text(8, color: InvoicePdfRenderer._void),
          textAlign: pw.TextAlign.center,
        ),
      pw.SizedBox(height: 3),
      _kv('Invoice number', s.invoiceNumber),
      _kv('Date', _issued),
      _kv('Payment', _paymentLabel),
      pw.SizedBox(height: 3),
      if (b.isEmpty)
        _kv('Billed to', 'Walk-in customer')
      else ...[
        pw.Text('Billed to', style: _text(8, color: InvoicePdfRenderer._muted)),
        if (b.name.isNotEmpty) pw.Text(b.name, style: _bold(8.5)),
        if (b.phone.isNotEmpty) pw.Text(b.phone),
        if (b.email.isNotEmpty) pw.Text(b.email),
        if (b.address.isNotEmpty) pw.Text(b.address),
      ],
    ];
  }

  List<pw.Widget> _receiptItems() {
    return [
      for (final l in s.lines)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(l.description, style: _bold(8.5)),
              if (l.detail.isNotEmpty)
                pw.Text(
                  l.detail,
                  style: _text(7.5, color: InvoicePdfRenderer._muted),
                ),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      '${l.quantity} x ${_m(l.unitPrice)}',
                      style: _text(8, color: InvoicePdfRenderer._muted),
                    ),
                  ),
                  pw.SizedBox(width: 6),
                  pw.Text(_m(l.total), style: _text(8.5)),
                ],
              ),
            ],
          ),
        ),
    ];
  }

  List<pw.Widget> _receiptTotals() {
    return [
      if (s.discountTotal > 0) ...[
        _kv('MRP total', _m(s.subtotalAtList)),
        _kv('Discount', _m(-s.discountTotal)),
      ],
      pw.SizedBox(height: 2),
      _kv('Total', _m(s.total), strong: true, size: 10),
      pw.SizedBox(height: 3),
      for (final e in _paymentRows()) _kv(e.key, e.value),
    ];
  }

  List<pw.Widget> _receiptNotes() {
    return [
      if (s.warranties.isNotEmpty) ...[
        _receiptRule(),
        pw.Text('Warranty', style: _bold(8)),
        for (final w in s.warranties.entries)
          pw.Text('${w.key}: ${_Renderer._months(w.value)}'),
      ],
      if (s.terms.trim().isNotEmpty) ...[
        _receiptRule(),
        pw.Text(
          s.terms.trim(),
          style: _text(7.5, color: InvoicePdfRenderer._muted),
        ),
      ],
    ];
  }
}
