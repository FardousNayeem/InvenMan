import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/components/profile/shop_profile_fields.dart';
import 'package:invenman/controllers/analytics_controller.dart';
import 'package:invenman/controllers/history_controller.dart';
import 'package:invenman/controllers/shop_profile_controller.dart';
import 'package:invenman/models/history.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/secure/secret_store.dart';

HistoryEntry _entry(String action, String item, DateTime at) => HistoryEntry(
  itemName: item,
  action: action,
  details: '',
  createdAt: at.toUtc(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('history controller', () {
    final now = DateTime.now();
    final entries = [
      _entry('Sold', 'Phone', now),
      _entry('Restocked', 'Case', now.subtract(const Duration(days: 1))),
      _entry('Sale Voided', 'Phone', now.subtract(const Duration(days: 3))),
      _entry('Invoice Emailed', 'Phone', now),
      _entry('Installment Note', 'Tab', now),
    ];

    test('maps new event types to filter buckets', () {
      expect(HistoryController.filterValueFor('Restocked'), 'edited');
      expect(HistoryController.filterValueFor('Sale Voided'), 'deleted');
      expect(HistoryController.filterValueFor('Invoice Issued'), 'sold');
      expect(HistoryController.filterValueFor('Invoice Emailed'), 'sold');
      expect(
        HistoryController.filterValueFor('Installment Note'),
        'installment',
      );
    });

    test('filters, searches, sorts and groups', () async {
      final changes = DataChanges.instance;
      final c = HistoryController(changes: changes, fetch: () async => entries);
      await c.load();

      c.setFilter('sold');
      expect(c.visible.map((e) => e.action), ['Sold', 'Invoice Emailed']);

      c.setFilter(HistoryController.defaultFilter);
      c.setQuery(' case ');
      expect(c.visible.single.action, 'Restocked');

      c.setQuery('');
      c.setSort('item');
      final rows = c.rowsFor(c.visible);
      expect(rows.where((r) => r.header != null).map((r) => r.header), [
        'Case',
        'Phone',
        'Tab',
      ]);

      c.setSort('latest');
      final headers = c
          .rowsFor(c.visible, now: now)
          .where((r) => r.header != null)
          .map((r) => r.header)
          .toList();
      expect(headers.take(2), ['Today', 'Yesterday']);
      c.dispose();
    });

    test('reloads when data changes', () async {
      var calls = 0;
      final c = HistoryController(
        fetch: () async {
          calls++;
          return entries;
        },
      );
      await c.load();
      DataChanges.instance.notify({DataScope.inventory});
      await Future<void>.delayed(Duration.zero);
      expect(calls, 2);
      c.dispose();
      DataChanges.instance.notify();
      expect(calls, 2);
    });
  });

  group('shop profile controller', () {
    setUp(() async {
      await AppDatabase.useInMemoryDatabaseForTesting();
      SecretStore.instance = MemorySecretStore();
    });
    tearDown(AppDatabase.close);

    test('tracks dirty state and saves through the provider', () async {
      final fields = ShopProfileFields();
      final c = ShopProfileController(fields);
      await c.load();
      expect(c.loaded, isNotNull);
      expect(c.isDirty, isFalse);

      fields.shopName.text = 'Rahim Telecom';
      c.setEmailMode(EmailModes.smtp);
      c.applyPreset(MailPreset.gmail);
      expect(fields.smtpHost.text, ShopProfileFields.gmailHost);
      c.setSecurity(SmtpSecurity.starttls);
      expect(fields.smtpPort.text, '587');
      expect(c.isDirty, isTrue);

      expect(await c.save(), isTrue);
      expect(c.isDirty, isFalse);
      final saved = ShopProfileProvider.instance.profile;
      expect(saved.shopName, 'Rahim Telecom');
      expect(saved.smtpSecurity, SmtpSecurity.starttls);
      c.dispose();
      fields.dispose();
    });

    test('deletes an unsaved staged logo on dispose', () async {
      final fields = ShopProfileFields();
      final c = ShopProfileController(fields);
      await c.load();
      final dir = await Directory.systemTemp.createTemp('logo_test');
      final file = File('${dir.path}/logo.png')..writeAsBytesSync([1, 2, 3]);

      await c.stageLogo(file.path);
      expect(c.logoPath, file.path);
      c.dispose();
      fields.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(file.existsSync(), isFalse);
      await dir.delete(recursive: true);
    });
  });

  test('analytics controller starts on month and revenue', () {
    final c = AnalyticsController();
    expect(c.metric, ChartMetric.revenue);
    c.setMetric(ChartMetric.units);
    c.toggleTable();
    expect(c.metric, ChartMetric.units);
    expect(c.showTable, isTrue);
    c.dispose();
  });
}
