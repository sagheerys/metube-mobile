import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';

final summaryWishesProvider = AsyncNotifierProvider<SummaryWishes, CardWishes>(
  SummaryWishes.new,
);

/// How every summary is asked for: its length, instructions the user
/// wrote once, and names to keep exactly as written. Kept on this device;
/// a card says which it was made with.
class SummaryWishes extends AsyncNotifier<CardWishes> {
  static const lengthKey = 'ai_summary_length';
  static const extraKey = 'ai_summary_extra';
  static const termsKey = 'ai_summary_terms';

  @override
  Future<CardWishes> build() async {
    final kv = ref.read(keyValueStoreProvider);
    return CardWishes(
      length:
          CardLength.values.asNameMap()[await kv.getString(lengthKey)] ??
          CardLength.medium,
      extra: await kv.getString(extraKey),
      terms: await kv.getString(termsKey),
    );
  }

  Future<void> setLength(CardLength length) async {
    final now = await future;
    await ref.read(keyValueStoreProvider).setString(lengthKey, length.name);
    state = AsyncData(
      CardWishes(length: length, extra: now.extra, terms: now.terms),
    );
  }

  /// [typed] as kept: trimmed, cut where it would be cut when sent.
  Future<void> setExtra(String typed) async {
    final now = await future;
    final extra = CardWishes(extra: typed).extraSent ?? '';
    await ref.read(keyValueStoreProvider).setString(extraKey, extra);
    state = AsyncData(
      CardWishes(
        length: now.length,
        extra: extra.isEmpty ? null : extra,
        terms: now.terms,
      ),
    );
  }

  /// The names [typed], as kept: trimmed, cut where they would be cut when
  /// sent.
  Future<void> setTerms(String typed) async {
    final now = await future;
    final terms = CardWishes(terms: typed).termsSent ?? '';
    await ref.read(keyValueStoreProvider).setString(termsKey, terms);
    state = AsyncData(
      CardWishes(
        length: now.length,
        extra: now.extra,
        terms: terms.isEmpty ? null : terms,
      ),
    );
  }
}
