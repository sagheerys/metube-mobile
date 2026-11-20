import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import '../data/ai/provider_data.dart';

/// The provider's ledger, beside the other AI files in Ember's data folder
/// (`%APPDATA%\\MeTube Ember\\ai\\ledger.json`).
List<Override> aiProviderOverrides(Directory roaming) {
  final sep = Platform.pathSeparator;
  return [
    aiLedgerProvider.overrideWithValue(
      AiLedger(File('${roaming.path}${sep}ai${sep}ledger.json')),
    ),
  ];
}
