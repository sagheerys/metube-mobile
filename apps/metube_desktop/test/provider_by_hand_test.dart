import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A provider, its address and its key are set by the user's own hands in
/// the setup, never by a link, a code or an imported file: a message could
/// otherwise point the library's text and the key at a stranger's server.
/// So the setup is the one place that makes a provider.
void main() {
  test('**the guard**: only the setup makes a provider', () {
    final makes = RegExp(r'AiProviderSettings\(');
    final makers = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            makes.hasMatch(f.readAsStringSync()))
          f.path.replaceAll(r'\', '/'),
    ];
    expect(makers, ['lib/features/settings/provider/provider_wizard.dart']);
  });
}
