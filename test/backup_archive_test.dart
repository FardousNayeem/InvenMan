import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/services/backup/backup_archive.dart';

void main() {
  late Directory root;

  setUp(() async => root = await Directory.systemTemp.createTemp('inv_test'));
  tearDown(() => root.delete(recursive: true));

  test('manifest paths cannot escape the extract folder', () {
    expect(
      BackupArchive.resolveInside(root.path, 'assets/a.jpg'),
      p.join(root.path, 'assets', 'a.jpg'),
    );
    expect(BackupArchive.resolveInside(root.path, '../etc/passwd'), isNull);
    expect(BackupArchive.resolveInside(root.path, 'assets/../../x'), isNull);
    expect(BackupArchive.resolveInside(root.path, '/etc/passwd'), isNull);
    expect(BackupArchive.resolveInside(root.path, ''), isNull);
  });

  test(
    'zip entries with ../ are rejected before anything is written',
    () async {
      final archive = Archive()
        ..addFile(ArchiveFile('ok.txt', 2, [1, 2]))
        ..addFile(ArchiveFile('../evil.txt', 2, [1, 2]));
      final out = p.join(root.path, 'out');

      await expectLater(
        BackupArchive.extractArchiveManually(archive, out),
        throwsA(isA<AppException>()),
      );
      expect(File(p.join(root.path, 'evil.txt')).existsSync(), isFalse);
    },
  );

  test('asset kinds follow their folders', () {
    expect(
      BackupArchive.inferAssetKindFromPath('/x/installment_images/a.jpg'),
      'installment',
    );
    expect(
      BackupArchive.inferAssetKindFromPath('/x/branding_images/l.png'),
      'branding',
    );
    expect(
      BackupArchive.inferAssetKindFromPath('/x/product_images/p.jpg'),
      'product',
    );
  });
}
