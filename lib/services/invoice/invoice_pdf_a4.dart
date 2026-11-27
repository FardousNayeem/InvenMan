part of 'invoice_pdf_renderer.dart';

/// A4 layout: letterhead, parties, paginated item table, totals, notes.
extension _A4Layout on _Renderer {
  pw.Page a4Page() {
    return pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4.copyWith(
          marginLeft: 40,
          marginRight: 40,
          marginTop: 36,
          marginBottom: 32,
        ),
        theme: _theme(9.5),
      ),
      footer: (ctx) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 12),
        child: pw.Text(
          'Invoice ${s.invoiceNumber}, page ${ctx.pageNumber} of ${ctx.pagesCount}',
          style: _text(7.5, color: InvoicePdfRenderer._muted),
        ),
      ),
      build: (ctx) => [
        _a4Letterhead(),
        pw.SizedBox(height: 10),
        pw.Divider(height: 1.2, thickness: 1.2, color: accent),
        pw.SizedBox(height: 18),
        _a4Title(),
        pw.SizedBox(height: 16),
        _a4Parties(),
        pw.SizedBox(height: 20),
        _a4Items(),
        pw.SizedBox(height: 14),
        _a4Totals(),
        ..._a4Notes(),
        pw.SizedBox(height: 22),
        pw.Text(_footerText, style: _text(9, color: InvoicePdfRenderer._muted)),
      ],
    );
  }

  pw.Widget _a4Letterhead() {
    final centred = s.letterheadLayout == LetterheadLayouts.center;
    final align = centred ? pw.TextAlign.center : pw.TextAlign.left;
    final small = _text(8.5, color: InvoicePdfRenderer._muted);
    final contact = _contactParts;

    final text = <pw.Widget>[
      pw.Text(s.seller.name, style: _bold(18), textAlign: align),
      if (s.seller.tagline.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 1),
          child: pw.Text(
            s.seller.tagline,
            style: _text(9.5, color: InvoicePdfRenderer._muted),
            textAlign: align,
          ),
        ),
      pw.SizedBox(height: 4),
      if (s.seller.address.isNotEmpty)
        pw.Text(s.seller.address, style: small, textAlign: align),
      if (contact.isNotEmpty)
        pw.Text(contact.join('   |   '), style: small, textAlign: align),
      if (s.seller.taxId.isNotEmpty)
        pw.Text('Tax ID: ${s.seller.taxId}', style: small, textAlign: align),
    ];

    if (centred) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null) ...[_logo(56, 160), pw.SizedBox(height: 8)],
          ...text,
        ],
      );
    }
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (logo != null) ...[_logo(56, 120), pw.SizedBox(width: 14)],
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: text,
          ),
        ),
      ],
    );
  }

  pw.Widget _a4Title() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('Invoice', style: _bold(20, color: accent)),
            if (isVoid) ...[
              pw.SizedBox(width: 12),
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Text(
                  'VOID',
                  style: _bold(13, color: InvoicePdfRenderer._void),
                ),
              ),
            ],
          ],
        ),
        if (isVoid)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(
              'This invoice was voided.',
              style: _text(9.5, color: InvoicePdfRenderer._void),
            ),
          ),
      ],
    );
  }

  pw.Widget _label(String text, {double size = 8}) => pw.Text(
    text,
    style: _bold(
      size,
      color: InvoicePdfRenderer._muted,
    ).copyWith(letterSpacing: 0.3),
  );

  pw.Widget _a4Parties() {
    final b = s.buyer;
    final buyer = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _label('Billed to'),
        pw.SizedBox(height: 4),
        if (b.isEmpty)
          pw.Text('Walk-in customer', style: _text(10))
        else ...[
          if (b.name.isNotEmpty) pw.Text(b.name, style: _bold(10.5)),
          if (b.phone.isNotEmpty) pw.Text(b.phone),
          if (b.email.isNotEmpty) pw.Text(b.email),
          if (b.address.isNotEmpty) pw.Text(b.address),
        ],
      ],
    );

    pw.TableRow meta(String k, String v) => pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3, right: 14),
          child: pw.Text(k, style: _text(9, color: InvoicePdfRenderer._muted)),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Text(v, style: _bold(9.5), textAlign: pw.TextAlign.right),
        ),
      ],
    );

    final details = pw.Table(
      defaultColumnWidth: const pw.IntrinsicColumnWidth(),
      children: [
        meta('Invoice number', s.invoiceNumber),
        meta('Date', _issued),
        meta('Payment', _paymentLabel),
      ],
    );

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: buyer),
        pw.SizedBox(width: 24),
        details,
      ],
    );
  }

  pw.Widget _a4Items() {
    const pad = pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4);
    final head = _bold(8.5, color: accent);

    pw.Widget cell(pw.Widget child, {bool right = false}) => pw.Container(
      padding: pad,
      alignment: right ? pw.Alignment.topRight : pw.Alignment.topLeft,
      child: child,
    );

    final header = pw.TableRow(
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 0.8)),
      ),
      children: [
        cell(pw.Text('#', style: head)),
        cell(pw.Text('Item', style: head)),
        cell(pw.Text('Qty', style: head), right: true),
        cell(pw.Text('Unit price', style: head), right: true),
        cell(pw.Text('Amount', style: head), right: true),
      ],
    );

    const rowLine = pw.BoxDecoration(
      border: pw.Border(
        bottom: pw.BorderSide(color: InvoicePdfRenderer._hairline, width: 0.5),
      ),
    );

    final rows = <pw.TableRow>[];
    for (var i = 0; i < s.lines.length; i++) {
      final l = s.lines[i];
      rows.add(
        pw.TableRow(
          decoration: rowLine,
          children: [
            cell(
              pw.Text(
                '${i + 1}',
                style: _text(9, color: InvoicePdfRenderer._muted),
              ),
            ),
            cell(
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(l.description, style: _text(9.5)),
                  if (l.detail.isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 1),
                      child: pw.Text(
                        l.detail,
                        style: _text(8, color: InvoicePdfRenderer._muted),
                      ),
                    ),
                ],
              ),
            ),
            cell(pw.Text('${l.quantity}'), right: true),
            cell(pw.Text(_m(l.unitPrice)), right: true),
            cell(pw.Text(_m(l.total)), right: true),
          ],
        ),
      );
    }

    return pw.Table(
      columnWidths: const {
        0: pw.FixedColumnWidth(24),
        1: pw.FlexColumnWidth(),
        2: pw.FixedColumnWidth(40),
        3: pw.FixedColumnWidth(84),
        4: pw.FixedColumnWidth(90),
      },
      tableWidth: pw.TableWidth.max,
      children: [header, ...rows],
    );
  }

  pw.Widget _totalRow(
    String label,
    String value, {
    bool strong = false,
    double size = 9.5,
    double gap = 3,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: gap),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: strong
                  ? _bold(size)
                  : _text(size, color: InvoicePdfRenderer._muted),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Text(value, style: strong ? _bold(size) : _text(size)),
        ],
      ),
    );
  }

  pw.Widget _a4Totals() {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.SizedBox(
        width: 250,
        child: pw.Column(
          children: [
            if (s.discountTotal > 0) ...[
              _totalRow('MRP total', _m(s.subtotalAtList)),
              _totalRow('Discount', _m(-s.discountTotal)),
            ],
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 6),
              child: pw.Divider(
                height: 0.5,
                thickness: 0.5,
                color: InvoicePdfRenderer._hairline,
              ),
            ),
            _totalRow('Total', _m(s.total), strong: true, size: 13, gap: 6),
            pw.SizedBox(height: 6),
            for (final e in _paymentRows()) _totalRow(e.key, e.value, size: 9),
          ],
        ),
      ),
    );
  }

  List<pw.Widget> _a4Notes() {
    return [
      if (s.warranties.isNotEmpty) ...[
        pw.SizedBox(height: 20),
        _label('Warranty'),
        pw.SizedBox(height: 4),
        for (final w in s.warranties.entries)
          pw.Text('${w.key}: ${_Renderer._months(w.value)}'),
      ],
      if (s.terms.trim().isNotEmpty) ...[
        pw.SizedBox(height: 16),
        _label('Terms'),
        pw.SizedBox(height: 4),
        pw.Text(
          s.terms.trim(),
          style: _text(8.5, color: InvoicePdfRenderer._muted),
        ),
      ],
    ];
  }
}
