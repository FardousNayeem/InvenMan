class LetterheadLayouts {
  const LetterheadLayouts._();

  static const left = 'left';
  static const center = 'center';
}

class PaperFormats {
  const PaperFormats._();

  static const a4 = 'a4';
  static const receipt80 = 'receipt80';
}

class EmailModes {
  const EmailModes._();

  /// Opens the device's mail app with the invoice attached; the user taps
  /// Send. Needs no setup and no stored password.
  static const app = 'app';

  /// Sends in the background through the shop's SMTP account.
  static const smtp = 'smtp';
}

class SmtpSecurity {
  const SmtpSecurity._();

  /// Implicit TLS, usually port 465.
  static const ssl = 'ssl';

  /// Plain connection upgraded with STARTTLS, usually port 587. Plaintext-only
  /// servers are deliberately not supported.
  static const starttls = 'starttls';
}

/// The shop's own details, printed on every invoice. One row per device. The
/// SMTP password is not here: it lives in the OS keychain (SecretStore) so it
/// never reaches the database or a backup file.
class ShopProfile {
  final String shopName;
  final String tagline;
  final String ownerName;
  final String phone;
  final String email;
  final String address;
  final String website;
  final String taxId;
  final String? logoPath;
  final int accentColor;
  final String letterheadLayout;
  final String paperFormat;
  final String currencyLabel;
  final String invoicePrefix;
  final int nextInvoiceNumber;
  final String invoiceTerms;
  final String invoiceFooter;
  final bool showWarranty;
  final String emailMode;
  final bool emailBuyer;
  final bool emailShopCopy;
  final String smtpHost;
  final int smtpPort;
  final String smtpSecurity;
  final String smtpUsername;
  final DateTime updatedAt;

  static const int defaultAccent = 0xFF2B4A7C;

  /// The teal default before v15; profiles still on it move to [defaultAccent].
  static const int legacyDefaultAccent = 0xFF1F6B5C;

  const ShopProfile({
    this.shopName = '',
    this.tagline = '',
    this.ownerName = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.website = '',
    this.taxId = '',
    this.logoPath,
    this.accentColor = defaultAccent,
    this.letterheadLayout = LetterheadLayouts.left,
    this.paperFormat = PaperFormats.a4,
    this.currencyLabel = 'Tk',
    this.invoicePrefix = 'INV',
    this.nextInvoiceNumber = 1,
    this.invoiceTerms = '',
    this.invoiceFooter = '',
    this.showWarranty = true,
    this.emailMode = EmailModes.app,
    this.emailBuyer = true,
    this.emailShopCopy = true,
    this.smtpHost = '',
    this.smtpPort = 465,
    this.smtpSecurity = SmtpSecurity.ssl,
    this.smtpUsername = '',
    required this.updatedAt,
  });

  bool get hasShopName => shopName.trim().isNotEmpty;

  bool get hasSmtpSettings =>
      smtpHost.trim().isNotEmpty && smtpUsername.trim().isNotEmpty;

  bool get sendsAutomatically =>
      emailMode == EmailModes.smtp && hasSmtpSettings;

  factory ShopProfile.empty() => ShopProfile(updatedAt: DateTime.now().toUtc());

  factory ShopProfile.fromMap(Map<String, dynamic> map) {
    return ShopProfile(
      shopName: map['shop_name'] as String? ?? '',
      tagline: map['tagline'] as String? ?? '',
      ownerName: map['owner_name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      address: map['address'] as String? ?? '',
      website: map['website'] as String? ?? '',
      taxId: map['tax_id'] as String? ?? '',
      logoPath: map['logo_path'] as String?,
      accentColor: (map['accent_color'] as int?) ?? defaultAccent,
      letterheadLayout:
          map['letterhead_layout'] as String? ?? LetterheadLayouts.left,
      paperFormat: map['paper_format'] as String? ?? PaperFormats.a4,
      currencyLabel: map['currency_label'] as String? ?? 'Tk',
      invoicePrefix: map['invoice_prefix'] as String? ?? 'INV',
      nextInvoiceNumber: (map['next_invoice_number'] as int?) ?? 1,
      invoiceTerms: map['invoice_terms'] as String? ?? '',
      invoiceFooter: map['invoice_footer'] as String? ?? '',
      showWarranty: (map['show_warranty'] as int? ?? 1) == 1,
      emailMode: map['email_mode'] as String? ?? EmailModes.app,
      emailBuyer: (map['email_buyer'] as int? ?? 1) == 1,
      emailShopCopy: (map['email_shop_copy'] as int? ?? 1) == 1,
      smtpHost: map['smtp_host'] as String? ?? '',
      smtpPort: (map['smtp_port'] as int?) ?? 465,
      smtpSecurity: map['smtp_security'] as String? ?? SmtpSecurity.ssl,
      smtpUsername: map['smtp_username'] as String? ?? '',
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  /// Columns the profile screen may write. `next_invoice_number` is excluded:
  /// it only moves inside the invoice-issuing transaction.
  Map<String, dynamic> toEditableMap() {
    return {
      'shop_name': shopName,
      'tagline': tagline,
      'owner_name': ownerName,
      'phone': phone,
      'email': email,
      'address': address,
      'website': website,
      'tax_id': taxId,
      'logo_path': logoPath,
      'accent_color': accentColor,
      'letterhead_layout': letterheadLayout,
      'paper_format': paperFormat,
      'currency_label': currencyLabel,
      'invoice_prefix': invoicePrefix,
      'invoice_terms': invoiceTerms,
      'invoice_footer': invoiceFooter,
      'show_warranty': showWarranty ? 1 : 0,
      'email_mode': emailMode,
      'email_buyer': emailBuyer ? 1 : 0,
      'email_shop_copy': emailShopCopy ? 1 : 0,
      'smtp_host': smtpHost,
      'smtp_port': smtpPort,
      'smtp_security': smtpSecurity,
      'smtp_username': smtpUsername,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ShopProfile copyWith({
    String? shopName,
    String? tagline,
    String? ownerName,
    String? phone,
    String? email,
    String? address,
    String? website,
    String? taxId,
    String? logoPath,
    bool clearLogo = false,
    int? accentColor,
    String? letterheadLayout,
    String? paperFormat,
    String? currencyLabel,
    String? invoicePrefix,
    int? nextInvoiceNumber,
    String? invoiceTerms,
    String? invoiceFooter,
    bool? showWarranty,
    String? emailMode,
    bool? emailBuyer,
    bool? emailShopCopy,
    String? smtpHost,
    int? smtpPort,
    String? smtpSecurity,
    String? smtpUsername,
    DateTime? updatedAt,
  }) {
    return ShopProfile(
      shopName: shopName ?? this.shopName,
      tagline: tagline ?? this.tagline,
      ownerName: ownerName ?? this.ownerName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      website: website ?? this.website,
      taxId: taxId ?? this.taxId,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      accentColor: accentColor ?? this.accentColor,
      letterheadLayout: letterheadLayout ?? this.letterheadLayout,
      paperFormat: paperFormat ?? this.paperFormat,
      currencyLabel: currencyLabel ?? this.currencyLabel,
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      nextInvoiceNumber: nextInvoiceNumber ?? this.nextInvoiceNumber,
      invoiceTerms: invoiceTerms ?? this.invoiceTerms,
      invoiceFooter: invoiceFooter ?? this.invoiceFooter,
      showWarranty: showWarranty ?? this.showWarranty,
      emailMode: emailMode ?? this.emailMode,
      emailBuyer: emailBuyer ?? this.emailBuyer,
      emailShopCopy: emailShopCopy ?? this.emailShopCopy,
      smtpHost: smtpHost ?? this.smtpHost,
      smtpPort: smtpPort ?? this.smtpPort,
      smtpSecurity: smtpSecurity ?? this.smtpSecurity,
      smtpUsername: smtpUsername ?? this.smtpUsername,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
