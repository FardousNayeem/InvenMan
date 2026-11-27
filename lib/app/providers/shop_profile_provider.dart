import 'package:flutter/foundation.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/shop_profile_service.dart';

/// Single in-memory copy of the shop profile. The menu header, sell form,
/// invoice sheet and profile screen read from here instead of each querying
/// the database.
class ShopProfileProvider extends ChangeNotifier {
  ShopProfileProvider._();

  static final ShopProfileProvider instance = ShopProfileProvider._();

  ShopProfile _profile = ShopProfile.empty();
  bool _hasSmtpPassword = false;
  bool _loaded = false;
  Future<void>? _loading;

  ShopProfile get profile => _profile;
  bool get hasSmtpPassword => _hasSmtpPassword;
  bool get isLoaded => _loaded;

  /// True when invoices go out in the background without a tap.
  bool get canSendAutomatically =>
      _profile.sendsAutomatically && _hasSmtpPassword;

  /// Loads once; concurrent callers share the same request.
  Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _reload().whenComplete(() => _loading = null);
  }

  Future<void> refresh() =>
      _loading ??= _reload().whenComplete(() => _loading = null);

  Future<void> _reload() async {
    _profile = await ShopProfileService.fetch();
    _hasSmtpPassword = await ShopProfileService.hasSmtpPassword();
    _loaded = true;
    notifyListeners();
  }

  Future<ShopProfile> save(
    ShopProfile profile, {
    String? smtpPassword,
    int? nextInvoiceNumber,
  }) async {
    final saved = await ShopProfileService.save(
      profile,
      smtpPassword: smtpPassword,
      nextInvoiceNumber: nextInvoiceNumber,
    );
    _profile = saved;
    if (smtpPassword != null) _hasSmtpPassword = smtpPassword.isNotEmpty;
    _loaded = true;
    notifyListeners();
    DataChanges.instance.notify({DataScope.profile});
    return saved;
  }
}
