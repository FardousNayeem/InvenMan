import 'dart:convert';

class InvoiceStatuses {
  const InvoiceStatuses._();

  static const issued = 'issued';
  static const voided = 'void';
}

class DeliveryStatuses {
  const DeliveryStatuses._();

  static const pending = 'pending';
  static const sent = 'sent';
  static const failed = 'failed';
}

class DeliveryRoles {
  const DeliveryRoles._();

  static const buyer = 'buyer';
  static const shop = 'shop';
}

class InvoiceSeller {
  final String name;
  final String tagline;
  final String phone;
  final String email;
  final String address;
  final String website;
  final String taxId;

  const InvoiceSeller({
    required this.name,
    this.tagline = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.website = '',
    this.taxId = '',
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'tagline': tagline,
    'phone': phone,
    'email': email,
    'address': address,
    'website': website,
    'taxId': taxId,
  };

  factory InvoiceSeller.fromMap(Map<String, dynamic> m) => InvoiceSeller(
    name: m['name'] as String? ?? '',
    tagline: m['tagline'] as String? ?? '',
    phone: m['phone'] as String? ?? '',
    email: m['email'] as String? ?? '',
    address: m['address'] as String? ?? '',
    website: m['website'] as String? ?? '',
    taxId: m['taxId'] as String? ?? '',
  );
}

class InvoiceBuyer {
  final String name;
  final String phone;
  final String email;
  final String address;

  const InvoiceBuyer({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.address = '',
  });

  bool get isEmpty =>
      name.isEmpty && phone.isEmpty && email.isEmpty && address.isEmpty;

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'email': email,
    'address': address,
  };

  factory InvoiceBuyer.fromMap(Map<String, dynamic> m) => InvoiceBuyer(
    name: m['name'] as String? ?? '',
    phone: m['phone'] as String? ?? '',
    email: m['email'] as String? ?? '',
    address: m['address'] as String? ?? '',
  );
}

class InvoiceLine {
  final String description;
  final String detail;
  final int quantity;
  final double unitPrice;
  final double listPrice;

  const InvoiceLine({
    required this.description,
    this.detail = '',
    required this.quantity,
    required this.unitPrice,
    required this.listPrice,
  });

  double get total => unitPrice * quantity;

  /// Discount against MRP, never negative (a price above MRP is not shown as
  /// a negative discount).
  double get discount {
    final d = (listPrice - unitPrice) * quantity;
    return d > 0 ? d : 0;
  }

  Map<String, dynamic> toMap() => {
    'description': description,
    'detail': detail,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'listPrice': listPrice,
  };

  factory InvoiceLine.fromMap(Map<String, dynamic> m) => InvoiceLine(
    description: m['description'] as String? ?? '',
    detail: m['detail'] as String? ?? '',
    quantity: (m['quantity'] as num?)?.toInt() ?? 0,
    unitPrice: (m['unitPrice'] as num?)?.toDouble() ?? 0,
    listPrice: (m['listPrice'] as num?)?.toDouble() ?? 0,
  );
}

/// Installment terms as they stood when the invoice was issued.
class InvoiceInstallmentTerms {
  final double downPayment;
  final double financedAmount;
  final int months;
  final double monthlyAmount;
  final DateTime? firstDueDate;

  const InvoiceInstallmentTerms({
    required this.downPayment,
    required this.financedAmount,
    required this.months,
    required this.monthlyAmount,
    this.firstDueDate,
  });

  Map<String, dynamic> toMap() => {
    'downPayment': downPayment,
    'financedAmount': financedAmount,
    'months': months,
    'monthlyAmount': monthlyAmount,
    'firstDueDate': firstDueDate?.toIso8601String(),
  };

  factory InvoiceInstallmentTerms.fromMap(Map<String, dynamic> m) =>
      InvoiceInstallmentTerms(
        downPayment: (m['downPayment'] as num?)?.toDouble() ?? 0,
        financedAmount: (m['financedAmount'] as num?)?.toDouble() ?? 0,
        months: (m['months'] as num?)?.toInt() ?? 0,
        monthlyAmount: (m['monthlyAmount'] as num?)?.toDouble() ?? 0,
        firstDueDate: DateTime.tryParse(m['firstDueDate'] as String? ?? ''),
      );
}

/// Everything printed on an invoice, frozen at issue time. Later edits to the
/// shop profile, item or sale never change an issued invoice.
class InvoiceSnapshot {
  static const int schemaVersion = 1;

  final String invoiceNumber;
  final DateTime issuedAt;
  final InvoiceSeller seller;
  final InvoiceBuyer buyer;
  final List<InvoiceLine> lines;
  final String paymentType;
  final InvoiceInstallmentTerms? installment;
  final Map<String, int> warranties;
  final String currencyLabel;
  final String terms;
  final String footer;
  final int accentColor;
  final String letterheadLayout;
  final String paperFormat;
  final String? logoPath;

  const InvoiceSnapshot({
    required this.invoiceNumber,
    required this.issuedAt,
    required this.seller,
    required this.buyer,
    required this.lines,
    required this.paymentType,
    this.installment,
    this.warranties = const {},
    required this.currencyLabel,
    this.terms = '',
    this.footer = '',
    required this.accentColor,
    required this.letterheadLayout,
    required this.paperFormat,
    this.logoPath,
  });

  double get subtotalAtList =>
      lines.fold(0.0, (sum, l) => sum + l.listPrice * l.quantity);
  double get discountTotal => lines.fold(0.0, (sum, l) => sum + l.discount);
  double get total => lines.fold(0.0, (sum, l) => sum + l.total);

  double get paidAtSale => installment?.downPayment ?? total;
  double get balanceDue => installment?.financedAmount ?? 0;

  Map<String, dynamic> toMap() => {
    'v': schemaVersion,
    'invoiceNumber': invoiceNumber,
    'issuedAt': issuedAt.toIso8601String(),
    'seller': seller.toMap(),
    'buyer': buyer.toMap(),
    'lines': lines.map((l) => l.toMap()).toList(),
    'paymentType': paymentType,
    'installment': installment?.toMap(),
    'warranties': warranties,
    'currencyLabel': currencyLabel,
    'terms': terms,
    'footer': footer,
    'accentColor': accentColor,
    'letterheadLayout': letterheadLayout,
    'paperFormat': paperFormat,
    'logoPath': logoPath,
  };

  String toJson() => jsonEncode(toMap());

  factory InvoiceSnapshot.fromJson(String source) =>
      InvoiceSnapshot.fromMap(jsonDecode(source) as Map<String, dynamic>);

  factory InvoiceSnapshot.fromMap(Map<String, dynamic> m) {
    final rawWarranties = m['warranties'] as Map<String, dynamic>? ?? const {};
    final rawInstallment = m['installment'] as Map<String, dynamic>?;

    return InvoiceSnapshot(
      invoiceNumber: m['invoiceNumber'] as String? ?? '',
      issuedAt:
          DateTime.tryParse(m['issuedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      seller: InvoiceSeller.fromMap(
        m['seller'] as Map<String, dynamic>? ?? const {},
      ),
      buyer: InvoiceBuyer.fromMap(
        m['buyer'] as Map<String, dynamic>? ?? const {},
      ),
      lines: (m['lines'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(InvoiceLine.fromMap)
          .toList(),
      paymentType: m['paymentType'] as String? ?? 'direct',
      installment: rawInstallment == null
          ? null
          : InvoiceInstallmentTerms.fromMap(rawInstallment),
      warranties: rawWarranties.map((k, v) => MapEntry(k, (v as num).toInt())),
      currencyLabel: m['currencyLabel'] as String? ?? 'Tk',
      terms: m['terms'] as String? ?? '',
      footer: m['footer'] as String? ?? '',
      accentColor: (m['accentColor'] as num?)?.toInt() ?? 0xFF2B4A7C,
      letterheadLayout: m['letterheadLayout'] as String? ?? 'left',
      paperFormat: m['paperFormat'] as String? ?? 'a4',
      logoPath: m['logoPath'] as String?,
    );
  }

  InvoiceSnapshot copyWith({String? paperFormat, String? logoPath}) {
    return InvoiceSnapshot.fromMap({
      ...toMap(),
      'paperFormat': ?paperFormat,
      'logoPath': ?logoPath,
    });
  }
}

class Invoice {
  final int? id;
  final String invoiceNumber;
  final int? saleRecordId;
  final DateTime issuedAt;
  final InvoiceSnapshot snapshot;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Invoice({
    this.id,
    required this.invoiceNumber,
    required this.saleRecordId,
    required this.issuedAt,
    required this.snapshot,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isVoid => status == InvoiceStatuses.voided;

  factory Invoice.fromMap(Map<String, dynamic> m) => Invoice(
    id: m['id'] as int?,
    invoiceNumber: m['invoice_number'] as String,
    saleRecordId: m['sale_record_id'] as int?,
    issuedAt: DateTime.parse(m['issued_at'] as String),
    snapshot: InvoiceSnapshot.fromJson(m['snapshot_json'] as String),
    status: m['status'] as String? ?? InvoiceStatuses.issued,
    createdAt: DateTime.parse(m['created_at'] as String),
    updatedAt: DateTime.parse(m['updated_at'] as String),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'invoice_number': invoiceNumber,
    'sale_record_id': saleRecordId,
    'issued_at': issuedAt.toIso8601String(),
    'snapshot_json': snapshot.toJson(),
    'status': status,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}

class InvoiceDelivery {
  final int? id;
  final int invoiceId;
  final String recipient;
  final String role;
  final String status;
  final int attempts;
  final String? lastError;
  final DateTime? sentAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InvoiceDelivery({
    this.id,
    required this.invoiceId,
    required this.recipient,
    required this.role,
    required this.status,
    required this.attempts,
    this.lastError,
    this.sentAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isSent => status == DeliveryStatuses.sent;
  bool get isFailed => status == DeliveryStatuses.failed;
  bool get isPending => status == DeliveryStatuses.pending;

  factory InvoiceDelivery.fromMap(Map<String, dynamic> m) => InvoiceDelivery(
    id: m['id'] as int?,
    invoiceId: m['invoice_id'] as int,
    recipient: m['recipient'] as String,
    role: m['role'] as String,
    status: m['status'] as String,
    attempts: m['attempts'] as int? ?? 0,
    lastError: m['last_error'] as String?,
    sentAt: DateTime.tryParse(m['sent_at'] as String? ?? ''),
    createdAt: DateTime.parse(m['created_at'] as String),
    updatedAt: DateTime.parse(m['updated_at'] as String),
  );
}
