import 'package:flutter/widgets.dart';

import 'package:invenman/models/shop_profile.dart';

/// Text controllers behind the shop profile form. The screen owns and
/// disposes them; ShopProfileController reads them to build the profile.
class ShopProfileFields {
  static const gmailHost = 'smtp.gmail.com';

  final shopName = TextEditingController();
  final tagline = TextEditingController();
  final owner = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final address = TextEditingController();
  final website = TextEditingController();
  final taxId = TextEditingController();
  final currency = TextEditingController();
  final prefix = TextEditingController();
  final nextNumber = TextEditingController();
  final terms = TextEditingController();
  final footer = TextEditingController();
  final smtpHost = TextEditingController();
  final smtpPort = TextEditingController();
  final smtpUser = TextEditingController();
  final password = TextEditingController();

  List<TextEditingController> get all => [
    shopName,
    tagline,
    owner,
    phone,
    email,
    address,
    website,
    taxId,
    currency,
    prefix,
    nextNumber,
    terms,
    footer,
    smtpHost,
    smtpPort,
    smtpUser,
    password,
  ];

  /// Fields whose text changes what else the form shows.
  List<TextEditingController> get watched => [
    shopName,
    email,
    prefix,
    nextNumber,
    password,
  ];

  int? get typedNextNumber => int.tryParse(nextNumber.text.trim());

  bool get isGmailHost => smtpHost.text.trim().toLowerCase() == gmailHost;

  void fill(ShopProfile profile) {
    shopName.text = profile.shopName;
    tagline.text = profile.tagline;
    owner.text = profile.ownerName;
    phone.text = profile.phone;
    email.text = profile.email;
    address.text = profile.address;
    website.text = profile.website;
    taxId.text = profile.taxId;
    currency.text = profile.currencyLabel;
    prefix.text = profile.invoicePrefix;
    nextNumber.text = '${profile.nextInvoiceNumber}';
    terms.text = profile.invoiceTerms;
    footer.text = profile.invoiceFooter;
    smtpHost.text = profile.smtpHost;
    smtpPort.text = '${profile.smtpPort}';
    smtpUser.text = profile.smtpUsername;
  }

  void dispose() {
    for (final c in all) {
      c.dispose();
    }
  }
}
