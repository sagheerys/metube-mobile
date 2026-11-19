import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Windows' own text reader (Windows.Media.Ocr), reached through the
/// PowerShell that every Windows 10 and 11 carries. Nothing is added to the
/// installer, and no picture leaves the computer.
///
/// The script is the app's own, written to its work folder before each
/// run; it reads a list of pictures and writes one JSON file. Measured
/// 2026-11-19: a sixth of a second a picture for the Arabic and English
/// readers together, plus about a second to start.
Future<String?> readScreenText({
  required List<File> pictures,
  required List<String> languages,
  required Directory work,
  void Function(int done)? onProgress,
}) async {
  if (pictures.isEmpty || languages.isEmpty) return null;
  await work.create(recursive: true);
  final sep = Platform.pathSeparator;
  final script = File('${work.path}${sep}read_screen.ps1');
  final list = File('${work.path}${sep}pictures.txt');
  final out = File('${work.path}${sep}read.json');
  await script.writeAsString(_readScript, encoding: utf8);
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
  ]);
  process.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter())
      .listen((line) {
        if (int.tryParse(line.trim()) case final n?) onProgress?.call(n);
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
param([string]$List, [string]$Out, [string]$Langs = "ar,en")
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
  $bitmap = Await ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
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
