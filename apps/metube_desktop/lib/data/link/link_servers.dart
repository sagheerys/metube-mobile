import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ai/mt_ai.dart';

import '../addresses_data.dart';
import '../setup_data.dart';

/// Every host this computer knows its server by: each saved address (at
/// home, through a tunnel), the one in use, and the one it was set up on.
/// No clip's link on any of them reaches the assistant: a tunnel's public
/// name looks like any web page, and a clip kept only on the server is
/// keyed by its address there.
///
/// Read before the first frame, as the addresses are, so there is no
/// moment when the list is still empty and a snapshot could be written
/// without it.
final linkServerHostsProvider = Provider<Set<String>>((ref) {
  final addresses = ref.watch(addressesProvider);
  return serverHostsOf([
    ...addresses.urls,
    ?addresses.active,
    ?ref.watch(serverSetupProvider)?.baseUrl,
  ]);
});
