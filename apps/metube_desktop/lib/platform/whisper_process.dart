import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:mt_ai/mt_ai.dart';

import '../data/speech/speech_engine.dart';

/// whisper.cpp's command-line program running one clip, at a lower
/// priority than the app, and frozen on request so playback has the
/// processor to itself.
///
/// A separate program rather than a library in the app: a model that
/// runs out of memory or crashes takes only its own process down, and
/// stopping it is a kill, with nothing left half-done inside the app.
class WhisperProcess implements SpeechRun {
  WhisperProcess._(this._process, this._handle);

  final Process _process;

  /// A handle with the rights to change priority and to freeze, or 0 when
  /// Windows refused one: the run goes on at normal priority, unfrozen.
  final int _handle;

  final _progress = StreamController<int>.broadcast();
  bool _frozen = false;
  bool _ended = false;

  /// Starts [job] with the program at [cli], whose libraries sit beside it.
  static Future<WhisperProcess> start(String cli, WhisperJob job) async {
    final process = await Process.start(
      cli,
      job.arguments,
      workingDirectory: File(cli).parent.path,
    );
    final handle = _Kernel.open(process.pid);
    if (handle != 0) _Kernel.belowNormal(handle);
    final run = WhisperProcess._(process, handle);
    // Read once here so the handle is let go even if no caller waits.
    unawaited(run.exitCode);
    process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) {
          if (WhisperJob.progressIn(line) case final p?) run._progress.add(p);
        });
    // Its standard output is the text as it goes; the result is the JSON
    // file. Drained so the pipe never fills and stalls the program.
    process.stdout.drain<void>().ignore();
    return run;
  }

  /// Percent done, as the program reports it.
  @override
  Stream<int> get progress => _progress.stream;

  /// The program's exit code once it ends; the handle is let go then.
  @override
  late final Future<int> exitCode = _process.exitCode.then((code) async {
    _ended = true;
    await _progress.close();
    if (_handle != 0) _Kernel.close(_handle);
    return code;
  });

  /// Freezes every thread of the program; [resume] lets it go on from
  /// where it stood. Freezing rather than lowering its priority further:
  /// a model on eight cores still makes a playing video drop frames at
  /// idle priority.
  @override
  void freeze() {
    if (_frozen || _ended || _handle == 0) return;
    if (_Kernel.suspend(_handle)) _frozen = true;
  }

  @override
  void resume() {
    if (!_frozen || _ended || _handle == 0) return;
    if (_Kernel.resume(_handle)) _frozen = false;
  }

  /// Ends the program. A frozen one is let go first, or the kill waits.
  @override
  void kill() {
    resume();
    _process.kill();
  }
}

/// The few Windows calls the run needs, looked up once.
abstract final class _Kernel {
  static final _k32 = DynamicLibrary.open('kernel32.dll');
  static final _nt = DynamicLibrary.open('ntdll.dll');

  static final _open = _k32
      .lookupFunction<
        IntPtr Function(Uint32, Int32, Uint32),
        int Function(int, int, int)
      >('OpenProcess');
  static final _close = _k32
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>('CloseHandle');
  static final _priority = _k32
      .lookupFunction<Int32 Function(IntPtr, Uint32), int Function(int, int)>(
        'SetPriorityClass',
      );
  static final _suspend = _nt
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'NtSuspendProcess',
      );
  static final _resume = _nt
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'NtResumeProcess',
      );

  static const _setInformation = 0x0200;
  static const _suspendResume = 0x0800;
  static const _belowNormal = 0x00004000;

  static int open(int pid) {
    try {
      return _open(_setInformation | _suspendResume, 0, pid);
    } on Object {
      return 0;
    }
  }

  static void belowNormal(int handle) => _priority(handle, _belowNormal);

  /// NTSTATUS: zero is success.
  static bool suspend(int handle) => _suspend(handle) == 0;
  static bool resume(int handle) => _resume(handle) == 0;
  static void close(int handle) => _close(handle);
}
