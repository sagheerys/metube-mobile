import 'dart:io' show InternetAddress, InternetAddressType;

/// True when [a] is on a network the user's own router keeps: loopback,
/// the private IPv4 ranges, link-local, the carrier-grade range VPN meshes
/// such as Tailscale hand out, and IPv6 unique-local and link-local. An
/// IPv4 address written as IPv6 is judged by the IPv4 inside it.
bool isHomeAddress(InternetAddress a) {
  final b = a.rawAddress;
  if (a.type == InternetAddressType.IPv4) return _homeV4(b);
  if (a.type != InternetAddressType.IPv6) return false;
  final mappedV4 =
      b.sublist(0, 10).every((x) => x == 0) && b[10] == 0xff && b[11] == 0xff;
  if (mappedV4) return _homeV4(b.sublist(12));
  final loopback = b.sublist(0, 15).every((x) => x == 0) && b[15] == 1;
  return loopback ||
      (b[0] & 0xfe) == 0xfc ||
      (b[0] == 0xfe && (b[1] & 0xc0) == 0x80);
}

bool _homeV4(List<int> b) =>
    b[0] == 10 ||
    b[0] == 127 ||
    (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ||
    (b[0] == 169 && b[1] == 254) ||
    (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
    (b[0] == 192 && b[1] == 168);

/// True when [host], by its name alone, looks like it is inside the home:
/// a home address, `localhost`, a name without a dot, or a name under a
/// suffix kept for home networks. Only a first answer: a name can resolve
/// anywhere, so a request that must stay home checks the address it
/// actually connects to.
bool looksLikeHomeName(String host) {
  final h = host.toLowerCase().replaceAll(RegExp(r'^\[|\]$'), '');
  final address = InternetAddress.tryParse(h);
  if (address != null) return isHomeAddress(address);
  if (h == 'localhost' || !h.contains('.')) return true;
  return _homeSuffixes.any(h.endsWith);
}

const _homeSuffixes = [
  '.local',
  '.lan',
  '.home',
  '.home.arpa',
  '.internal',
  '.localdomain',
  '.ts.net',
];
