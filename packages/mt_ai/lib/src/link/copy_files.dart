import 'dart:convert';
import 'dart:io';

import 'library_snapshot.dart';
import 'prepare_files.dart';
import 'whole_file.dart';

/// How far Ember got with copying a clip from the user's server onto this
/// computer for a linked assistant.
enum CopyState { fetching, ready, failed }

/// Why a copy did not arrive.
enum CopyFailure {
  /// The clip has no file on the server to copy.
  notOnServer,

  /// Larger than [CopyLimits.maxBytes].
  tooLarge,

  /// The drive of the offline folder cannot hold it.
  noSpace,

  /// Ember has no offline folder to copy into.
  noFolder,

  /// The pull itself failed: the server could not be reached, or stopped.
  failed,

  /// The user cancelled the copy in Ember.
  cancelled,

  /// The user turned preparing off, or stopped all AI, while it waited.
  stopped,

  /// More requests than Ember takes in an hour.
  tooMany;

  /// Whether asking again soon would end the same way, so the companion
  /// keeps telling the assistant why instead of asking Ember again.
  bool get lasting => switch (this) {
    notOnServer || tooLarge || noSpace || noFolder || tooMany => true,
    failed || cancelled || stopped => false,
  };
}

/// One clip's copy as Ember writes it for the companion. It carries no
/// path: the path reaches the assistant only through the snapshot, where
/// Ember lists the copy like any offline copy, and is checked there.
class CopyStatus {
  const CopyStatus({
    required this.clip,
    required this.state,
    required this.askedAt,
    required this.changedAt,
    this.percent = 0,
    this.failure,
  });

  final String clip;
  final CopyState state;

  /// When the request it answers was written, so the companion tells the
  /// answer to its own request from an earlier one.
  final DateTime askedAt;

  /// When [state] last changed.
  final DateTime changedAt;
  final int percent;
  final CopyFailure? failure;

  CopyStatus copyWith({
    CopyState? state,
    DateTime? changedAt,
    int? percent,
    CopyFailure? failure,
  }) => CopyStatus(
    clip: clip,
    state: state ?? this.state,
    askedAt: askedAt,
    changedAt: changedAt ?? this.changedAt,
    percent: percent ?? this.percent,
    failure: failure ?? this.failure,
  );

  static const schema = 1;

  Map<String, Object> toJson() => {
    'schema': schema,
    'clip': clip,
    'state': state.name,
    'askedAt': askedAt.toUtc().toIso8601String(),
    'changedAt': changedAt.toUtc().toIso8601String(),
    'percent': percent,
    if (failure case final f?) 'failure': f.name,
  };

  /// Null for anything Ember did not write: the folder is one any program
  /// on the computer can write to.
  static CopyStatus? fromJson(Object? raw) {
    if (raw is! Map || raw['schema'] != schema) return null;
    final clip = raw['clip'], percent = raw['percent'];
    final state = CopyState.values.asNameMap()[raw['state']];
    final asked = _time(raw['askedAt']), changed = _time(raw['changedAt']);
    if (clip is! String || !SnapshotClip.isClipId(clip)) return null;
    if (state == null || asked == null || changed == null) return null;
    final failure = CopyFailure.values.asNameMap()[raw['failure']];
    if (state == CopyState.failed && failure == null) return null;
    return CopyStatus(
      clip: clip,
      state: state,
      askedAt: asked,
      changedAt: changed,
      percent: percent is int ? percent.clamp(0, 100) : 0,
      failure: failure,
    );
  }

  static DateTime? _time(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;
}

/// The fixed limits of copying clips for an assistant. Not settings: they
/// bound what an assistant can make Ember pull onto the user's drive.
abstract final class CopyLimits {
  /// The largest clip copied: an hour of 4K is more than an assistant
  /// working on one clip needs, and filling a drive is worse.
  static const maxBytes = 4 * 1024 * 1024 * 1024;

  /// A request Ember did not pick up by then is dropped: the companion
  /// writes one only while Ember is open, so an old one is no one's.
  static const requestLife = Duration(minutes: 2);

  /// The most copies Ember starts for assistants in an hour.
  static const perHour = 10;

  /// How long a failure that would repeat is told before asking again.
  static const lastingFailure = Duration(hours: 1);

  /// How long any other failure is told, so the assistant learns why
  /// before its next call tries once more.
  static const passingFailure = Duration(minutes: 2);

  /// How long a finished copy may take to reach the snapshot: the library
  /// reloads, then the snapshot settles. Past it, the copy has gone since.
  static const readyLag = Duration(minutes: 1);

  /// Past these sizes a file is not one Ember or the companion wrote.
  static const maxStatusBytes = 4096;
  static const maxRequestBytes = 4096;
}

/// The files the companion and Ember share to copy clips, inside `link`
/// in Ember's data folder. The companion writes requests; Ember reads
/// them, makes the clip available offline and writes how it went.
class CopyFiles {
  CopyFiles(this.dataDir);

  final Directory dataDir;

  String get _link => _join([dataDir.path, 'link']);

  Directory get inbox => Directory(_join([_link, 'copy']));

  Directory get statuses => Directory(_join([_link, 'copies']));

  File requestOf(String clip) =>
      File(_join([inbox.path, '${_checked(clip)}.json']));

  File statusOf(String clip) =>
      File(_join([statuses.path, '${_checked(clip)}.json']));

  /// Ember's sign of life for preparing: it is renewed only while Ember is
  /// open and the user lets clips be prepared, which copying needs too.
  Future<bool> isAlive(DateTime now) => PrepareFiles(dataDir).isAlive(now);

  /// The clip a request file asks for, or null for any other name.
  static String? clipOfRequest(String fileName) =>
      PrepareFiles.clipOfRequest(fileName);

  /// Asks Ember to copy [clip]; asking again replaces the request.
  Future<void> request(String clip, DateTime now) => writeRequestWhole(
    requestOf(clip),
    jsonEncode({'clip': clip, 'at': now.toUtc().toIso8601String()}),
  );

  /// When the request in [f] for [clip] was written, or null for a file
  /// that is not one.
  static Future<DateTime?> readRequest(File f, String clip) async {
    try {
      if (await f.length() > CopyLimits.maxRequestBytes) return null;
      final raw = jsonDecode(await f.readAsString());
      if (raw is! Map || raw['clip'] != clip) return null;
      return DateTime.tryParse('${raw['at']}')?.toUtc();
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<CopyStatus?> readStatus(String clip) async {
    final file = statusOf(clip);
    try {
      if (await file.length() > CopyLimits.maxStatusBytes) return null;
      final s = CopyStatus.fromJson(jsonDecode(await file.readAsString()));
      return s?.clip == clip ? s : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Written beside and moved over, so a reader never sees half of it.
  Future<void> writeStatus(CopyStatus status) async {
    final file = statusOf(status.clip);
    await file.parent.create(recursive: true);
    final side = File('${file.path}.new');
    await side.writeAsString(jsonEncode(status.toJson()), flush: true);
    await PrepareFiles.moveOver(side, file);
  }

  static String _checked(String clip) {
    if (!SnapshotClip.isClipId(clip)) {
      throw ArgumentError.value(clip, 'clip', 'not a clip id');
    }
    return clip;
  }
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);
