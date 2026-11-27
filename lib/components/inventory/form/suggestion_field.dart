import 'package:flutter/material.dart';

import 'package:invenman/controllers/item_form_controller.dart';
import 'package:invenman/theme/app_ui.dart';

/// Text field that keeps its text normalized and, while focused, shows saved
/// values as chips to pick from.
class SuggestionTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextCapitalization textCapitalization;
  final String Function(String) normalize;
  final List<String> saved;
  final IconData panelIcon;

  /// Panel titles for an empty field, an exact match, and a partial match.
  final String savedTitle;
  final String matchingTitle;
  final String similarTitle;
  final String emptyText;
  final FormFieldValidator<String>? validator;

  const SuggestionTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.normalize,
    required this.saved,
    required this.panelIcon,
    required this.savedTitle,
    required this.matchingTitle,
    required this.similarTitle,
    required this.emptyText,
    this.hint,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
  });

  @override
  State<SuggestionTextField> createState() => _SuggestionTextFieldState();
}

class _SuggestionTextFieldState extends State<SuggestionTextField> {
  final _focusNode = FocusNode();
  bool _panelOpen = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant SuggestionTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus) {
      if (!_panelOpen) setState(() => _panelOpen = true);
      return;
    }
    // Waits so a tap on a chip lands before the panel disappears.
    Future.delayed(const Duration(milliseconds: 140), () {
      if (!mounted || _focusNode.hasFocus || !_panelOpen) return;
      setState(() => _panelOpen = false);
    });
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    final normalized = widget.normalize(text);
    if (text != normalized) {
      widget.controller.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      if (_focusNode.hasFocus) _panelOpen = true;
    });
  }

  void _apply(String value) {
    final normalized = widget.normalize(value);
    widget.controller.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
    setState(() => _panelOpen = false);
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final input = widget.normalize(widget.controller.text);
    final showPanel = _panelOpen && widget.saved.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          textCapitalization: widget.textCapitalization,
          validator: widget.validator,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppUi.innerRadius),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppUi.innerRadius),
              borderSide: BorderSide(color: cs.outlineVariant),
            ),
          ),
        ),
        if (showPanel) ...[
          const SizedBox(height: 10),
          _SuggestionPanel(
            icon: widget.panelIcon,
            title: widget.controller.text.trim().isEmpty
                ? widget.savedTitle
                : ItemFormController.hasExactMatch(widget.saved, input)
                ? widget.matchingTitle
                : widget.similarTitle,
            suggestions: ItemFormController.filterSuggestions(
              widget.saved,
              input,
            ),
            emptyText: widget.emptyText,
            onSelected: _apply,
          ),
        ],
      ],
    );
  }
}

class _SuggestionPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> suggestions;
  final String emptyText;
  final ValueChanged<String> onSelected;

  const _SuggestionPanel({
    required this.icon,
    required this.title,
    required this.suggestions,
    required this.emptyText,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(title, style: muted.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          if (suggestions.isEmpty)
            Text(emptyText, style: muted.copyWith(height: 1.4))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in suggestions)
                  ActionChip(
                    label: Text(value),
                    onPressed: () => onSelected(value),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppUi.controlRadius),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
