import 'package:mt_ai/mt_ai.dart';
import 'package:test/test.dart';

/// The order the setup lists the ready-made providers in.
void main() {
  test('**the guard**: the recommended provider leads the list, the free '
      'one follows, and none was dropped', () {
    expect(AiTemplates.recommended, same(AiTemplates.deepSeek));
    expect(AiTemplates.cloud.first, same(AiTemplates.recommended));
    expect(AiTemplates.cloud[1], same(AiTemplates.gemini));
    expect(
      {for (final t in AiTemplates.cloud) t.id},
      {'deepseek', 'gemini', 'openai', 'anthropic', 'openrouter', 'groq'},
    );
  });

  test('every ready-made provider says where its keys are made', () {
    for (final t in AiTemplates.cloud) {
      expect(t.keysPage, isNotNull, reason: t.id);
      expect(t.keysPage!.scheme, 'https', reason: t.id);
    }
  });
}
