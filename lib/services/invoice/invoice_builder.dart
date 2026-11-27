import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/models/shop_profile.dart';

/// Pure mapping from a sale (plus its plan and the shop profile) to the frozen
/// invoice snapshot. No I/O, so it is unit-tested directly.
class InvoiceBuilder {
  const InvoiceBuilder._();

  static InvoiceSnapshot build({
    required String invoiceNumber,
    required DateTime issuedAt,
    required ShopProfile profile,
    required SaleRecord sale,
    required double? listPrice,
    InstallmentPlan? plan,
  }) {
    final detailParts = <String>[
      if (sale.category.trim().isNotEmpty) sale.category.trim(),
      if (sale.soldColors.isNotEmpty) sale.soldColors.join(', '),
    ];

    // MRP below the sold price would show a negative discount; use the sold
    // price instead.
    final effectiveList = listPrice == null || listPrice < sale.sellPrice
        ? sale.sellPrice
        : listPrice;

    final isInstallment = sale.paymentType == PaymentTypes.installment;

    return InvoiceSnapshot(
      invoiceNumber: invoiceNumber,
      issuedAt: issuedAt,
      seller: InvoiceSeller(
        name: profile.hasShopName ? profile.shopName : 'Invoice',
        tagline: profile.tagline,
        phone: profile.phone,
        email: profile.email,
        address: profile.address,
        website: profile.website,
        taxId: profile.taxId,
      ),
      buyer: InvoiceBuyer(
        name: sale.customerName?.trim() ?? '',
        phone: sale.customerPhone?.trim() ?? '',
        email: sale.customerEmail?.trim() ?? '',
        address: sale.customerAddress?.trim() ?? '',
      ),
      lines: [
        InvoiceLine(
          description: sale.itemName,
          detail: detailParts.join(' - '),
          quantity: sale.quantitySold,
          unitPrice: sale.sellPrice,
          listPrice: effectiveList,
        ),
      ],
      paymentType: sale.paymentType,
      installment: isInstallment && plan != null
          ? InvoiceInstallmentTerms(
              downPayment: plan.downPayment,
              financedAmount: plan.financedAmount,
              months: plan.durationMonths,
              monthlyAmount: plan.monthlyAmount,
              firstDueDate: plan.nextDueDate,
            )
          : null,
      warranties: profile.showWarranty ? sale.warranties : const {},
      currencyLabel: profile.currencyLabel,
      terms: profile.invoiceTerms,
      footer: profile.invoiceFooter,
      accentColor: profile.accentColor,
      letterheadLayout: profile.letterheadLayout,
      paperFormat: profile.paperFormat,
      logoPath: profile.logoPath,
    );
  }
}
