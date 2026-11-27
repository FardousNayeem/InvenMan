import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/components/settings/appearance_section.dart';
import 'package:invenman/components/settings/settings_dialogs.dart';
import 'package:invenman/components/settings/settings_tiles.dart';
import 'package:invenman/controllers/settings_controller.dart';
import 'package:invenman/models/backup_models.dart';
import 'package:invenman/screens/shop_profile_screen.dart';
import 'package:invenman/services/export/csv_export_service.dart';
import 'package:invenman/theme/app_ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _controller = SettingsController();

  @override
  void initState() {
    super.initState();
    _loadAutoBackup();
  }

  Future<void> _loadAutoBackup() async {
    try {
      await _controller.loadAutoBackup();
    } catch (_) {
      // The section shows its loading line; backups keep running regardless.
    }
  }

  Future<void> _setAutoBackup(bool enabled) =>
      _guard(() => _controller.setAutoBackupEnabled(enabled));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Runs an action and reports its failure in a snackbar.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) _showSnackBar(errorText(e));
    }
  }

  Future<void> _exportBackup() => _guard(() async {
    final saved = await _controller.exportBackup();
    if (saved && mounted) _showSnackBar('Backup saved.');
  });

  Future<void> _exportCsv(CsvExportKind kind) => _guard(() async {
    final saved = await _controller.exportCsv(kind);
    if (saved && mounted) _showSnackBar('Spreadsheet saved.');
  });

  Future<void> _importBackup() => _guard(() async {
    final candidate = await _controller.pickBackup();
    if (candidate == null || !mounted) return;

    final outcome = await showImportBackupDialog(
      context,
      controller: _controller,
      candidate: candidate,
      safetyFolder: _controller.autoBackup?.folderPath,
    );
    if (outcome == null || !mounted) return;
    final summary = outcome.summary;
    final counts =
        '${summary.itemsInserted} items, '
        '${summary.salesInserted} sales and '
        '${summary.installmentPlansInserted} installment plans';
    _showSnackBar(
      outcome.mode == ImportMode.replace
          ? 'Restored $counts.'
          : 'Imported $counts.',
    );
  });

  Future<void> _deleteAllData() async {
    final deleted = await showDeleteAllDialog(context, _controller);
    if (deleted && mounted) {
      _showSnackBar('All data on this device was deleted.');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final privacy = context.watch<PrivacyProvider>();
    final stock = context.watch<StockSettingsProvider>();
    final threshold = stock.lowStockThreshold;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final busy = _controller.busy;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppUi.pageHPadding,
                12,
                AppUi.pageHPadding,
                AppUi.pageBottomPadding,
              ),
              children: [
                if (busy) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                ],
                SettingsActionTile(
                  icon: Icons.storefront_outlined,
                  title: 'Shop profile',
                  subtitle: 'Shop details, letterhead and invoice email.',
                  onTap: busy
                      ? null
                      : () => Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => const ShopProfileScreen(),
                          ),
                        ),
                ),
                const SizedBox(height: AppUi.sectionGap),
                const AppearanceSection(),
                const SizedBox(height: AppUi.sectionGap),
                AppSectionCard(
                  title: 'Privacy',
                  child: SettingsSwitchRow(
                    title: 'Hide prices and customers',
                    subtitle:
                        'Masks costs, profit, payments and customer details for when someone else can see the screen.',
                    value: privacy.hideSensitiveValues,
                    onChanged: (_) => privacy.toggleSensitiveVisibility(),
                  ),
                ),
                const SizedBox(height: AppUi.sectionGap),
                AppSectionCard(
                  title: 'Stock',
                  child: SettingsActionTile(
                    icon: Icons.inventory_2_outlined,
                    title:
                        'Low stock at $threshold ${threshold == 1 ? 'unit' : 'units'}',
                    subtitle: threshold == 0
                        ? 'Only items with no stock are flagged.'
                        : 'Items with $threshold or fewer left are marked low stock.',
                    onTap: busy
                        ? null
                        : () => showLowStockDialog(context, stock),
                  ),
                ),
                const SizedBox(height: AppUi.sectionGap),
                AppSectionCard(
                  title: 'Spreadsheets',
                  subtitle:
                      'CSV files open in Excel, Google Sheets and LibreOffice.',
                  child: Column(
                    children: [
                      SettingsActionTile(
                        icon: Icons.inventory_outlined,
                        title: 'Export inventory',
                        subtitle: 'Every item with stock, cost and MRP.',
                        onTap: busy
                            ? null
                            : () => _exportCsv(CsvExportKind.inventory),
                      ),
                      const SizedBox(height: 12),
                      SettingsActionTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'Export sales',
                        subtitle: 'Every sale with price, profit and customer.',
                        onTap: busy
                            ? null
                            : () => _exportCsv(CsvExportKind.sales),
                      ),
                      const SizedBox(height: 12),
                      SettingsActionTile(
                        icon: Icons.calendar_month_outlined,
                        title: 'Export installments',
                        subtitle:
                            'Every plan with collected and remaining amounts.',
                        onTap: busy
                            ? null
                            : () => _exportCsv(CsvExportKind.installments),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppUi.sectionGap),
                AppSectionCard(
                  title: 'Backup',
                  subtitle:
                      'A backup file holds all records, product photos and installment documents.',
                  child: Column(
                    children: [
                      SettingsActionTile(
                        icon: Icons.save_alt_rounded,
                        title: 'Save a backup',
                        subtitle: 'Keep it somewhere other than this device.',
                        onTap: busy ? null : _exportBackup,
                      ),
                      const SizedBox(height: 12),
                      SettingsActionTile(
                        icon: Icons.upload_file_rounded,
                        title: 'Import a backup',
                        subtitle:
                            'Add its records to this device, or replace everything here with it.',
                        onTap: busy ? null : _importBackup,
                      ),
                      const SizedBox(height: 12),
                      SettingsActionTile(
                        icon: Icons.delete_forever_rounded,
                        title: 'Delete all data',
                        subtitle:
                            'Removes every record and stored photo from this device.',
                        danger: true,
                        onTap: busy ? null : _deleteAllData,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppUi.sectionGap),
                _AutoBackupSection(
                  status: _controller.autoBackup,
                  onChanged: busy ? null : _setAutoBackup,
                ),
                const SizedBox(height: AppUi.sectionGap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Your data stays on this device. Nothing is uploaded.',
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AutoBackupSection extends StatelessWidget {
  final AutoBackupStatus? status;
  final ValueChanged<bool>? onChanged;

  const _AutoBackupSection({required this.status, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = this.status;
    final labelStyle = TextStyle(
      fontSize: 12.8,
      fontWeight: FontWeight.w500,
      color: cs.onSurfaceVariant,
    );
    const valueStyle = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600);

    return AppSectionCard(
      title: 'Automatic backup',
      subtitle:
          'A backup file is saved on this device once a day when the app opens. The last 7 are kept.',
      child: status == null
          ? Text('Loading...', style: labelStyle)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SettingsSwitchRow(
                  title: 'Back up every day',
                  value: status.enabled,
                  onChanged: onChanged,
                ),
                const Divider(height: 24),
                Text('Last automatic backup', style: labelStyle),
                const SizedBox(height: 2),
                Text(
                  status.lastRunAt == null
                      ? 'Not yet'
                      : DateTimeUtils.compactDateTime(status.lastRunAt),
                  style: valueStyle,
                ),
                const SizedBox(height: 12),
                Text('Saved in', style: labelStyle),
                const SizedBox(height: 2),
                SelectableText(status.folderPath, style: valueStyle),
                const SizedBox(height: 8),
                Text(
                  'These files stay on this device. Copy one elsewhere to keep it safe if the device is lost.',
                  style: labelStyle,
                ),
              ],
            ),
    );
  }
}
