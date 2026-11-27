import 'package:flutter/foundation.dart';

import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/profile/shop_profile_fields.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/services/invoice/mail_transport.dart';
import 'package:invenman/services/invoice/shop_profile_service.dart';
import 'package:invenman/services/media/image_service.dart';

enum MailPreset { gmail, other }

/// Shop profile form state outside the text fields: choices, logo staging,
/// stored password handling, dirty tracking, save and the test email.
class ShopProfileController extends ChangeNotifier {
  static const maxInvoiceNumber = 99999999;

  final ShopProfileFields fields;
  final ShopProfileProvider _provider;

  ShopProfileController(this.fields, {ShopProfileProvider? provider})
    : _provider = provider ?? ShopProfileProvider.instance {
    for (final c in fields.watched) {
      c.addListener(_onTextChanged);
    }
  }

  ShopProfile? _loaded;
  Object? _loadError;
  Map<String, dynamic>? _baseline;
  bool _disposed = false;

  String? _originalLogo;
  String? _logoPath;
  int _accent = ShopProfile.defaultAccent;
  String _layout = LetterheadLayouts.left;
  String _paper = PaperFormats.a4;
  bool _showWarranty = true;
  bool _emailBuyer = true;
  bool _emailShopCopy = true;
  String _emailMode = EmailModes.app;
  String _security = SmtpSecurity.ssl;
  MailPreset _preset = MailPreset.other;

  bool _hasStoredPassword = false;
  bool _removePassword = false;
  bool _showPassword = false;

  bool _saving = false;
  bool _pickingLogo = false;
  bool _testing = false;
  bool _saved = false;
  String? _saveError;
  String? _testResult;
  bool _testOk = false;

  ShopProfile? get loaded => _loaded;
  Object? get loadError => _loadError;
  String? get logoPath => _logoPath;
  int get accent => _accent;
  String get layout => _layout;
  String get paper => _paper;
  bool get showWarranty => _showWarranty;
  bool get emailBuyer => _emailBuyer;
  bool get emailShopCopy => _emailShopCopy;
  String get emailMode => _emailMode;
  bool get automatic => _emailMode == EmailModes.smtp;
  String get security => _security;
  MailPreset get preset => _preset;
  bool get hasStoredPassword => _hasStoredPassword;
  bool get removePassword => _removePassword;
  bool get showPassword => _showPassword;
  bool get passwordStored => _hasStoredPassword && !_removePassword;
  bool get saving => _saving;
  bool get pickingLogo => _pickingLogo;
  bool get testing => _testing;
  String? get saveError => _saveError;
  String? get testResult => _testResult;
  bool get testOk => _testOk;
  bool get hasShopEmail => EmailAddress.isValid(fields.email.text);

  void _onTextChanged() => _notify();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    _loadError = null;
    _notify();
    try {
      // A fresh read, so the next invoice number floor is current.
      await _provider.refresh();
      if (_disposed) return;
      final profile = _provider.profile;
      fields.fill(profile);
      _loaded = profile;
      _originalLogo = profile.logoPath;
      _logoPath = profile.logoPath;
      _accent = profile.accentColor;
      _layout = profile.letterheadLayout;
      _paper = profile.paperFormat;
      _showWarranty = profile.showWarranty;
      _emailBuyer = profile.emailBuyer;
      _emailShopCopy = profile.emailShopCopy;
      _emailMode = profile.emailMode;
      _security = profile.smtpSecurity;
      _preset = fields.isGmailHost ? MailPreset.gmail : MailPreset.other;
      _hasStoredPassword = _provider.hasSmtpPassword;
      _baseline = _signature();
    } catch (e) {
      _loadError = e;
    }
    _notify();
  }

  ShopProfile formProfile() {
    final base = _loaded ?? ShopProfile.empty();
    final f = fields;
    return base.copyWith(
      shopName: f.shopName.text,
      tagline: f.tagline.text,
      ownerName: f.owner.text,
      phone: f.phone.text,
      email: f.email.text,
      address: f.address.text,
      website: f.website.text,
      taxId: f.taxId.text,
      logoPath: _logoPath,
      clearLogo: _logoPath == null,
      accentColor: _accent,
      letterheadLayout: _layout,
      paperFormat: _paper,
      currencyLabel: f.currency.text,
      invoicePrefix: f.prefix.text,
      nextInvoiceNumber: f.typedNextNumber ?? base.nextInvoiceNumber,
      invoiceTerms: f.terms.text,
      invoiceFooter: f.footer.text,
      showWarranty: _showWarranty,
      emailBuyer: _emailBuyer,
      emailShopCopy: _emailShopCopy,
      smtpHost: f.smtpHost.text,
      smtpPort: int.tryParse(f.smtpPort.text.trim()) ?? 0,
      smtpSecurity: _security,
      smtpUsername: f.smtpUser.text,
      emailMode: _emailMode,
    );
  }

  Map<String, dynamic> _signature() {
    return {
      ...formProfile().toEditableMap()..remove('updated_at'),
      'next': fields.nextNumber.text.trim(),
      'password': fields.password.text,
      'removePassword': _removePassword,
    };
  }

  bool get isDirty {
    final baseline = _baseline;
    if (baseline == null || _saved) return false;
    return !mapEquals(baseline, _signature());
  }

  /// null keeps the stored password, '' removes it.
  String? get _passwordToSave {
    if (fields.password.text.isNotEmpty) return fields.password.text;
    if (_removePassword) return '';
    return null;
  }

  void setAccent(int v) => _set(() => _accent = v);
  void setLayout(String v) => _set(() => _layout = v);
  void setPaper(String v) => _set(() => _paper = v);
  void setShowWarranty(bool v) => _set(() => _showWarranty = v);
  void setEmailBuyer(bool v) => _set(() => _emailBuyer = v);
  void setEmailShopCopy(bool v) => _set(() => _emailShopCopy = v);
  void setEmailMode(String v) => _set(() => _emailMode = v);
  void toggleShowPassword() => _set(() => _showPassword = !_showPassword);

  void _set(VoidCallback change) {
    change();
    _notify();
  }

  void applyPreset(MailPreset preset) {
    _preset = preset;
    if (preset == MailPreset.gmail) {
      fields.smtpHost.text = ShopProfileFields.gmailHost;
      fields.smtpPort.text = '465';
      _security = SmtpSecurity.ssl;
    } else if (fields.isGmailHost) {
      fields.smtpHost.clear();
    }
    _notify();
  }

  void setSecurity(String security) {
    final port = fields.smtpPort.text.trim();
    if (security == SmtpSecurity.starttls && port == '465') {
      fields.smtpPort.text = '587';
    } else if (security == SmtpSecurity.ssl && port == '587') {
      fields.smtpPort.text = '465';
    }
    _security = security;
    _notify();
  }

  void onPasswordTyped(String value) {
    if (value.isNotEmpty && _removePassword) {
      _set(() => _removePassword = false);
    }
  }

  void toggleRemovePassword() {
    if (_removePassword) {
      _removePassword = false;
    } else {
      _removePassword = true;
      fields.password.clear();
    }
    _notify();
  }

  void setPickingLogo(bool value) => _set(() => _pickingLogo = value);

  /// Takes a freshly processed logo file. A staged logo it replaces is
  /// deleted unless it is the saved one.
  Future<void> stageLogo(String path) async {
    final previous = _logoPath;
    if (previous != null && previous != _originalLogo) {
      await ImageService.deleteImageFile(previous);
    }
    if (_disposed) {
      await ImageService.deleteImageFile(path);
      return;
    }
    _set(() => _logoPath = path);
  }

  Future<void> removeLogo() async {
    final previous = _logoPath;
    _set(() => _logoPath = null);
    if (previous != null && previous != _originalLogo) {
      await ImageService.deleteImageFile(previous);
    }
  }

  void markInvalid() =>
      _set(() => _saveError = 'Check the highlighted fields.');

  void clearSaveError() => _set(() => _saveError = null);

  /// Returns true once the profile is stored. A failure is kept in
  /// [saveError] for the form to show.
  Future<bool> save() async {
    final loaded = _loaded;
    if (_saving || loaded == null) return false;
    _saveError = null;
    _saving = true;
    _notify();
    try {
      final next = fields.typedNextNumber;
      await _provider.save(
        formProfile(),
        smtpPassword: _passwordToSave,
        nextInvoiceNumber: next != null && next != loaded.nextInvoiceNumber
            ? next
            : null,
      );
      final replaced = _originalLogo;
      if (replaced != null && replaced != _logoPath) {
        await ImageService.deleteImageFile(replaced);
      }
      _saved = true;
      return true;
    } catch (e) {
      _saveError = errorText(e);
      return false;
    } finally {
      _saving = false;
      _notify();
    }
  }

  Future<void> sendTest() async {
    _testing = true;
    _testResult = null;
    _notify();
    try {
      final profile = formProfile();
      var password = fields.password.text;
      if (password.isEmpty && passwordStored) {
        password = await ShopProfileService.readSmtpPassword() ?? '';
      }
      if (!profile.hasSmtpSettings) {
        _setTestResult(false, 'Fill in the mail server and username first.');
        return;
      }
      if (password.isEmpty) {
        _setTestResult(false, 'Type the mail password first.');
        return;
      }
      await InvoiceService.sendTestEmail(profile: profile, password: password);
      final to = EmailAddress.isValid(profile.email)
          ? profile.email.trim()
          : profile.smtpUsername.trim();
      _setTestResult(true, 'Test email sent to $to. Check the inbox.');
    } on MailSendException catch (e) {
      _setTestResult(false, e.message);
    } catch (e) {
      _setTestResult(false, errorText(e));
    } finally {
      _testing = false;
      _notify();
    }
  }

  void _setTestResult(bool ok, String message) {
    _testOk = ok;
    _testResult = message;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final c in fields.watched) {
      c.removeListener(_onTextChanged);
    }
    // A logo picked in this visit but never saved is orphaned in app storage.
    final picked = _logoPath;
    if (!_saved && picked != null && picked != _originalLogo) {
      ImageService.deleteImageFile(picked);
    }
    super.dispose();
  }
}
