import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/actions/sell_item_action.dart';
import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/common/media/image_viewer.dart';
import 'package:invenman/components/common/warranty_card.dart';
import 'package:invenman/components/inventory/details/item_hero.dart';
import 'package:invenman/components/inventory/details/item_overview_card.dart';
import 'package:invenman/components/inventory/details/item_summary.dart';
import 'package:invenman/components/inventory/item_dialogs.dart';
import 'package:invenman/components/inventory/item_form.dart';
import 'package:invenman/components/invoice/sale_invoice_notice.dart';
import 'package:invenman/components/sales/sell_form.dart';
import 'package:invenman/controllers/item_details_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

/// Opens its own edit, sell, restock and delete dialogs with its own context.
/// Other pages learn about changes through DataChanges.
class ItemDetailsScreen extends StatefulWidget {
  final Item item;

  const ItemDetailsScreen({super.key, required this.item});

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  late final ItemDetailsController _controller;
  bool _isBusy = false;
  bool _closing = false;

  Item get _item => _controller.item;

  @override
  void initState() {
    super.initState();
    _controller = ItemDetailsController(widget.item)
      ..addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted || _closing || !_controller.isMissing) return;
    _closing = true;
    _showMessage('This item no longer exists.');
    Navigator.of(context).maybePop();
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  /// Stops a second dialog opening while one is still up.
  Future<void> _runAction(Future<void> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      await action();
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _handleEdit() => _runAction(() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ItemFormDialog(existingItem: _item),
    );
    if (saved != true || !mounted) return;
    await _controller.refresh();
    if (mounted) _showMessage('Item saved.');
  });

  Future<void> _handleSell() => _runAction(() async {
    if (_item.quantity <= 0) {
      _showMessage('This item is out of stock.', error: true);
      return;
    }
    final outcome = await showDialog<SaleOutcome>(
      context: context,
      builder: (_) => SellItemDialog(item: _item),
    );
    if (outcome == null || !mounted) return;
    // The sell dialog notifies DataChanges, which reloads this item.
    announceSaleInvoice(context, outcome);
  });

  Future<void> _handleRestock() => _runAction(() async {
    final saved = await showRestockItemDialog(
      context,
      _item,
      restock: _controller.restock,
    );
    if (saved && mounted) _showMessage('Stock added.');
  });

  Future<void> _handleDelete() => _runAction(() async {
    final deleted = await showDeleteItemDialog(
      context,
      _item,
      delete: _controller.delete,
    );
    if (!deleted || !mounted) return;
    _closing = true;
    _showMessage('Item deleted.');
    Navigator.of(context).pop();
  });

  void _openViewer() {
    showImageViewer(
      context,
      paths: _item.imagePaths,
      initialIndex: _controller.selectedImageIndex,
      title: _item.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final stock = context.watch<StockSettingsProvider>();

    return Scaffold(
      backgroundColor: cs.surface,
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final item = _item;
          final status = ItemStockStatus.of(context, stock, item.quantity);
          final imagePath = _controller.selectedImagePath;

          return RefreshIndicator(
            onRefresh: _controller.refresh,
            edgeOffset: kToolbarHeight,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                ItemDetailsAppBar(
                  title: item.name,
                  category: item.category,
                  imagePath: imagePath,
                  onImageTap: imagePath == null ? null : _openViewer,
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppUi.pageHPadding,
                      18,
                      AppUi.pageHPadding,
                      AppUi.pageBottomPadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_controller.error != null) ...[
                          AppErrorBanner(
                            error: _controller.error!,
                            onRetry: _controller.refresh,
                          ),
                          const SizedBox(height: AppUi.sectionGap),
                        ],
                        ItemSummarySection(
                          item: item,
                          stockStatus: status,
                          selectedImageIndex: _controller.selectedImageIndex,
                          onImageSelected: _controller.selectImage,
                          enabled: _controller.canEdit,
                          onSell: _handleSell,
                          onRestock: _handleRestock,
                          onEdit: _handleEdit,
                          onDelete: _handleDelete,
                        ),
                        const SizedBox(height: 18),
                        _DetailCards(controller: _controller, status: status),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailCards extends StatelessWidget {
  final ItemDetailsController controller;
  final ItemStockStatus status;

  const _DetailCards({required this.controller, required this.status});

  @override
  Widget build(BuildContext context) {
    final item = controller.item;
    final compact = MediaQuery.sizeOf(context).width < 860;

    final overview = ItemOverviewCard(
      item: item,
      stockColor: status.color,
      marginAmount: controller.marginAmount,
      markupText: controller.markupText,
      isLoss: controller.isLoss,
      createdAt: DateTimeUtils.compactDateTime(item.createdAt),
      updatedAt: DateTimeUtils.compactDateTime(item.updatedAt),
    );
    final description = ItemDescriptionCard(description: item.description);
    WarrantyCard warranty({double? minHeight}) => WarrantyCard(
      warranties: item.warranties,
      emptyText: 'No warranty added.',
      minHeight: minHeight,
    );

    if (compact) {
      return Column(
        children: [
          overview,
          const SizedBox(height: AppUi.sectionGap),
          warranty(minHeight: 260),
          const SizedBox(height: AppUi.sectionGap),
          description,
        ],
      );
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 6, child: overview),
              const SizedBox(width: AppUi.sectionGap),
              Expanded(flex: 4, child: warranty()),
            ],
          ),
        ),
        const SizedBox(height: AppUi.sectionGap),
        description,
      ],
    );
  }
}
