import 'dart:async';

import 'package:flutter/services.dart';
import 'package:mt_ai/mt_ai.dart' show OcrLine, OcrWord, ScreenFrame, SeenFrame;

/// Why a clip's screen was not read.
enum ScreenFailure {
  /// Neither a copy on the phone nor a file on a reachable server.
  noSource,

  /// No frame could be taken from it: a codec the phone cannot open, or
  /// the stream cut off.
  frames,

  /// The text reader did not run.
  reader,

  /// Google Play services could not give the reader: a phone without
  /// them, or a download that did not finish.
  missing,
}

/// What the phone's reader gave: the frames read, or why there are none.
final class ScreenRead {
  const ScreenRead.frames(this.frames)
    : failure = null,
      cancelled = false,
      detail = null,
      pictures = const [];

  /// The frames themselves, for a provider to read.
  const ScreenRead.pictures(this.pictures)
    : frames = const [],
      failure = null,
      cancelled = false,
      detail = null;
  const ScreenRead.failed(ScreenFailure this.failure, {this.detail})
    : frames = const [],
      pictures = const [],
      cancelled = false;
  const ScreenRead.cancelled()
    : frames = const [],
      pictures = const [],
      failure = null,
      cancelled = true,
      detail = null;

  final List<ScreenFrame> frames;
  final List<SeenFrame> pictures;
  final ScreenFailure? failure;
  final bool cancelled;

  /// What the phone said went wrong, for the log rather than the screen.
  final String? detail;
}

/// Takes a clip's frames and reads the Latin text in each, on the phone.
abstract interface class ScreenReaderPort {
  /// Reads the clip at [path] on the phone, or at [url] on the server with
  /// [headers], one frame every [step], at most [most] frames. [onProgress]
  /// hears (0, 0) while the reader itself is fetched on first use.
  Future<ScreenRead> read({
    String? path,
    String? url,
    Map<String, String> headers = const {},
    required Duration step,
    required int most,
    void Function(int done, int total)? onProgress,
  });

  /// The clip's frames that differ from the last kept, as small JPEG
  /// pictures, at most [most]; nothing is read here.
  Future<ScreenRead> pictures({
    String? path,
    String? url,
    Map<String, String> headers = const {},
    required Duration step,
    required int most,
    void Function(int done, int total)? onProgress,
  });

  Future<void> cancel();
}

/// The phone's frames and Google's on-device reader, over `mt/screen_read`.
final class ChannelScreenReader implements ScreenReaderPort {
  ChannelScreenReader([this._channel = const MethodChannel('mt/screen_read')]);

  final MethodChannel _channel;

  @override
  Future<ScreenRead> read({
    String? path,
    String? url,
    Map<String, String> headers = const {},
    required Duration step,
    required int most,
    void Function(int done, int total)? onProgress,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'progress') return;
      final args = call.arguments;
      if (args is Map && args['done'] is int && args['total'] is int) {
        onProgress?.call(args['done'] as int, args['total'] as int);
      }
    });
    try {
      final raw = await _channel.invokeMethod<Object?>('read', {
        'path': path,
        'url': url,
        'headers': headers,
        'stepMs': step.inMilliseconds,
        'most': most,
      });
      return screenReadFrom(raw);
    } on PlatformException {
      return const ScreenRead.failed(ScreenFailure.reader);
    } on MissingPluginException {
      return const ScreenRead.failed(ScreenFailure.reader);
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }

  @override
  Future<ScreenRead> pictures({
    String? path,
    String? url,
    Map<String, String> headers = const {},
    required Duration step,
    required int most,
    void Function(int done, int total)? onProgress,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'progress') return;
      final args = call.arguments;
      if (args is Map && args['done'] is int && args['total'] is int) {
        onProgress?.call(args['done'] as int, args['total'] as int);
      }
    });
    try {
      final raw = await _channel.invokeMethod<Object?>('frames', {
        'path': path,
        'url': url,
        'headers': headers,
        'stepMs': step.inMilliseconds,
        'most': most,
      });
      return screenPicturesFrom(raw);
    } on PlatformException {
      return const ScreenRead.failed(ScreenFailure.frames);
    } on MissingPluginException {
      return const ScreenRead.failed(ScreenFailure.frames);
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      // Nothing under way to stop.
    } on MissingPluginException {
      // The same, off Android.
    }
  }
}

/// The reader's answer as frames in the computer's shape, each line under
/// `en`: the phone's reader reads Latin script alone. Anything not of that
/// shape is a failure of the reader, never a crash.
ScreenRead screenReadFrom(Object? raw) {
  if (raw is! Map) return const ScreenRead.failed(ScreenFailure.reader);
  final detail = raw['detail'] is String ? raw['detail'] as String : null;
  switch (raw['error']) {
    case 'cancelled':
      return const ScreenRead.cancelled();
    case 'source':
      return ScreenRead.failed(ScreenFailure.noSource, detail: detail);
    case 'frames':
      return ScreenRead.failed(ScreenFailure.frames, detail: detail);
    case 'missing':
      return ScreenRead.failed(ScreenFailure.missing, detail: detail);
    case final Object _:
      return ScreenRead.failed(ScreenFailure.reader, detail: detail);
  }
  final list = raw['frames'];
  if (list is! List) return const ScreenRead.failed(ScreenFailure.reader);
  return ScreenRead.frames([
    for (final f in list)
      if (f case {'ms': final int ms, 'lines': final List lines})
        ScreenFrame(Duration(milliseconds: ms), {
          'en': [
            for (final l in lines)
              if (l case {'words': final List words})
                if (_words(words) case final w when w.isNotEmpty) OcrLine(w),
          ],
        }),
  ]);
}

List<OcrWord> _words(List raw) => [
  for (final w in raw)
    if (w case {
      't': final String t,
      'x': final int x,
      'y': final int y,
      'w': final int ww,
      'h': final int h,
    })
      OcrWord(t, x, y, ww, h),
];

/// The frames the phone took, as pictures with their moments; a failure
/// or a stop as [screenReadFrom] says them.
ScreenRead screenPicturesFrom(Object? raw) {
  if (raw is! Map || raw['error'] != null) return screenReadFrom(raw);
  final list = raw['frames'];
  if (list is! List) return const ScreenRead.failed(ScreenFailure.frames);
  final pictures = <SeenFrame>[
    for (final f in list)
      if (f case {'ms': final int ms, 'jpeg': final List<int> jpeg})
        (at: Duration(milliseconds: ms), jpeg: jpeg),
  ];
  return pictures.isEmpty
      ? const ScreenRead.failed(ScreenFailure.frames)
      : ScreenRead.pictures(pictures);
}
