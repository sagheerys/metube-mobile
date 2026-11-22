import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'cores.dart';

/// Windows' own text reader (Windows.Media.Ocr), reached through the
/// PowerShell that every Windows 10 and 11 carries. Nothing is added to the
/// installer, and no picture leaves the computer.
///
/// The script is the app's own, written to its work folder before each
/// run; it reads a list of pictures and writes one JSON file. Several run
/// at once, each on every n-th picture: Windows' readers use one core
/// each, and measured 2026-11-22 on 120 frames, four processes read 2.6
/// times as fast as one and eight only 3 times, each starting in about a
/// second. A picture wider than [_readWidth] is read shrunk to it.
Future<String?> readScreenText({
  required List<File> pictures,
  required List<String> languages,
  required Directory work,
  void Function(int done)? onProgress,
}) async {
  if (pictures.isEmpty || languages.isEmpty) return null;
  await work.create(recursive: true);
  final script = File('${work.path}${Platform.pathSeparator}read_screen.ps1');
  await script.writeAsString(_readScript, encoding: utf8);
  final lanes = math.min(math.min(workerCores, _mostReaders), pictures.length);
  final done = List.filled(lanes, 0);
  final read = await Future.wait([
    for (var lane = 0; lane < lanes; lane++)
      _readLane(
        [for (var i = lane; i < pictures.length; i += lanes) pictures[i]],
        languages,
        script,
        work,
        lane,
        (n) {
          done[lane] = n;
          onProgress?.call(done.reduce((a, b) => a + b));
        },
      ),
  ]);
  final all = <Object?>[];
  for (final raw in read) {
    if (raw == null) return null;
    // One picture comes back as an object rather than a list of one.
    switch (jsonDecode(raw)) {
      case final List list:
        all.addAll(list);
      case final Object one:
        all.add(one);
    }
  }
  return jsonEncode(all);
}

/// Readers run at once; see [readScreenText].
const _mostReaders = 4;

/// The widest picture read as it is. Measured 2026-11-22 on 4K frames of a
/// talk: shrunk to this width they read 1.7 times as fast and the English
/// reader still found 98% of its words. A reel, 1080 wide, is untouched.
const _readWidth = 1920;

/// One reader process over [pictures]; its JSON, or null when it failed.
Future<String?> _readLane(
  List<File> pictures,
  List<String> languages,
  File script,
  Directory work,
  int lane,
  void Function(int done) onProgress,
) async {
  final sep = Platform.pathSeparator;
  final list = File('${work.path}${sep}pictures_$lane.txt');
  final out = File('${work.path}${sep}read_$lane.json');
  await list.writeAsString(pictures.map((p) => p.path).join('\n'));
  if (out.existsSync()) await out.delete();
  final process = await Process.start('powershell.exe', [
    '-NoProfile',
    '-NonInteractive',
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    script.path,
    '-List',
    list.path,
    '-Out',
    out.path,
    '-Langs',
    languages.join(','),
    '-Max',
    '$_readWidth',
  ]);
  process.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter())
      .listen((line) {
        if (int.tryParse(line.trim()) case final n?) onProgress(n);
      });
  process.stderr.drain<void>().ignore();
  final code = await process.exitCode;
  if (code != 0 || !out.existsSync()) return null;
  return out.readAsString();
}

/// The reading languages installed in Windows, as base tags.
Future<Set<String>> installedOcrLanguages() async {
  try {
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      _languagesCommand,
    ], stdoutEncoding: utf8);
    if (result.exitCode != 0) return const {};
    return {
      for (final line in '${result.stdout}'.split(RegExp(r'\s+')))
        if (line.trim().isNotEmpty) line.trim().split('-').first.toLowerCase(),
    };
  } on ProcessException {
    return const {};
  }
}

const _languagesCommand =
    r'$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, '
    r'ContentType = WindowsRuntime]; '
    r'[Windows.Media.Ocr.OcrEngine]::AvailableRecognizerLanguages | '
    r'ForEach-Object { $_.LanguageTag }';

/// Reads each listed picture with each language's reader and writes, per
/// picture, the lines with their words and boxes. It prints how many
/// pictures are done after each one. The list is read with .NET rather
/// than Get-Content, whose strings carry hidden properties that make
/// ConvertTo-Json walk without end (measured: it never returned).
const _readScript = r'''
param([string]$List, [string]$Out, [string]$Langs = "ar,en", [int]$Max = 0)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
$null = [Windows.Globalization.Language, Windows.Globalization, ContentType = WindowsRuntime]
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
  $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($op, [Type]$type) {
  $task = $asTask.MakeGenericMethod($type).Invoke($null, @($op))
  if (-not $task.Wait(60000)) { throw "timeout waiting for $type" }
  $task.Result
}
$engines = @{}
foreach ($tag in $Langs.Split(',')) {
  $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new($tag))
  if ($null -ne $engine) { $engines[$tag] = $engine }
}
$results = New-Object System.Collections.ArrayList
$done = 0
foreach ($path in [IO.File]::ReadAllLines($List, [Text.Encoding]::UTF8)) {
  if (-not $path) { continue }
  $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
  $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
  $decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
  if ($Max -gt 0 -and $decoder.PixelWidth -gt $Max) {
    $size = New-Object Windows.Graphics.Imaging.BitmapTransform
    $size.ScaledWidth = [uint32]$Max
    $size.ScaledHeight = [uint32][math]::Round($decoder.PixelHeight * $Max / $decoder.PixelWidth)
    $size.InterpolationMode = [Windows.Graphics.Imaging.BitmapInterpolationMode]::Fant
    $bitmap = Await ($decoder.GetSoftwareBitmapAsync([Windows.Graphics.Imaging.BitmapPixelFormat]::Bgra8, [Windows.Graphics.Imaging.BitmapAlphaMode]::Premultiplied, $size, [Windows.Graphics.Imaging.ExifOrientationMode]::IgnoreExifOrientation, [Windows.Graphics.Imaging.ColorManagementMode]::DoNotColorManage)) ([Windows.Graphics.Imaging.SoftwareBitmap])
  } else {
    $bitmap = Await ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
  }
  $read = @{}
  foreach ($tag in $engines.Keys) {
    $res = Await ($engines[$tag].RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
    $read[$tag] = @(foreach ($line in $res.Lines) {
      @{ words = @(foreach ($w in $line.Words) {
        @{ t = $w.Text; x = [int]$w.BoundingRect.X; y = [int]$w.BoundingRect.Y;
           w = [int]$w.BoundingRect.Width; h = [int]$w.BoundingRect.Height } }) }
    })
  }
  $stream.Dispose()
  [void]$results.Add(@{ path = $path; read = $read })
  $done++
  [Console]::Out.WriteLine($done)
}
[IO.File]::WriteAllText($Out, (ConvertTo-Json -InputObject @($results) -Depth 8 -Compress), [Text.UTF8Encoding]::new($false))
''';
