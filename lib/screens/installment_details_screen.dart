import 'package:flutter/material.dart';

import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/common/customer_card.dart';
import 'package:invenman/components/installment/details/installment_details_header.dart';
import 'package:invenman/components/installment/details/installment_documents_card.dart';
import 'package:invenman/components/installment/details/installment_money_card.dart';
import 'package:invenman/components/installment/details/installment_schedule_card.dart';
import 'package:invenman/components/installment/details/installment_summary_card.dart';
import 'package:invenman/components/installment/installment_file_editor.dart';
import 'package:invenman/components/installment/installment_payment_dialog.dart';
import 'package:invenman/controllers/installment_details_controller.dart';
import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/theme/app_ui.dart';

/// Pops with true when anything was saved.
class InstallmentDetailsScreen extends StatefulWidget {
  final InstallmentPlan plan;

  const InstallmentDetailsScreen({super.key, required this.plan});

  @override
  State<InstallmentDetailsScreen> createState() =>
      _InstallmentDetailsScreenState();
}

class _InstallmentDetailsScreenState extends State<InstallmentDetailsScreen> {
  late final InstallmentDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = InstallmentDetailsController(widget.plan)..refresh();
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

  Future<void> _openPaymentDialog(InstallmentPayment payment) async {
    if (payment.id == null) return;
    final plan = _controller.plan;

    final message = await showInstallmentPaymentDialog(
      context,
      payment: payment,
      planStartDate: plan.startDate,
      planRemaining: plan.remainingBalance,
      ceiling: _controller.paymentCeiling(payment),
      onSubmit: ({required amount, required paidDate, required note}) =>
          _controller.recordPayment(
            payment: payment,
            amount: amount,
            paidDate: paidDate,
            note: note,
          ),
    );
    if (message == null || !mounted) return;
    _showMessage(message);
  }

  Future<void> _editDocuments() async {
    if (_controller.plan.id == null) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => InstallmentDocumentEditorDialog(
        title: 'Edit documents',
        subtitle: 'Up to 5 photos. Changes also apply to the linked sale.',
        initialPaths: _controller.plan.installmentImagePaths,
        onSave: _controller.saveDocuments,
      ),
    );
    if (saved != true || !mounted) return;
    _showMessage('Documents saved.');
  }

  void _handleBack() => Navigator.of(context).pop(_controller.didChange);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: cs.surface,
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => _buildBody(context),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final c = _controller;
    final backButton = IconButton(
      onPressed: _handleBack,
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back_rounded),
    );

    if (!c.hasData) {
      return Column(
        children: [
          AppBar(leading: backButton, title: Text(widget.plan.itemName)),
          Expanded(
            child: c.error == null
                ? const AppLoadingView()
                : AppErrorView(
                    title: 'Could not load this plan',
                    error: c.error!,
                    onRetry: c.loading ? null : c.refresh,
                    onRefresh: c.refresh,
                  ),
          ),
        ],
      );
    }

    final cs = Theme.of(context).colorScheme;
    final plan = c.plan;

    return RefreshIndicator(
      onRefresh: c.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: cs.surfaceContainerHighest,
            surfaceTintColor: Colors.transparent,
            leading: backButton,
            title: Text(
              plan.itemName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            bottom: c.loading
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(2),
                    child: LinearProgressIndicator(minHeight: 2),
                  )
                : null,
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: ColoredBox(
                color: cs.surfaceContainerHighest,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 56, 24, 20),
                    child: InstallmentDetailsHeader(plan: plan),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppUi.pageHPadding,
                18,
                AppUi.pageHPadding,
                AppUi.pageBottomPadding,
              ),
              child: _sections(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sections(BuildContext context) {
    final c = _controller;
    final plan = c.plan;
    const gap = SizedBox(height: AppUi.sectionGap);
    final isCompact = MediaQuery.sizeOf(context).width < 920;

    final summary = InstallmentSummaryCard(
      plan: plan,
      totalCollected: c.totalCollected,
      paidTowardInstallments: c.paidTowardInstallments,
    );
    final customer = CustomerCard(
      name: plan.customerName,
      phone: plan.customerPhone,
      address: plan.customerAddress,
      labelWidth: 108,
    );
    final money = InstallmentMoneyCard(
      plan: plan,
      totalCollected: c.totalCollected,
      paidTowardInstallments: c.paidTowardInstallments,
    );
    final documents = InstallmentDocumentsCard(
      imagePaths: plan.installmentImagePaths,
      onEdit: _editDocuments,
    );
    final schedule = InstallmentScheduleCard(
      payments: c.payments,
      onEditPayment: _openPaymentDialog,
    );

    return Column(
      children: [
        if (c.error != null) ...[
          AppErrorBanner(
            error: c.error!,
            onRetry: c.loading ? null : c.refresh,
          ),
          gap,
        ],
        if (isCompact)
          Column(
            children: [
              summary,
              gap,
              customer,
              gap,
              money,
              gap,
              documents,
              gap,
              schedule,
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(children: [summary, gap, schedule]),
              ),
              const SizedBox(width: AppUi.sectionGap),
              Expanded(
                flex: 4,
                child: Column(children: [customer, gap, money, gap, documents]),
              ),
            ],
          ),
      ],
    );
  }
}
