import 'dart:convert';
import 'dart:io' show InternetAddress, InternetAddressType;

import 'library_snapshot.dart';

/// A clip in the library, as the app knows it, before the link scope is
/// applied. The app builds these; [buildSnapshot] decides what leaves.
class LibraryEntry {
  const LibraryEntry({
    required this.canonicalUrl,
    required this.title,
    required this.platform,
    this.channel,
    this.folder,
    this.duration,
    this.addedAt,
    this.tags = const [],
    this.playlists = const [],
    this.transcripts = const [],
    this.screenFile,
    this.cardFile,
    this.localFile,
  });

  /// The library's key for the clip. Never written to the snapshot as
  /// such: for a file kept only on the server it is a server address.
  final String canonicalUrl;
  final String title;
  final String platform;
  final String? channel;
  final String? folder;
  final Duration? duration;
  final DateTime? addedAt;
  final List<String> tags;
  final List<String> playlists;
  final List<SnapshotTranscript> transcripts;

  /// The name of its screen text's file, when its screen was read.
  final String? screenFile;

  /// The name of its card's file in the language summaries show in.
  final String? cardFile;

  /// Where the clip is kept on this computer, when a copy is.
  final String? localFile;
}

/// What the user lets the linked assistant see.
///
/// It starts empty: a link nobody narrowed shows nothing, and the whole
/// library is a choice made on purpose.
class LinkScope {
  const LinkScope.chosen({this.folders = const {}, this.tags = const {}})
    : wholeLibrary = false;

  const LinkScope.wholeLibrary()
    : wholeLibrary = true,
      folders = const {},
      tags = const {};

  final bool wholeLibrary;
  final Set<String> folders;
  final Set<String> tags;

  bool get isEmpty => !wholeLibrary && folders.isEmpty && tags.isEmpty;

  bool _chosen(LibraryEntry e) =>
      wholeLibrary ||
      (e.folder != null && folders.contains(e.folder)) ||
      e.tags.any(tags.contains);
}

/// The snapshot the companion reads: the clips in [scope], minus every clip
/// in a private folder or with a private tag, whatever the scope says.
///
/// [serverHosts] are every address the app knows its server by (a host, or
/// a whole address), and no clip's link on any of them is shared. Required
/// so that no caller can forget it: a server reached through a public name
/// (a tunnel) looks like any web page, and a clip kept only on the server
/// is keyed by its address there.
LibrarySnapshot buildSnapshot({
  required Iterable<LibraryEntry> entries,
  required LinkScope scope,
  Set<String> privateFolders = const {},
  Set<String> privateTags = const {},
  required Set<String> serverHosts,
  required DateTime now,
  bool prepare = false,
  bool save = false,
  bool point = false,
  String? summaryLanguage,
}) {
  final servers = serverHostsOf(serverHosts);
  final clips = <SnapshotClip>[];
  for (final e in entries) {
    if (!scope._chosen(e)) continue;
    if (e.folder != null && privateFolders.contains(e.folder)) continue;
    if (e.tags.any(privateTags.contains)) continue;
    clips.add(
      SnapshotClip(
        id: clipIdFor(e.canonicalUrl),
        title: e.title,
        platform: e.platform,
        url: publicPageUrl(e.canonicalUrl, serverHosts: servers),
        channel: e.channel,
        folder: e.folder,
        duration: e.duration,
        addedAt: e.addedAt,
        // A private tag never leaves, even on a clip that is otherwise in.
        tags: [
          for (final t in e.tags)
            if (!privateTags.contains(t)) t,
        ],
        playlists: e.playlists,
        transcripts: [
          for (final t in e.transcripts)
            if (SnapshotTranscript.isTranscriptFile(t.file)) t,
        ],
        screen: switch (e.screenFile) {
          final String f when SnapshotTranscript.isTranscriptFile(f) => f,
          _ => null,
        },
        card: switch (e.cardFile) {
          final String f when SnapshotTranscript.isTranscriptFile(f) => f,
          _ => null,
        },
        localFile: switch (e.localFile) {
          final String f when SnapshotClip.isMediaPath(f) => f,
          _ => null,
        },
      ),
    );
  }
  return LibrarySnapshot(
    writtenAt: now,
    clips: clips,
    prepare: prepare,
    save: save,
    point: point,
    summaryLanguage: summaryLanguage,
  );
}

/// A stable, opaque handle for a clip: the same link always gives the same
/// id, so an assistant can come back to a clip, and the id reveals nothing
/// a file name or a path would.
String clipIdFor(String canonicalUrl) {
  // 64-bit FNV-1a; integers wrap at 64 bits, as the algorithm expects.
  var hash = (0xcbf29ce4 << 32) | 0x84222325;
  for (final byte in utf8.encode(canonicalUrl)) {
    hash ^= byte;
    hash *= 0x100000001b3;
  }
  String half(int v) => v.toRadixString(16).padLeft(8, '0');
  return 'c_${half(hash >>> 32)}${half(hash & 0xFFFFFFFF)}';
}

/// [link] when it is a page anyone on the internet can open; null when it
/// points into the home network, carries a user name or password, is on
/// one of [serverHosts], or is not a web page at all. The server's address
/// must never reach the assistant, and a clip kept only on the server has
/// its address as a key.
String? publicPageUrl(String link, {Set<String> serverHosts = const {}}) {
  final uri = Uri.tryParse(link.trim());
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return null;
  }
  if (uri.userInfo.isNotEmpty || uri.hasPort && !_webPorts.contains(uri.port)) {
    return null;
  }
  final host = _bare(uri.host);
  if (host.isEmpty || _isHomeHost(host)) return null;
  if (serverHostsOf(serverHosts).contains(host)) return null;
  return uri.removeFragment().toString();
}

/// The host names in [addresses], each a host (`metube.example.com`) or a
/// whole address (`https://metube.example.com:8443/base`), compared without
/// regard to case, port or path.
Set<String> serverHostsOf(Iterable<String> addresses) => {
  for (final a in addresses)
    if (Uri.tryParse(a.contains('://') ? a.trim() : 'http://${a.trim()}')
        case final uri? when uri.host.isNotEmpty)
      _bare(uri.host),
};

/// A host as compared: lower case, without the trailing dot a fully
/// qualified name may carry.
String _bare(String host) =>
    host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');

const _webPorts = {80, 443};

const _homeSuffixes = [
  '.local',
  '.lan',
  '.home',
  '.home.arpa',
  '.internal',
  '.localdomain',
  '.ts.net',
];

bool _isHomeHost(String host) {
  final address = InternetAddress.tryParse(host);
  if (address != null) return !_isPublicAddress(address);
  // A name without a dot only resolves inside a network.
  if (!host.contains('.')) return true;
  return host == 'localhost' || _homeSuffixes.any(host.endsWith);
}

bool _isPublicAddress(InternetAddress a) {
  final b = a.rawAddress;
  if (a.type == InternetAddressType.IPv4) {
    return !(b[0] == 10 ||
        b[0] == 127 ||
        b[0] == 0 ||
        (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ||
        (b[0] == 169 && b[1] == 254) ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168));
  }
  // IPv6: loopback, unspecified, unique local (fc00::/7), link local
  // (fe80::/10), and IPv4 written as IPv6.
  final loopbackOrAny = b.sublist(0, 15).every((x) => x == 0);
  final mappedV4 =
      b.sublist(0, 10).every((x) => x == 0) && b[10] == 0xff && b[11] == 0xff;
  return !(loopbackOrAny ||
      mappedV4 ||
      (b[0] & 0xfe) == 0xfc ||
      (b[0] == 0xfe && (b[1] & 0xc0) == 0x80));
}
