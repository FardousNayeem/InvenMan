import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';
import 'package:invenman/services/secure/secret_store.dart';

class ShopProfileService {
  const ShopProfileService._();

  static Future<ShopProfile> fetch() => ShopProfileRepository.fetch();

  /// [smtpPassword]: null keeps the stored password, '' removes it.
  static Future<ShopProfile> save(
    ShopProfile profile, {
    String? smtpPassword,
    int? nextInvoiceNumber,
  }) async {
    final saved = await ShopProfileRepository.save(
      profile,
      nextInvoiceNumber: nextInvoiceNumber,
    );
    if (smtpPassword != null) {
      await SecretStore.instance.write(
        SecretStore.smtpPasswordKey,
        smtpPassword,
      );
    }
    return saved;
  }

  static Future<bool> hasSmtpPassword() async {
    final value = await SecretStore.instance.read(SecretStore.smtpPasswordKey);
    return value != null && value.isNotEmpty;
  }

  static Future<String?> readSmtpPassword() =>
      SecretStore.instance.read(SecretStore.smtpPasswordKey);

  static Future<void> setNextInvoiceNumber(int value) =>
      ShopProfileRepository.setNextInvoiceNumber(value);
}
