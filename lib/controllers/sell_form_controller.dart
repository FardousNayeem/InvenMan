import 'package:flutter/widgets.dart';

import 'package:invenman/app/actions/sell_item_action.dart';
import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/app_normalizers.dart';
import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/common/media/staged_images.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/sales/sales_service.dart';

/// Inputs, pricing maths and submit for the sell dialog.
///
/// Installment documents stay staged while Direct is selected, so switching
/// back restores them, but they are only saved with an installment sale.
/// Anything not saved is deleted on [dispose].
class SellFormController extends ChangeNotifier {
  final Item item;
  final ShopProfileProvider _profiles;

  final quantity = TextEditingController(text: '1');
  late final sellPrice = TextEditingController(
    text: item.sellingPrice.toStringAsFixed(0),
  );
  final customerName = TextEditingController();
  final customerPhone = TextEditingController();
  final customerAddress = TextEditingController();
  final customerEmail = TextEditingController();
  final installmentMonths = TextEditingController();
  final downPayment = TextEditingController();

  final StagedImages documents = StagedImages();

  String _paymentType = PaymentTypes.direct;
  List<String> _soldColors = [];
  bool _submitting = false;
  String? _emailHint;
  bool _disposed = false;

  SellFormController(this.item, {ShopProfileProvider? profiles})
    : _profiles = profiles ?? ShopProfileProvider.instance {
    if (item.colors.length == 1) _soldColors = [item.colors.first];
    for (final c in [quantity, sellPrice, installmentMonths, downPayment]) {
      c.addListener(_notify);
    }
    documents.addListener(_notify);
  }

  String get paymentType => _paymentType;
  bool get isInstallment => _paymentType == PaymentTypes.installment;
  List<String> get soldColors => List.unmodifiable(_soldColors);
  bool get submitting => _submitting;
  bool get picking => documents.picking;
  bool get busy => _submitting || documents.picking;

  /// Null until the shop profile is read, or when it cannot be.
  String? get emailHint => _emailHint;

  int get quantityValue => int.tryParse(quantity.text.trim()) ?? 0;
  double get unitPrice => double.tryParse(sellPrice.text.trim()) ?? 0;
  int? get months => int.tryParse(installmentMonths.text.trim());

  bool get hasValidMonths {
    final m = months;
    return m != null && m > 0 && m <= SellItemAction.maxInstallmentMonths;
  }

  /// An empty field means no down payment; null means it does not parse.
  double? get downPaymentValue {
    final text = downPayment.text.trim();
    if (text.isEmpty) return 0;
    return double.tryParse(text);
  }

  double get total => unitPrice * quantityValue;
  double get estimatedProfit => (unitPrice - item.costPrice) * quantityValue;
  double get effectiveDownPayment =>
      isInstallment ? (downPaymentValue ?? 0) : 0;

  double get financed {
    final value = total - effectiveDownPayment;
    return value < 0 ? 0 : value;
  }

  double get monthly =>
      isInstallment && hasValidMonths ? financed / months! : 0;

  DateTime get firstDueDate =>
      DateTimeUtils.addMonths(DateTimeUtils.localTodayAsUtcDate(), 1);

  bool get isBelowCost => unitPrice < item.costPrice;
  double get lossPerUnit => item.costPrice - unitPrice;
  double get lossTotal => lossPerUnit * quantityValue;

  void setPaymentType(String value) {
    _paymentType = value;
    _notify();
  }

  bool isColorSelected(String color) =>
      _soldColors.any((e) => e.toLowerCase() == color.toLowerCase());

  void toggleColor(String color) {
    if (isColorSelected(color)) {
      _soldColors = _soldColors
          .where((e) => e.toLowerCase() != color.toLowerCase())
          .toList();
    } else {
      _soldColors = [..._soldColors, color];
    }
    _notify();
  }

  Future<void> pickDocuments(StagedImagePicker picker) =>
      documents.pick(picker);

  Future<void> removeDocument(String path) => documents.remove(path);

  Future<void> loadEmailHint() async {
    try {
      await _profiles.ensureLoaded();
    } catch (_) {
      return;
    }
    final profile = _profiles.profile;
    _emailHint = profile.emailMode == EmailModes.app
        ? 'After the sale, tap Email to send the invoice from your mail app.'
        : !_profiles.canSendAutomatically
        ? 'Finish the mail account in Shop profile to send automatically.'
        : profile.emailBuyer
        ? 'The invoice will be emailed to this address.'
        : 'Emailing buyers is turned off in Shop profile.';
    _notify();
  }

  String? validateQuantity(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed <= 0) return 'Enter a whole number above 0';
    if (parsed > item.quantity) return 'Only ${item.quantity} in stock';
    return null;
  }

  String? validatePrice(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed <= 0) return 'Enter a price above 0';
    return null;
  }

  String? validateMonths(String? value) {
    if (!isInstallment) return null;
    final parsed = int.tryParse(value?.trim() ?? '');
    const max = SellItemAction.maxInstallmentMonths;
    if (parsed == null || parsed <= 0 || parsed > max) return 'Enter 1 to $max';
    return null;
  }

  String? validateDownPayment(String? value) {
    if (!isInstallment) return null;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null) return 'Enter a valid amount';
    if (parsed < 0) return 'Cannot be negative';
    if (total > 0 && parsed >= total) return 'Must be less than the total';
    return null;
  }

  String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return EmailAddress.isValid(text) ? null : 'Enter a valid email address';
  }

  /// Records the sale. [confirmLoss] is asked only for a price below cost;
  /// returns null when it declines, or when busy. Call after the form
  /// validated. Throws AppException on any failure.
  Future<SaleOutcome?> submit({
    required Future<bool> Function() confirmLoss,
  }) async {
    if (busy) return null;
    if (item.colors.isNotEmpty && _soldColors.isEmpty) {
      throw const AppException.validation(
        code: 'sell_form_missing_color',
        message: 'Select at least one sold color.',
      );
    }

    _submitting = true;
    _notify();
    try {
      if (isBelowCost && !await confirmLoss()) return null;

      final installment = isInstallment;
      final outcome = await SalesService.sellItem(
        item: item,
        quantitySold: quantityValue,
        sellPricePerUnit: unitPrice,
        customerName: customerName.text,
        customerPhone: customerPhone.text,
        customerAddress: customerAddress.text,
        customerEmail: customerEmail.text,
        paymentType: AppNormalizers.paymentType(_paymentType),
        installmentMonths: installment ? months : null,
        downPayment: installment ? (downPaymentValue ?? 0) : null,
        soldColors: _soldColors,
        installmentImagePaths: installment ? documents.paths : const [],
      );
      if (installment) documents.markCommitted();

      DataChanges.instance.notify({
        DataScope.sales,
        DataScope.inventory,
        DataScope.history,
        if (installment) DataScope.installments,
      });
      return outcome;
    } finally {
      _submitting = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    documents.dispose();
    for (final c in [
      quantity,
      sellPrice,
      customerName,
      customerPhone,
      customerAddress,
      customerEmail,
      installmentMonths,
      downPayment,
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}
