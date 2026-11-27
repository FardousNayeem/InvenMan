import 'package:flutter/material.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/components/common/customer_card.dart';
import 'package:invenman/components/common/hero_placeholder.dart';
import 'package:invenman/components/common/warranty_card.dart';
import 'package:invenman/components/installment/installment_file_editor.dart';
import 'package:invenman/components/invoice/invoice_sheet.dart';
import 'package:invenman/components/sales/details/sale_overview_cards.dart';
import 'package:invenman/components/sales/details/sale_summary_strip.dart';
import 'package:invenman/components/sales/details/void_sale_dialog.dart';
import 'package:invenman/controllers/sale_details_controller.dart';
import 'package:invenman/models/sale_record.dart';
import 'package:invenman/screens/installment_details_screen.dart';
import 'package:invenman/theme/app_ui.dart';

/// Pops with true when the sale, its stock or its plan changed, so the list
/// behind it reloads.
class SaleDetailsScreen extends StatefulWidget {
  final SaleRecord sale;

  const SaleDetailsScreen({super.key, required this.sale});

  @override
  State<SaleDetailsScreen> createState() => _SaleDetailsScreenState();
}

enum _SaleMenuAction { openPlan, voidSale }

class _SaleDetailsScreenState extends State<SaleDetailsScreen> {
  late final SaleDetailsController _controller = SaleDetailsController(
    widget.sale,
  );

  SaleRecord get sale => _controller.sale;

  @override
  void initState() {
    super.initState();
    _reload(showErrors: false);
    _controller.loadInvoiceNumber();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _reload({bool showErrors = true}) async {
    try {
      final exists = await _controller.reload();
      if (!mounted || exists) return;
      _showMessage('This sale no longer exists.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted && showErrors) _showMessage(errorText(e));
    }
  }

  void _close() => Navigator.of(context).pop(_controller.changed);

  Future<void> _editDocuments() async {
    if (!sale.isInstallment || sale.id == null) return;

    final didSave = await showDialog<bool>(
      context: context,
      builder: (_) => InstallmentDocumentEditorDialog(
        title: 'Edit documents',
        subtitle:
            'Add or remove photos for this sale. The installment plan gets the same photos.',
        initialPaths: sale.installmentImagePaths,
        onSave: _controller.saveDocuments,
      ),
    );
    if (didSave != true || !mounted) return;
    await _reload();
    if (mounted) _showMessage('Documents updated.');
  }

  Future<void> _openInstallmentPlan() async {
    try {
      final plan = await _controller.fetchPlanForOpening();
      if (plan == null || !mounted) return;

      final changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => InstallmentDetailsScreen(plan: plan)),
      );
      if (!mounted || changed != true) return;
      _controller.markChanged();
      await _reload();
    } catch (e) {
      if (mounted) _showMessage(errorText(e));
    }
  }

  Future<void> _voidSale() async {
    if (sale.id == null) return;
    final voided = await showVoidSaleDialog(context, _controller);
    if (!mounted || !voided) return;
    _showMessage('Sale voided.');
    Navigator.of(context).pop(true);
  }

  void _openInvoice() {
    final id = sale.id;
    if (id == null) return;
    showInvoiceSheet(
      context,
      saleRecordId: id,
      onInvoiceLoaded: (invoice) =>
          _controller.setInvoiceNumber(invoice.invoiceNumber),
    );
  }

  void _onMenuSelected(_SaleMenuAction action) {
    switch (action) {
      case _SaleMenuAction.openPlan:
        _openInstallmentPlan();
      case _SaleMenuAction.voidSale:
        _voidSale();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: cs.surface,
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _reload,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _appBar(cs),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppUi.pageHPadding,
                      12,
                      AppUi.pageHPadding,
                      AppUi.pageBottomPadding,
                    ),
                    child: _content(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _appBar(ColorScheme cs) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 180,
      backgroundColor: cs.surface,
      surfaceTintColor: cs.surfaceTint,
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: _close,
      ),
      actions: [
        PopupMenuButton<_SaleMenuAction>(
          tooltip: 'More actions',
          icon: const Icon(Icons.more_vert_rounded),
          position: PopupMenuPosition.under,
          onSelected: _onMenuSelected,
          itemBuilder: (_) => [
            if (sale.isInstallment)
              const PopupMenuItem(
                value: _SaleMenuAction.openPlan,
                child: Text('Open installment plan'),
              ),
            PopupMenuItem(
              value: _SaleMenuAction.voidSale,
              child: Text('Void sale', style: TextStyle(color: cs.error)),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(
          start: 56,
          end: 56,
          bottom: 16,
        ),
        title: Text(
          sale.itemName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: cs.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        background: const HeroPlaceholder(icon: Icons.receipt_long_rounded),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 900;
    final date = DateTimeUtils.compactDateTime(sale.soldAt);

    final overview = SaleOverviewCard(sale: sale, formattedDate: date);
    final customer = CustomerCard(
      name: sale.customerName,
      phone: sale.customerPhone,
      email: sale.customerEmail,
      address: sale.customerAddress,
    );
    final payment = SalePaymentCard(
      sale: sale,
      isOpeningPlan: _controller.openingPlan,
      onOpenPlan: _openInstallmentPlan,
    );
    const gap = SizedBox(height: AppUi.sectionGap);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SaleSummaryStrip(
          sale: sale,
          paymentLabel: _controller.paymentLabel,
          formattedDate: date,
        ),
        gap,
        SaleInvoiceBar(
          invoiceNumber: _controller.invoiceNumber,
          onOpen: sale.id == null ? null : _openInvoice,
        ),
        gap,
        if (isCompact) ...[
          overview,
          gap,
          customer,
          gap,
          payment,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 6,
                  child: SizedBox(height: double.infinity, child: overview),
                ),
                const SizedBox(width: AppUi.sectionGap),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [customer, gap, payment],
                  ),
                ),
              ],
            ),
          ),
        gap,
        WarrantyCard(
          warranties: sale.warranties,
          startDate: sale.soldAt,
          emptyText: 'No warranty on this sale.',
        ),
        if (sale.isInstallment) ...[
          gap,
          SaleDocumentsCard(
            paths: sale.installmentImagePaths,
            onEdit: _editDocuments,
          ),
        ],
      ],
    );
  }
}
