import 'package:flutter/material.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';
import 'package:invenman/controllers/settings_controller.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/theme/app_ui.dart';

/// Resolves to true once everything was deleted.
Future<bool> showDeleteAllDialog(
  BuildContext context,
  SettingsController controller,
) async {
  final done = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DeleteAllDialog(controller: controller),
  );
  return done == true;
}

class BackupImportOutcome {
  final ImportMode mode;
  final DatabaseImportSummary summary;

  const BackupImportOutcome(this.mode, this.summary);
}

/// Asks whether to add or replace, then runs the import inside the dialog so
/// a failure shows there. Null when cancelled.
Future<BackupImportOutcome?> showImportBackupDialog(
  BuildContext context, {
  required SettingsController controller,
  required BackupCandidate candidate,
  required String? safetyFolder,
}) async {
  BackupImportOutcome? outcome;
  final done = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ImportBackupDialog(
      controller: controller,
      candidate: candidate,
      safetyFolder: safetyFolder,
      onImported: (value) => outcome = value,
    ),
  );
  return done == true ? outcome : null;
}

class _ImportBackupDialog extends StatefulWidget {
  final SettingsController controller;
  final BackupCandidate candidate;
  final String? safetyFolder;
  final ValueChanged<BackupImportOutcome> onImported;

  const _ImportBackupDialog({
    required this.controller,
    required this.candidate,
    required this.safetyFolder,
    required this.onImported,
  });

  @override
  State<_ImportBackupDialog> createState() => _ImportBackupDialogState();
}

class _ImportBackupDialogState extends State<_ImportBackupDialog> {
  ImportMode _mode = ImportMode.append;

  Future<bool> _submit() async {
    final mode = _mode;
    final summary = await widget.controller.importBackup(
      widget.candidate,
      mode: mode,
    );
    if (summary != null) widget.onImported(BackupImportOutcome(mode, summary));
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final replace = _mode == ImportMode.replace;
    final folder = widget.safetyFolder;
    final seenBefore = widget.candidate.seenBefore;

    return AppFormDialog(
      title: 'Import this backup?',
      primaryLabel: replace
          ? 'Replace everything'
          : seenBefore
          ? 'Import again'
          : 'Import',
      destructive: replace,
      onSubmit: _submit,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ImportModeOption(
            title: 'Add to what is here',
            subtitle:
                'Records from the backup are added to the records on this device. Nothing is deleted.',
            selected: !replace,
            onTap: () => setState(() => _mode = ImportMode.append),
          ),
          const SizedBox(height: AppUi.tileGap),
          _ImportModeOption(
            title: 'Replace everything here',
            subtitle:
                'Every item, sale, installment plan, invoice, history entry and the shop profile on this device are removed, then the backup is restored in their place.',
            selected: replace,
            danger: true,
            onTap: () => setState(() => _mode = ImportMode.replace),
          ),
          if (seenBefore && !replace) ...[
            const SizedBox(height: 14),
            Text(
              'This backup was already imported on this device. Adding it again adds every record a second time.',
              style: TextStyle(color: cs.error, fontWeight: FontWeight.w600),
            ),
          ],
          if (replace) ...[
            const SizedBox(height: 14),
            const Text(
              'A safety copy of the data on this device is saved first. If it cannot be saved, nothing is replaced.',
            ),
            if (folder != null) ...[
              const SizedBox(height: 8),
              Text(
                'Safety copies are saved in:',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.8),
              ),
              const SizedBox(height: 2),
              SelectableText(
                folder,
                style: const TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ImportModeOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final bool danger;
  final VoidCallback onTap;

  const _ImportModeOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = danger ? cs.error : cs.primary;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppUi.innerRadius),
          child: Ink(
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppUi.innerRadius),
              border: Border.all(
                color: selected ? accent : cs.outlineVariant,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? accent : cs.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: danger ? cs.error : cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12.8,
                            color: cs.onSurfaceVariant,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Resolves to true once the new level was stored.
Future<bool> showLowStockDialog(
  BuildContext context,
  StockSettingsProvider stock,
) async {
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _ThresholdDialog(stock: stock),
  );
  return done == true;
}

class _DeleteAllDialog extends StatefulWidget {
  final SettingsController controller;

  const _DeleteAllDialog({required this.controller});

  @override
  State<_DeleteAllDialog> createState() => _DeleteAllDialogState();
}

class _DeleteAllDialogState extends State<_DeleteAllDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormDialog(
      title: 'Delete all data?',
      primaryLabel: 'Delete all data',
      destructive: true,
      primaryEnabled: _text.text.trim() == 'DELETE',
      onSubmit: () async {
        await widget.controller.deleteAllData(_text.text);
        return true;
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Every item, sale, installment plan, history entry and stored photo on this device is removed. This cannot be undone. Save a backup first if you may need them.',
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (fieldContext) => TextField(
              controller: _text,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => AppFormDialog.submit(fieldContext),
              decoration: const InputDecoration(
                labelText: 'Type DELETE to confirm',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThresholdDialog extends StatefulWidget {
  final StockSettingsProvider stock;

  const _ThresholdDialog({required this.stock});

  @override
  State<_ThresholdDialog> createState() => _ThresholdDialogState();
}

class _ThresholdDialogState extends State<_ThresholdDialog> {
  late final _text = TextEditingController(
    text: '${widget.stock.lowStockThreshold}',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<bool> _save() async {
    final value = int.tryParse(_text.text.trim());
    if (value == null ||
        value < 0 ||
        value > StockSettingsProvider.maxThreshold) {
      throw const AppException.validation(
        code: 'low_stock_invalid',
        message: 'Enter a whole number from 0 to 999.',
      );
    }
    await widget.stock.setLowStockThreshold(value);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return AppFormDialog(
      title: 'Low stock level',
      primaryLabel: 'Save',
      onSubmit: _save,
      child: Builder(
        builder: (fieldContext) => TextField(
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => AppFormDialog.submit(fieldContext),
          decoration: const InputDecoration(
            labelText: 'Mark as low at this many units or fewer',
          ),
        ),
      ),
    );
  }
}
