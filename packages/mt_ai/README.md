# mt_ai

AI features for the server owner's apps (Super and Ember). Lite does not depend
on it.

The first part is the **library link**: the app writes a snapshot of the clips
the user chose to share, and a companion MCP executable lets an assistant on the
same computer (Claude Desktop, Claude Code, LM Studio and others) read them.

- `lib/mt_ai.dart` — for the apps: the snapshot and the link scope, writing
  the snapshot, reading the companion's log, and adding the companion to an
  assistant's MCP settings file without touching the rest of it.
- `lib/companion.dart` and `bin/metube_mcp.dart` — the companion: six reading
  tools and one that plays a clip in Ember, over stdio, answering both the
  `initialize` era of MCP and 2026-07-28.

The companion reads files only and has **no network access**. It imports the
network-free entry points of the other packages, and `test/companion_guard_test.dart`
walks its import graph and fails on anything that could open a socket.

**Pure Dart, no Flutter import**, so it is tested with `dart test`:

```bash
dart test
dart compile exe bin/metube_mcp.dart -o metube-mcp.exe
```
