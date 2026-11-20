import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../provider/ai_reply.dart';

/// Tokens of one task or model in one month.
final class AiTally {
  const AiTally({
    this.requests = 0,
    this.input = 0,
    this.output = 0,
    this.cachedInput = 0,
    this.thinking = 0,
  });

  final int requests;
  final int input;
  final int output;
  final int cachedInput;
  final int thinking;

  int get tokens => input + output;

  AiTally plus(AiUsage u) => AiTally(
    requests: requests + 1,
    input: input + u.input,
    output: output + u.output,
    cachedInput: cachedInput + u.cachedInput,
    thinking: thinking + u.thinking,
  );

  AiTally operator +(AiTally o) => AiTally(
    requests: requests + o.requests,
    input: input + o.input,
    output: output + o.output,
    cachedInput: cachedInput + o.cachedInput,
    thinking: thinking + o.thinking,
  );

  Map<String, int> toJson() => {
    'requests': requests,
    'input': input,
    'output': output,
    'cachedInput': cachedInput,
    'thinking': thinking,
  };

  static AiTally fromJson(Object? raw) {
    if (raw is! Map) return const AiTally();
    int n(String k) => raw[k] is int ? raw[k] as int : 0;
    return AiTally(
      requests: n('requests'),
      input: n('input'),
      output: n('output'),
      cachedInput: n('cachedInput'),
      thinking: n('thinking'),
    );
  }
}

/// A month's use, by task and by model.
final class AiMonth {
  const AiMonth(this.byTask, this.byModel);

  final Map<String, AiTally> byTask;
  final Map<String, AiTally> byModel;

  AiTally get total => byTask.values.fold(const AiTally(), (a, b) => a + b);
}

/// A model's price per million tokens, as the user wrote it: prices change,
/// and one built into the app would be wrong within months.
final class AiPrice {
  const AiPrice({
    required this.input,
    required this.output,
    double? cachedInput,
  }) : cachedInput = cachedInput ?? input;

  final double input;
  final double output;
  final double cachedInput;

  double of(AiTally t) =>
      ((t.input - t.cachedInput) * input +
          t.cachedInput * cachedInput +
          t.output * output) /
      1e6;
}

/// The monthly cap the user set, in tokens or in an estimated amount.
final class AiBudget {
  const AiBudget({this.tokens, this.amount});

  final int? tokens;
  final double? amount;
}

/// One request that left the device: when, to where, for what, and what
/// it cost. Never what was in it.
typedef AiSent = ({
  DateTime at,
  String host,
  String task,
  String model,
  String? clip,
  int input,
  int output,
  String outcome,
});

const _sentKept = 2000;
const _monthsKept = 24;

/// What the models cost, kept on this device only: tokens by month, task
/// and model (the provider's own count), the log of what was sent, and how
/// far the estimate before sending is from that count, per provider and
/// language.
///
/// Writes are queued one after another and each goes to a temporary file
/// first. A damaged file is set aside, not silently started over.
final class AiLedger {
  AiLedger(this.file, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final File file;
  final DateTime Function() _clock;
  Future<void> _queue = Future.value();

  static String monthOf(DateTime at) {
    final u = at.toUtc();
    return '${u.year}-${u.month.toString().padLeft(2, '0')}';
  }

  /// Counts one request. [outcome] is `ok`, or the failure kind of a
  /// request that left and failed, which may still be billed.
  Future<void> record({
    required String task,
    required String host,
    required String model,
    required AiUsage usage,
    String outcome = 'ok',
    String? clip,
    String? language,
    int? estimated,
  }) => _update((json) {
    final at = _clock();
    final months = _map(json, 'months');
    final month = _map(months, monthOf(at));
    for (final (key, name) in [('tasks', task), ('models', model)]) {
      final group = _map(month, key);
      group[name] = AiTally.fromJson(group[name]).plus(usage).toJson();
    }
    final keys = months.keys.toList()..sort();
    if (keys.length > _monthsKept) {
      keys.take(keys.length - _monthsKept).forEach(months.remove);
    }
    final sent = (json['sent'] as List?) ?? [];
    sent.add({
      'at': at.toUtc().toIso8601String(),
      'host': host,
      'task': task,
      'model': model,
      'clip': ?clip,
      'input': usage.input,
      'output': usage.output,
      'outcome': outcome,
    });
    json['sent'] = sent.length > _sentKept
        ? sent.sublist(sent.length - _sentKept)
        : sent;
    if (estimated != null && estimated > 0 && usage.input > 0) {
      final cal = _map(_map(json, 'calibration'), '$host|${language ?? ''}');
      cal['estimated'] = ((cal['estimated'] as int?) ?? 0) + estimated;
      cal['actual'] = ((cal['actual'] as int?) ?? 0) + usage.input;
    }
  });

  Future<AiMonth> month([DateTime? at]) async {
    final json = await _read();
    final m = _map(_map(json, 'months'), monthOf(at ?? _clock()));
    Map<String, AiTally> group(String key) => {
      for (final e in _map(m, key).entries) e.key: AiTally.fromJson(e.value),
    };
    return AiMonth(group('tasks'), group('models'));
  }

  /// The newest first.
  Future<List<AiSent>> sent({int limit = 200}) async {
    final list = ((await _read())['sent'] as List?) ?? const [];
    return [
      for (final e in list.reversed.take(limit).whereType<Map>())
        (
          at: DateTime.tryParse('${e['at']}') ?? DateTime(0),
          host: '${e['host']}',
          task: '${e['task']}',
          model: '${e['model']}',
          clip: e['clip'] as String?,
          input: e['input'] is int ? e['input'] as int : 0,
          output: e['output'] is int ? e['output'] as int : 0,
          outcome: '${e['outcome']}',
        ),
    ];
  }

  /// [estimate] corrected by what [host] counted for [language] so far:
  /// Arabic takes more tokens than English for the same text, and every
  /// tokeniser differs. Kept between a third and three times the estimate.
  Future<int> corrected(String host, String? language, int estimate) async {
    final cal = _map(
      _map(await _read(), 'calibration'),
      '$host|${language ?? ''}',
    );
    final e = cal['estimated'] as int? ?? 0, a = cal['actual'] as int? ?? 0;
    if (e < 1000) return estimate;
    return (estimate * (a / e).clamp(1 / 3, 3)).ceil();
  }

  /// The month's estimated amount, or null when a model it used has no
  /// price: an amount that leaves part out would read as the whole.
  static double? amountOf(AiMonth m, Map<String, AiPrice> prices) {
    var sum = 0.0;
    for (final e in m.byModel.entries) {
      final p = prices[e.key];
      if (p == null) return null;
      sum += p.of(e.value);
    }
    return sum;
  }

  /// How much of [budget] the month used, 1 or more when it is reached.
  /// Null when there is no cap, or the cap is an amount no price can tell.
  static double? used(AiMonth m, AiBudget budget, Map<String, AiPrice> prices) {
    final shares = [
      if (budget.tokens case final t? when t > 0) m.total.tokens / t,
      if (budget.amount case final a? when a > 0)
        if (amountOf(m, prices) case final spent?) spent / a,
    ];
    return shares.isEmpty ? null : shares.reduce((a, b) => a > b ? a : b);
  }

  Future<void> clear() => _update((json) => json.clear());

  Future<void> _update(void Function(Map<String, Object?> json) change) {
    final next = _queue.then((_) async {
      final json = await _read();
      change(json);
      json['schema'] = 1;
      await file.parent.create(recursive: true);
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(json), flush: true);
      await temp.rename(file.path);
    });
    _queue = next.catchError((_) {});
    return next;
  }

  Future<Map<String, Object?>> _read() async {
    if (!await file.exists()) return {};
    try {
      final v = jsonDecode(await file.readAsString());
      if (v is Map<String, Object?>) return v;
    } on FormatException {
      // Set aside below.
    }
    await file.rename('${file.path}.damaged');
    return {};
  }

  static Map<String, Object?> _map(Map<String, Object?> parent, String key) {
    final v = parent[key];
    if (v is Map<String, Object?>) return v;
    final fresh = <String, Object?>{};
    parent[key] = fresh;
    return fresh;
  }
}
