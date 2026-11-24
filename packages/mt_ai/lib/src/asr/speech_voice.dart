import 'package:mt_core/mt_core.dart';

/// The voice detector, which keeps silence and music away from the speech
/// model: the same file on the desktop and the phone.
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
