import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metube_super/di.dart';
import 'package:metube_super/features/library/library_providers.dart';
import 'package:metube_super/features/screen/screen_data.dart';
import 'package:metube_super/features/screen/screen_view.dart';
import 'package:mt_core/mt_core.dart';
import 'package:mt_media/library.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('../../packages/mt_ui/assets/fonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  testWidgets('shot', (tester) async {
    await _font('packages/mt_ui/Tajawal', ['Tajawal-Regular.ttf', 'Tajawal-Medium.ttf', 'Tajawal-Bold.ttf']);
    await _font('packages/mt_ui/NotoKufiArabic', ['NotoKufiArabic-Medium.ttf', 'NotoKufiArabic-Bold.ttf']);
    await tester.binding.setSurfaceSize(const Size(384, 500));
    const url = 'https://www.instagram.com/reel/n71rr';
    final read = ScreenText(
      canonicalUrl: url,
      readAt: DateTime(2026, 12, 2),
      by: 'Gemini',
      lines: const [
        ScreenLine(Duration(seconds: 1), 'كيف تسوي'),
        ScreenLine(Duration(seconds: 1), 'ملف PDF تفاعلي'),
        ScreenLine(Duration(seconds: 21), 'اذا تعرف'),
        ScreenLine(Duration(seconds: 21), 'اكتب الطريقة'),
        ScreenLine(Duration(seconds: 25), 'github.com/anthropics/skills'),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
          loggerProvider.overrideWithValue(
            MTLogger(filePath: '${Directory.systemTemp.path}/shot.log'),
          ),
          screenTextForProvider.overrideWith((ref, u) async => read),
          libraryItemsProvider.overrideWith(
            (ref) async => const [LibraryItem(canonicalUrl: url, title: 'r')],
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: mtTheme(MTVariant.superApp, Brightness.dark),
          locale: const Locale('ar'),
          localizationsDelegates: MTLocalizations.localizationsDelegates,
          supportedLocales: MTLocalizations.supportedLocales,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: ScreenView(url: url, onMoment: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('line_gap.png'),
    );
  });
}
