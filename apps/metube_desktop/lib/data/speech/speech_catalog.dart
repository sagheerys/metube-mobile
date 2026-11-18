import 'package:mt_core/mt_core.dart';

/// The speech models Ember offers. Two, chosen by measurement on the
/// owner's laptop (no graphics card) over Arabic reels in three dialects
/// and English talks, 2026-11-18. The rest were dropped: the base model
/// garbles Arabic, the plain small one is no better than its compressed
/// copy at three times the size, and the medium one rewrites dialect into
/// formal Arabic, so its text is not what was said.
enum SpeechModel {
  /// The default: the closest to what was said in Arabic, dialect
  /// included, at about twice the clip's length on that laptop.
  accurate(
    id: 'large-v3-turbo-q5_0',
    typicalPace: 1.7,
    file: PinnedFile(
      url:
          'https://huggingface.co/ggerganov/whisper.cpp/resolve/'
          '5359861c739e955e79d9a303bcbc70fb988958b1/'
          'ggml-large-v3-turbo-q5_0.bin',
      size: 574041195,
      sha256:
          '394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2',
    ),
  ),

  /// About twice as fast, with more mistakes in Arabic; English is as good.
  fast(
    id: 'small-q5_1',
    typicalPace: 0.7,
    file: PinnedFile(
      url:
          'https://huggingface.co/ggerganov/whisper.cpp/resolve/'
          '5359861c739e955e79d9a303bcbc70fb988958b1/ggml-small-q5_1.bin',
      size: 190085487,
      sha256:
          'ae85e4a935d7a567bd102fe55afc16bb595bdb618e11b2fc7591bc08120411bb',
    ),
  );

  const SpeechModel({
    required this.id,
    required this.typicalPace,
    required this.file,
  });

  /// Written into each transcript, so a reader knows which model wrote it.
  final String id;

  /// Time taken as a multiple of the clip's length on the laptop it was
  /// measured on (the middle of its reels). Moves the progress until this
  /// computer has measured its own.
  final double typicalPace;
  final PinnedFile file;

  String get fileName => 'ggml-$id.bin';

  static SpeechModel? byName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}

/// The voice detector, which keeps silence and music away from the model.
const speechVoiceModel = (
  name: 'ggml-silero-v5.1.2.bin',
  file: PinnedFile(
    url:
        'https://huggingface.co/ggml-org/whisper-vad/resolve/'
        '9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v5.1.2.bin',
    size: 885098,
    sha256: '29940d98d42b91fbd05ce489f3ecf7c72f0a42f027e4875919a28fb4c04ea2cf',
  ),
);

/// whisper.cpp's Windows build, as its project publishes it. Version
/// 1.9.5's binaries are attached to the build tag `b5454` only.
const speechEngineArchive = PinnedFile(
  url:
      'https://github.com/ggml-org/whisper.cpp/releases/download/b5454/'
      'whisper-bin-x64.zip',
  size: 8928640,
  sha256: '6ba69e3482d7826214f90a6a9c84ca07782aec1e1d0c6a7c30c994fd5d816ccb',
);

/// The program the app runs.
const speechEngineProgram = 'whisper-cli.exe';

/// The files kept from the archive, with their fingerprints, checked
/// before every run: the program and the libraries it loads, one of the
/// processor-specific ones chosen at start. The archive's other thirty
/// programs are left out. Measured: the program runs from these alone.
const speechEngineFiles = <String, String>{
  'whisper-cli.exe':
      '331dba46d6427105d2b802cdbc7eae916ea1c5abf9b0d3b5cfe460d8db8e4366',
  'whisper.dll':
      '034396d75bb5720c1851674ff64a96192b58f6927b68d334ebd254ce6cad9674',
  'ggml.dll':
      '31fe18616d872af9b6134b47a6dff8072ae4ecbe5df0273f4f8dc36766c9db8e',
  'ggml-base.dll':
      'bede0d6b2d387236ecd2b5dd676d51c8984b5b6e0ae461a12174e9c01345c5f0',
  'ggml-cpu-alderlake.dll':
      'd8f5c56ea490394eeae8b271650f2647aecd039a542d6df9e0140726e62a4603',
  'ggml-cpu-cannonlake.dll':
      '74127b40abd4f595d9db6af0fa313a02e18ff42fc228bfa05281e7c788dd4507',
  'ggml-cpu-cascadelake.dll':
      '4b11c427b844eeac87529af9a8d94b35aad2024666beb2a35e59fe3077e4b81e',
  'ggml-cpu-haswell.dll':
      '1306b1014c8118d27234d8ddc0e66ced1f8c8476bf85071595fd182ea9b7263b',
  'ggml-cpu-icelake.dll':
      '2b4dc4c66e7d8fe2807283816e9cf3b7f7d0556f59df34069871e37eab8aed40',
  'ggml-cpu-sandybridge.dll':
      '04edbdebc01a1d421062a960881a4f34d520d99693999518243f332406444c6e',
  'ggml-cpu-skylakex.dll':
      '1774714cf93621406ff35344b54715619a83242ae3e331e44d98a3b35ce801be',
  'ggml-cpu-sse42.dll':
      'f060318772c4c2dbac312bbfff6ea700b85dbc502bb38585a7186d06d549301a',
  'ggml-cpu-x64.dll':
      '4b4b05caba40d4309b5d710ef74c59ba190516b8489f27bdb1ba11ae33c6e9d3',
};
