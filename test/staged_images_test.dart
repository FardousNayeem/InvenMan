import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:invenman/components/common/media/staged_images.dart';

void main() {
  late Directory dir;
  late String existing;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('staged');
    existing = p.join(dir.path, 'existing.jpg');
    await File(existing).writeAsString('x');
  });
  tearDown(() => dir.delete(recursive: true));

  StagedImagePicker pickerAdding(List<String> names) => (current) async {
    final added = <String>[];
    for (final n in names) {
      final path = p.join(dir.path, n);
      await File(path).writeAsString('x');
      added.add(path);
    }
    return [...current, ...added];
  };

  test('cancel deletes only newly picked files', () async {
    final staged = StagedImages(initialPaths: [existing]);
    await staged.pick(pickerAdding(['new.jpg']));
    expect(staged.paths, hasLength(2));

    await staged.discardUncommitted();
    expect(File(existing).existsSync(), isTrue);
    expect(File(p.join(dir.path, 'new.jpg')).existsSync(), isFalse);
    staged.dispose();
  });

  test('commit keeps new files and purges removed existing ones', () async {
    final staged = StagedImages(initialPaths: [existing]);
    await staged.pick(pickerAdding(['new.jpg']));
    await staged.remove(existing);
    expect(File(existing).existsSync(), isTrue, reason: 'still referenced');

    staged.markCommitted();
    await staged.purgeRemoved();
    staged.dispose();
    await Future<void>.delayed(Duration.zero);

    expect(File(existing).existsSync(), isFalse);
    expect(File(p.join(dir.path, 'new.jpg')).existsSync(), isTrue);
  });

  test('removing a new file deletes it at once', () async {
    final staged = StagedImages();
    await staged.pick(pickerAdding(['a.jpg']));
    await staged.remove(p.join(dir.path, 'a.jpg'));
    expect(File(p.join(dir.path, 'a.jpg')).existsSync(), isFalse);
    staged.dispose();
  });

  test('picks over the limit are deleted, not kept', () async {
    final staged = StagedImages(maxCount: 1);
    await staged.pick(pickerAdding(['a.jpg', 'b.jpg']));
    expect(staged.paths, [p.join(dir.path, 'a.jpg')]);
    expect(File(p.join(dir.path, 'b.jpg')).existsSync(), isFalse);
    staged.markCommitted();
    staged.dispose();
  });
}
