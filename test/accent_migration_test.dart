import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/database/db_migrations.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<int> accentAfterUpgrade(int stored) async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await createDbTables(db);
    await db.insert('shop_profile', {
      'id': 1,
      'accent_color': stored,
      'updated_at': DateTime.utc(2026).toIso8601String(),
    });
    await runDbMigrations(
      db,
      14,
      15,
      nowIsoString: () => DateTime.utc(2026).toIso8601String(),
      normalizeExistingInstallmentValues: (_) async {},
    );
    final row = await db.query('shop_profile');
    await db.close();
    return row.single['accent_color'] as int;
  }

  test('old teal default moves to the ink default', () async {
    expect(
      await accentAfterUpgrade(ShopProfile.legacyDefaultAccent),
      ShopProfile.defaultAccent,
    );
  });

  test('a colour the owner picked is kept', () async {
    expect(await accentAfterUpgrade(0xFF7A2E3A), 0xFF7A2E3A);
  });
}
