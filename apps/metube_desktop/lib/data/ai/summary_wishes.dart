import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_core/mt_core.dart';

import '../../di.dart';

final summaryWishesProvider = AsyncNotifierProvider<SummaryWishes, CardWishes>(
  SummaryWishes.new,
);

/// How every summary is asked for: its length, and instructions the user
/// wrote once. Kept on this computer; a card says which it was made with.
class SummaryWishes extends AsyncNotifier<CardWishes> {
  static const lengthKey = 'ai_summary_length';
  static const extraKey = 'ai_summary_extra';

  @override
  Future<CardWishes> build() async {
    final kv = ref.read(keyValueStoreProvider);
    return CardWishes(
      length:
          CardLength.values.asNameMap()[await kv.getString(lengthKey)] ??
          CardLength.medium,
      extra: await kv.getString(extraKey),
    );
  }

  Future<void> setLength(CardLength length) async {
    final extra = (await future).extra;
    await ref.read(keyValueStoreProvider).setString(lengthKey, length.name);
    state = AsyncData(CardWishes(length: length, extra: extra));
  }

  /// [typed] as kept: trimmed, cut where it would be cut when sent.
  Future<void> setExtra(String typed) async {
    final length = (await future).length;
    final extra = CardWishes(extra: typed).extraSent ?? '';
    await ref.read(keyValueStoreProvider).setString(extraKey, extra);
    state = AsyncData(
      CardWishes(length: length, extra: extra.isEmpty ? null : extra),
    );
  }
}
