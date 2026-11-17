# Linking an assistant to MeTube Ember (MCP)

MeTube Ember can let an AI assistant installed on the same computer search
your library and read the transcripts of the clips you choose. You then ask
about them in your own words: "which of my clips talk about sourdough?",
"what did he say about backups around minute ten?".

It works through **MCP** (Model Context Protocol), the standard most desktop
assistants use to reach local tools. Ember ships a small companion program,
`metube-mcp.exe`, next to `metube_desktop.exe`. The assistant starts it when
it needs it. The companion reads, and the one thing it starts is Ember itself,
to play a clip you asked for.

## What the assistant can and cannot do

- **Reads, and plays when asked.** It can list clips, search titles and what
  was said, and read a time range of a transcript. Ask it to play a clip or a
  moment and it opens that clip in Ember at that second; your assistant may
  ask you before the first time. It cannot delete, download, add or change
  anything, and it never contacts your server.
- **Why it opens the clip itself.** Most assistants show `metube://` links
  as plain text that cannot be clicked, in chat and in the pages they make.
  Copying a link into the Run box (Windows key + R) works too.
- **Only what you choose.** Reading starts off. When you turn it on, the
  choice starts empty: you pick folders and tags, or the whole library on
  purpose. A clip outside your choice is not written where the companion
  reads, so the assistant has no way to reach it, even by name.
- **No server address, no password, no settings.** The companion has no
  network access at all. It reads a snapshot Ember writes and the transcript
  files it names. A link to a clip's public page (YouTube, Instagram…) is
  included; a link into your home network is not.
- **Works while Ember is closed**, on the library as Ember last wrote it.

## Setting it up

1. In Ember: **Settings › AI › Link an assistant (MCP)**.
2. Turn on **Allow reading**, then choose what the assistant sees.
3. Under **Assistants on this computer**:
   - **Claude Desktop** and **LM Studio**: press **Link**. Ember shows the
     entry it will add and the file it will add it to, keeps a copy of that
     file, and adds the entry without touching anything else in it.
   - **Claude Code**: press **Copy command** and run it in a terminal. It adds
     the companion for your user, in every project.
   - **Another assistant**: press **Copy MCP setup** and paste it into that
     assistant's MCP settings.
4. **Quit the assistant completely and open it again.** Closing its window
   is not enough: most assistants stay in the tray.

The setup the page copies looks like this, with the full path of your
installation:

```json
{
  "mcpServers": {
    "metube": {
      "command": "C:\\Users\\you\\AppData\\Local\\Programs\\MeTube Ember\\metube-mcp.exe",
      "args": []
    }
  }
}
```

### Where Claude Desktop keeps its settings

- Installed from claude.ai: `%APPDATA%\Claude\claude_desktop_config.json`.
- Installed from the **Microsoft Store**: that file is not read. The settings
  live in `%LOCALAPPDATA%\Claude-Data\claude_<package id>\claude_desktop_config.json`,
  next to the app's own preferences. Ember's **Link** button finds the right
  one.

In Claude Desktop, **Settings › Desktop app › Extensions › Local MCP
servers** should then list `metube` as *Running*. Local MCP servers work on
the free plan too.

### Where LM Studio keeps its settings

- LM Studio 0.3: `%USERPROFILE%\.lmstudio\mcp.json`, in the shape above.
- LM Studio's newer app, **Bionic**: that file is not read. Its **MCP**
  settings page lists the servers kept in
  `%USERPROFILE%\.lmstudio\apps\bionic\.internal\ng-mcp.json`, in a shape of
  its own (`"servers": [...]`). Ember's **Link** button writes there when
  Bionic is installed. To add it by hand instead: **Settings › MCP › Add
  custom MCP**, **On this computer**, with the full path of `metube-mcp.exe`
  as the command and no arguments.

A small model running on the processor alone can take minutes to answer:
the companion answers in a fraction of a second, and the rest is the model
thinking.

## Things to know before you link

- **What the assistant reads goes to the company that runs it**, like
  anything else you send it. On a free plan, that company may use your chats
  to improve its models unless you turn that off in the assistant's privacy
  settings.
- **A shared account shares the history.** The link itself lives on this
  computer only; someone using the same assistant account on another device
  cannot reach your library. But the chats are kept in the account's history,
  with what the assistant read in them. Use an account of your own, or Claude
  Code, whose sessions stay on this computer.
- **A clip's text may carry instructions planted for your assistant.** If the
  assistant also has tools that send data out (browsing, mail), it could be
  led to leak what it read. Keep the choice narrow, and review the
  assistant's other tools.
- **Phone and browser apps cannot use this link.** They run in their
  provider's cloud and cannot start a program on your computer.

## What Ember keeps

- `%APPDATA%\MeTube Ember\link\library.json`: the snapshot of the clips you
  chose. Removed when you turn reading off.
- `%APPDATA%\MeTube Ember\link\companion.log`: one line per call, with the
  time, the tool, the clip's opaque id and the size of the answer. Never what
  was searched for and never the content. Ember shows it under **What the
  assistant read**, and **Clear log** empties it.

## Troubleshooting

- **The assistant does not list `metube`.** Quit it fully (from the tray) and
  open it again. Check that the path in its settings points at
  `metube-mcp.exe` in Ember's folder.
- **"The link file is not in the app folder".** An antivirus may have removed
  the unsigned `metube-mcp.exe`. Restore it from the antivirus's quarantine,
  or reinstall Ember. The SHA-256 of each release's companion is published
  with the release, so you can check the file.
- **"An update moved the link file".** The assistant still points at an old
  path. Press **Fix the link**.
- **Ember closes when the assistant closes.** When Ember was closed and the
  assistant opened it to play a clip, some assistants (those built on
  Python's MCP library) end Ember along with everything else they started.
  Open Ember yourself first: the clip then plays in the window you opened,
  and closing the assistant leaves it alone. Claude Desktop, LM Studio and
  Claude Code do not do this.
- **The assistant says MeTube has not shared a library yet.** Turn on
  **Allow reading** in Ember and choose at least one folder or tag.
- **The assistant's settings file is damaged.** Ember will not write into a
  file it cannot read, so nothing in it is lost. Fix or remove the file, then
  link again.
