import 'package:flutter/material.dart';

import 'package:invenman/app/core/error_text.dart';

/// Standard dialog for a short form or action. It owns the busy and error
/// state: buttons disable while [onSubmit] runs, any thrown error is shown
/// inline via errorText, and the dialog closes with `true` on success.
///
/// [onSubmit] returns false to keep the dialog open without an error (for
/// example when a Form failed validation).
class AppFormDialog extends StatefulWidget {
  final String title;
  final Widget child;
  final String primaryLabel;
  final Future<bool> Function() onSubmit;
  final bool destructive;
  final String cancelLabel;
  final IconData? primaryIcon;

  /// False keeps the primary button disabled, for example until a
  /// confirmation word is typed. The owner rebuilds the dialog to change it.
  final bool primaryEnabled;

  /// Submits the nearest dialog, for a field's `onFieldSubmitted` so Enter
  /// behaves like the primary button.
  static void submit(BuildContext context) {
    context.findAncestorStateOfType<_AppFormDialogState>()?._submit();
  }

  const AppFormDialog({
    super.key,
    required this.title,
    required this.child,
    required this.primaryLabel,
    required this.onSubmit,
    this.destructive = false,
    this.cancelLabel = 'Cancel',
    this.primaryIcon,
    this.primaryEnabled = true,
  });

  @override
  State<AppFormDialog> createState() => _AppFormDialogState();
}

class _AppFormDialogState extends State<AppFormDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy || !widget.primaryEnabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final done = await widget.onSubmit();
      if (!mounted) return;
      if (done) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _busy = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;

    final spinner = SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: widget.destructive ? cs.onError : cs.onPrimary,
      ),
    );

    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(widget.title),
        scrollable: true,
        content: SizedBox(
          width: width < 560 ? width : 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Fields are locked while saving so the saved values match
              // what is on screen.
              AbsorbPointer(
                absorbing: _busy,
                child: AnimatedOpacity(
                  opacity: _busy ? 0.6 : 1,
                  duration: const Duration(milliseconds: 120),
                  child: widget.child,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: cs.error)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(widget.cancelLabel),
          ),
          FilledButton.icon(
            style: widget.destructive
                ? FilledButton.styleFrom(
                    backgroundColor: cs.error,
                    foregroundColor: cs.onError,
                  )
                : null,
            onPressed: _busy || !widget.primaryEnabled ? null : _submit,
            icon: _busy
                ? spinner
                : widget.primaryIcon == null
                ? const SizedBox.shrink()
                : Icon(widget.primaryIcon, size: 18),
            label: Text(widget.primaryLabel),
          ),
        ],
      ),
    );
  }
}
