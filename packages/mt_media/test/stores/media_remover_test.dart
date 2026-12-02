import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mt_media/mt_media.dart';

/// Deleting the phone's files when Android no longer counts some of them
/// as the app's: those are asked for together, in Android's own dialog.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('mt/media_delete');
  late Directory dir;
  late List<List<String>> asked;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mt_remover');
    asked = [];
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  /// Android's dialog: [agree] deletes what it was asked for, as the system
  /// does once the user says yes.
  void dialog({required bool agree}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final paths = List<String>.from(
            (call.arguments as Map)['paths'] as List,
          );
          asked.add(paths);
          if (agree) {
            for (final p in paths) {
              File(p).deleteSync();
            }
          }
          return agree;
        });
  }

  String file(String name) =>
      (File('${dir.path}/$name')..writeAsBytesSync(const [1])).path;

  /// Android refusing the files of an earlier install by path.
  MTMediaRemover refusing(Set<String> notOurs) => MTMediaRemover(
    deleteFile: (f) async {
      if (notOurs.contains(f.path)) {
        throw const FileSystemException('No such file or directory');
      }
      await f.delete();
    },
  );

  test(
    '**the guard**: files Android refuses are asked for together, and '
    'what the user lets go is gone; the rest never reach the dialog',
    () async {
      final mine = file('mine.mp4');
      final old1 = file('old1.mp4');
      final old2 = file('old2.mp3');
      dialog(agree: true);
      final left = await refusing({old1, old2}).deleteAll([mine, old1, old2]);
      expect(left, isEmpty);
      expect(asked, [
        [old1, old2],
      ]);
      for (final p in [mine, old1, old2]) {
        expect(File(p).existsSync(), isFalse);
      }
    },
  );

  test('**the guard**: what the user keeps in the dialog is said to be '
      'left, and stays on the disk', () async {
    final mine = file('mine.mp4');
    final old = file('old.mp4');
    dialog(agree: false);
    final left = await refusing({old}).deleteAll([mine, old]);
    expect(left, {old});
    expect(File(old).existsSync(), isTrue);
    expect(File(mine).existsSync(), isFalse);
  });

  test('**the guard**: a delete Android answers with no error and does not '
      'do counts as refused, as on Android 14 and later', () async {
    final old = file('old.mp4');
    dialog(agree: true);
    final silent = MTMediaRemover(deleteFile: (_) async {});
    final left = await silent.deleteAll([old]);
    expect(asked, [
      [old],
    ]);
    expect(left, isEmpty);
    expect(File(old).existsSync(), isFalse);
  });

  test('nothing refused, nothing asked; a file already gone counts as '
      'deleted', () async {
    final mine = file('mine.mp4');
    dialog(agree: true);
    final left = await const MTMediaRemover().deleteAll([
      mine,
      '${dir.path}/never.mp4',
    ]);
    expect(left, isEmpty);
    expect(asked, isEmpty);
  });

  test(
    'an Android without the dialog leaves the refused file, said so',
    () async {
      final old = file('old.mp4');
      // No handler: the channel is missing, as on an Android before 11.
      final left = await refusing({old}).deleteAll([old]);
      expect(left, {old});
    },
  );
}
