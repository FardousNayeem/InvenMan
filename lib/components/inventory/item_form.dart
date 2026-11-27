import 'package:flutter/material.dart';

import 'package:invenman/app/core/app_normalizers.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/components/common/app_text_field.dart';
import 'package:invenman/components/inventory/form/colors_section.dart';
import 'package:invenman/components/inventory/form/images_section.dart';
import 'package:invenman/components/inventory/form/suggestion_field.dart';
import 'package:invenman/components/inventory/form/warranties_section.dart';
import 'package:invenman/controllers/item_form_controller.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/theme/app_ui.dart';

/// Add or edit an item. Pops true once saved; the save itself notifies
/// DataChanges.
class ItemFormDialog extends StatefulWidget {
  final Item? existingItem;

  const ItemFormDialog({super.key, this.existingItem});

  @override
  State<ItemFormDialog> createState() => _ItemFormDialogState();
}

class _ItemFormDialogState extends State<ItemFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final ItemFormController _form;

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _category;
  late final TextEditingController _brand;
  late final TextEditingController _supplier;
  late final TextEditingController _cost;
  late final TextEditingController _mrp;
  late final TextEditingController _quantity;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _form = ItemFormController(existingItem: item)..loadSuggestions();

    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _category = TextEditingController(
      text: AppNormalizers.category(item?.category ?? ''),
    );
    _brand = TextEditingController(
      text: AppNormalizers.brand(item?.brand ?? ''),
    );
    _supplier = TextEditingController(text: item?.supplier ?? '');
    _cost = TextEditingController(
      text: item?.costPrice.toStringAsFixed(0) ?? '',
    );
    _mrp = TextEditingController(
      text: item?.sellingPrice.toStringAsFixed(0) ?? '',
    );
    _quantity = TextEditingController(text: item?.quantity.toString() ?? '');
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _category,
      _brand,
      _supplier,
      _cost,
      _mrp,
      _quantity,
    ]) {
      c.dispose();
    }
    _form.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(errorText(error))));
  }

  Future<void> _pickImages() async {
    try {
      await _form.pickImages();
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _submit() async {
    if (!_form.canSubmit) return;
    if (!_formKey.currentState!.validate()) return;

    try {
      final saved = await _form.save(
        ItemFormValues(
          name: _name.text,
          description: _description.text,
          category: _category.text,
          brand: _brand.text,
          supplier: _supplier.text,
          costPrice: _cost.text,
          sellingPrice: _mrp.text,
          quantity: _quantity.text,
        ),
      );
      if (saved && mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Widget _pair(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: 12),
      Expanded(child: b),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.cardRadius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: ListenableBuilder(
            listenable: _form,
            builder: (context, _) => Form(
              key: _formKey,
              child: AbsorbPointer(
                absorbing: _form.isSaving,
                child: SingleChildScrollView(child: _fields(context)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(BuildContext context) {
    const gap = SizedBox(height: 14);
    const sectionGap = SizedBox(height: 20);
    final saving = _form.isSaving;
    final money = const TextInputType.numberWithOptions(decimal: true);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _form.isEditing ? 'Edit item' : 'Add item',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        sectionGap,
        AppTextField(
          controller: _name,
          label: 'Item name',
          validator: ItemFormController.validateName,
        ),
        gap,
        AppTextField(
          controller: _description,
          label: 'Description',
          maxLines: 3,
        ),
        gap,
        _pair(
          SuggestionTextField(
            controller: _category,
            label: 'Category',
            hint: 'AC, Fridge, Rice Cooker...',
            textCapitalization: TextCapitalization.characters,
            normalize: AppNormalizers.category,
            saved: _form.categorySuggestions,
            panelIcon: Icons.history_rounded,
            savedTitle: 'Saved categories',
            matchingTitle: 'Matching categories',
            similarTitle: 'Similar categories',
            emptyText: 'No saved category matches. Type a new one.',
            validator: ItemFormController.validateCategory,
          ),
          AppTextField(controller: _supplier, label: 'Supplier'),
        ),
        gap,
        _pair(
          SuggestionTextField(
            controller: _brand,
            label: 'Brand',
            hint: 'Optional',
            textCapitalization: TextCapitalization.words,
            normalize: AppNormalizers.brand,
            saved: _form.brandSuggestions,
            panelIcon: Icons.sell_rounded,
            savedTitle: 'Saved brands',
            matchingTitle: 'Matching brands',
            similarTitle: 'Similar brands',
            emptyText: 'No saved brand matches. Type a new one.',
          ),
          AppTextField(
            controller: _quantity,
            label: 'Quantity',
            keyboardType: TextInputType.number,
            validator: ItemFormController.validateQuantity,
          ),
        ),
        gap,
        ItemColorsSection(controller: _form),
        gap,
        _pair(
          AppTextField(
            controller: _cost,
            label: 'Cost price',
            keyboardType: money,
            validator: (v) => ItemFormController.validateCost(v, _mrp.text),
          ),
          AppTextField(
            controller: _mrp,
            label: 'MRP',
            keyboardType: money,
            validator: ItemFormController.validateMrp,
          ),
        ),
        sectionGap,
        ItemWarrantiesSection(controller: _form),
        sectionGap,
        ItemImagesSection(controller: _form, onAdd: _pickImages),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: saving ? null : () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _form.canSubmit ? _submit : null,
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Text(_form.isEditing ? 'Save changes' : 'Add item'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
