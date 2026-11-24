/// A model's id as a name: `gemini-3.8-flash` as "Gemini 3.8 Flash", for
/// the line under what it heard, on the phone that asked and on the
/// computer the text reaches by sync.
String hearingModelName(String? id) => (id ?? '')
    .split('-')
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

final _stableFlash = RegExp(r'^gemini-(\d+(?:\.\d+)?)-flash$');
final _previewFlash = RegExp(r'^gemini-(\d+(?:\.\d+)?)-flash-preview$');
final _liteFlash = RegExp(r'^gemini-(\d+(?:\.\d+)?)-flash-lite$');

/// [preferred] when [names] has it; else the newest stable Flash among
/// them, by its version number; else [preferred], for the request to say
/// what is wrong.
String pickHearingModel(List<String> names, {required String preferred}) {
  if (names.contains(preferred)) return preferred;
  return _newestFirst(names, _stableFlash).firstOrNull ?? preferred;
}

/// The models to ask next, best first, when the one asked is busy or gone:
/// the stable Flash models, then the one Google keeps pointing at its
/// latest, then the previews, then the light ones. A free key is often
/// refused by one model under load while another still answers (measured
/// 2026-11-24: three busy, the preview answered in 16 s).
List<String> hearingFallbacks(
  List<String> names, {
  required List<String> tried,
}) => [
  ..._newestFirst(names, _stableFlash),
  if (names.contains('gemini-flash-latest')) 'gemini-flash-latest',
  ..._newestFirst(names, _previewFlash),
  ..._newestFirst(names, _liteFlash),
].where((n) => !tried.contains(n)).toList();

List<String> _newestFirst(List<String> names, RegExp shape) {
  final found = [
    for (final n in names)
      if (double.tryParse(shape.firstMatch(n)?.group(1) ?? '') case final v?)
        (name: n, version: v),
  ]..sort((a, b) => b.version.compareTo(a.version));
  return [for (final f in found) f.name];
}
