import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Links that reach the app from outside its window: a `metube://add` link
/// a browser or another program opened, or a link copied elsewhere that the
/// user chose to add. Each one **opens the add dialog with it; nothing is
/// ever sent to the server by itself**, so a web page that opens such a link
/// can at most put a link in front of the user. A `metube://open` address
/// from a linked assistant plays a clip already in the library instead.
///
/// A link that comes before the window can show it (the app started by the
/// link) waits for the shell.
class IncomingLinks {
  final _waiting = <String>[];
  void Function(String text)? _open;

  void add(String text) {
    if (_open case final open?) {
      open(text);
    } else {
      _waiting.add(text);
    }
  }

  /// The shell, ready to open the add dialog; what waited comes first.
  void listen(void Function(String text) open) {
    _open = open;
    final waiting = [..._waiting];
    _waiting.clear();
    waiting.forEach(open);
  }

  void cancel() => _open = null;
}

/// Overridden in main with the one the start arguments and the second
/// start feed.
final incomingLinksProvider = Provider((ref) => IncomingLinks());

/// The link a `metube://add?url=…` address carries, when it is a web link;
/// anything else (another action, a `file:` or `javascript:` link, a
/// malformed address) is null.
String? linkFromProtocol(String address) {
  final uri = Uri.tryParse(address.trim());
  if (uri == null || uri.scheme != protocolScheme) return null;
  final action = uri.host.isNotEmpty ? uri.host : uri.path;
  if (action != 'add') return null;
  // Everything after `url=`, so a link sent without encoding keeps its own
  // `&t=…`; an encoded one decodes the same.
  final query = uri.query;
  final raw = query.startsWith('url=')
      ? Uri.decodeQueryComponent(query.substring(4))
      : uri.queryParameters['url'] ?? '';
  final link = Uri.tryParse(raw.trim());
  if (link == null || !(link.isScheme('http') || link.isScheme('https'))) {
    return null;
  }
  return link.host.isEmpty ? null : link.toString();
}

/// A clip and the second to start it at, from a linked assistant's answer.
class ClipMoment {
  const ClipMoment(this.clip, this.at);

  /// The opaque id the link snapshot gives the clip.
  final String clip;
  final Duration at;
}

/// The clip a `metube://open?clip=…&t=…` address names, when the id has the
/// snapshot's shape. It only starts a clip already in the library, so a web
/// page that opens such a link can do no more than play it.
ClipMoment? clipMomentFromProtocol(String address) {
  final uri = Uri.tryParse(address.trim());
  if (uri == null || uri.scheme != protocolScheme) return null;
  final action = uri.host.isNotEmpty ? uri.host : uri.path;
  if (action != 'open') return null;
  final clip = uri.queryParameters['clip'] ?? '';
  if (!_clipId.hasMatch(clip)) return null;
  final seconds = int.tryParse(uri.queryParameters['t'] ?? '') ?? 0;
  return ClipMoment(clip, Duration(seconds: seconds.clamp(0, _longest)));
}

final _clipId = RegExp(r'^c_[0-9a-f]{16}$');

/// No clip runs this long; a larger number is a bad link, not a moment.
const _longest = 7 * 24 * 3600;

/// What a start's arguments bring: web links to add, and `metube://open`
/// addresses kept whole for the shell to resolve. Windows starts the app
/// with the `metube://` address as one argument.
List<String> linksFromArgs(List<String> args) => [
  for (final arg in args)
    ?(linkFromProtocol(arg) ??
        (clipMomentFromProtocol(arg) == null ? null : arg.trim())),
];

const protocolScheme = 'metube';
