import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:metube_desktop/data/screen/screen_engine.dart';
import 'package:metube_desktop/platform/frame_take.dart';

import 'support/temp_dir.dart';

/// The frame engines always answer. Here the player's library is not on
/// the test runner's path, or the clip is not there: either way an engine
/// that ends without an outcome would leave the clip waiting for good.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ember_take_'));
  tearDown(() => removeTempDir(dir));

  test('**the guard**: an engine that cannot start says it failed', () async {
    final outcome = await takeFrames(
      source: '${dir.path}/missing.mp4',
      headers: const {},
      into: Directory('${dir.path}/frames'),
      stop: File('${dir.path}/stop'),
    ).timeout(const Duration(seconds: 30));
    expect(outcome, FrameOutcome.failed);
  });

  test('so does a look', () async {
    final outcome = await takeLook(
      source: '${dir.path}/missing.mp4',
      headers: const {},
      into: Directory('${dir.path}/look'),
      stop: File('${dir.path}/stop'),
      from: Duration.zero,
      to: const Duration(seconds: 4),
      step: const Duration(seconds: 1),
    ).timeout(const Duration(seconds: 30));
    expect(outcome, FrameOutcome.failed);
  });
}
