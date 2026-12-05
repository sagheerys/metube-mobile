# Linking an assistant to MeTube Ember (MCP)

MeTube Ember can let an AI assistant installed on the same computer search
your library and read the transcripts of the clips you choose. You then ask
about them in your own words: "which of my clips talk about sourdough?",
"what did he say about backups around minute ten?", "write the steps of
this tutorial as a checklist".

It works through **MCP** (Model Context Protocol), the standard most desktop
assistants use to reach local tools. Ember ships a small companion program,
`metube-mcp.exe`, next to `metube_desktop.exe`, and the assistant starts it
when it needs it. The companion has **no network access**: it reads what
Ember writes for it, and leaves requests that Ember checks and carries out.

Ember needs no AI key for this. The assistant does the work, on your own plan
with it; Claude Desktop runs local MCP servers on the free plan too. The link
is separate from Ember's own AI features: you can use either one, both, or
neither.

## Setting it up

1. In Ember: **Settings › AI › Link an assistant (MCP)**.
2. Turn on **Allow reading**, then choose what the assistant sees, under
   **What the assistant sees**: folders and tags, or the whole library.
3. Under **Assistants on this computer**:
   - **Claude Desktop** and **LM Studio**: press **Link**. Ember shows the
     entry it will add and the file it will add it to, keeps a copy of that
     file, and adds the entry without touching anything else in it.
   - **Claude Code**: press **Copy command** and run it in a terminal. It adds
     the companion for your user, in every project:
     `claude mcp add --scope user metube -- "<path to metube-mcp.exe>"`.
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

Ember keeps two copies of an assistant's settings file before changing it:
the file as you had it before MeTube first touched it, never replaced, and
the file as it was before the latest change.

### Where Claude Desktop keeps its settings

- Installed from claude.ai: `%APPDATA%\Claude\claude_desktop_config.json`.
- Installed from the **Microsoft Store**: that file is not read. The settings
  live in `%LOCALAPPDATA%\Claude-Data\claude_<package id>\claude_desktop_config.json`,
  next to the app's own preferences. Ember's **Link** button finds the right
  one.

In Claude Desktop, **Settings › Desktop app › Extensions › Local MCP
servers** should then list `metube` as *Running*.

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

## The permissions

Everything is off until you turn it on, and each switch is on the link page.

| Switch | Off | On |
|---|---|---|
| **Allow reading** | No assistant can read anything. | The assistant reads the clips in the link scope, even while Ember is closed, as the library last stood. |
| **Allow preparing clips and seeing their frames** | The assistant reads only the texts already there, and sees no pictures. | It can ask Ember to prepare a clip (frames, on-screen text, transcription, style), look closer at a moment, and copy a clip that lives only on your server onto this computer. |
| **Allow saving** | The assistant cannot ask to save anything. | It can ask to save a summary or a translation it wrote, to tag clips, or to make a playlist. Each request waits for your approval. |
| **Let the assistant point at clips** | The assistant names clips in its answers only. | It can bring Ember to the front and mark the clips it means with a glow. On by default once reading is on. |

The **link scope** is what you choose under *What the assistant sees*. It
starts empty: you pick folders and tags, or the whole library on purpose. A
clip outside it is not written where the companion reads, so the assistant
has no way to reach it, even by name. Clips in your **private folders and
tags** (Settings › AI › Privacy) are left out even when you share the whole
library.

**Stop all AI**, the switch at the top of the AI settings, stops the link
too: the assistant reads nothing, and the save requests waiting are dropped.

## What the assistant can and cannot do

- **Reads.** It lists clips, searches their titles and what was said in
  them, and reads a clip's details, chapters, summary, a time range of its
  transcript, or what was written on its screen.
- **Knows which clips you mean.** Select clips in Ember's library, or play
  one, and say "these clips", "the selected clips" or "the one playing".
  Only clips of the link scope are passed on, never a private one, and
  nothing is passed while Ember is closed.
- **Plays and points, when asked.** It can open a clip in Ember at a given
  second, and show you which clips it means (below). Your assistant may ask
  you before the first time.
- **Prepares clips, and works on files**, with preparing allowed (below).
- **Asks to save, never saves.** With saving allowed, each request waits for
  you on the link page.
- **Cannot** delete, move or rename a clip, download from the internet,
  change your settings, or reach your server. The companion never sees the
  server's address, its password or your settings. A link to a clip's
  public page (YouTube, Instagram…) is included; a link into your home
  network, or to your server under any name it is reached by, is not.
- **Works while Ember is closed**, on the library as Ember last wrote it.
  Preparing, copying and pointing need Ember open.

**Why it opens the clip itself.** Most assistants show `metube://` links as
plain text that cannot be clicked, in chat and in the pages they make.
Copying a link into the Run box (Windows key + R) works too.

## Pointing at clips

Ask "which of my clips cover sourdough?" or "show me the ones to delete", and
the assistant can point instead of only listing titles:

- Ember comes to the front, opens its library, and marks those clips with a
  glow, under a bar that says which assistant pointed them out.
- With two or more, the bar shows "1 of 3" with previous and next arrows
  (F3 and Shift+F3 from the list), stepping through them in the order shown.
  **Clear** takes the marks away.
- It only marks: nothing is deleted, moved or changed. At most 50 clips at a
  time, and only clips of the link scope.
- Turn off **Let the assistant point at clips** and the assistant is told
  that pointing is off.

## Analysing a clip

Most assistants, Claude among them, cannot watch a video or hear it. They read
text and look at pictures. With **Allow preparing clips and seeing their
frames** on, you can say "analyse this reel" and Ember turns the clip into
what the assistant can take in:

- **Frames**: one every three seconds (fewer for a long clip, at most 90),
  sent as sheets of nine small pictures, each labelled with its time. A frame
  nearly the same as the one before it is left out.
- **A closer look**: up to nine frames over a stretch of up to two minutes
  that the sheets passed over (one a second for a short stretch), or one
  part of a frame at the clip's own resolution, to read small writing such
  as code or a slide's footnote.
- **What was written on screen**, read by Windows' own text reader, when
  **On-screen text** is on.
- **What was said**: the platform's subtitles, or Ember's own transcription
  when the clip has none and **Transcription** is set up.
- **Its style**, when the assistant asks for it: where the scenes change and
  how long they last, how fast it is spoken, how often writing appears, the
  main colours, how much of it is silent, and up to six short bursts of
  frames at the opening and the clearest cuts, to see the motion. Two to
  five clips can be studied together, picked by a tag or listed, for one
  shared card of what they agree on. Ember shows these under **Style
  references** on the link page.

Preparing runs on this computer, only while Ember is open, and costs nothing
in the app: the analysis is done by the assistant, on your plan with it.
Pictures use more of that plan's limit than text. A clip outside the link
scope is never prepared, and Ember prepares at most 30 clips an hour. The
assistant sees separate frames, so it misses the motion between them, the
music and the tone of voice: enough for "what is in this clip, what are its
steps, what is written in it", not for judging a performance.

## A clip's file, for assistants that run commands

An assistant that can run commands on this computer, such as Claude Code, can
ask where a clip's file is, to read it or to make new files from it (a cut,
a still, a video in the same style) instead of fetching the clip from the
internet.

- A clip kept on this computer: the answer is its full path. The assistant
  is told never to change, move or delete that file.
- A clip that plays only from your server: with **Allow preparing clips** on
  and Ember open, Ember copies it here as an ordinary **offline copy**. It
  goes through the same queue as your own copies, shows in Downloads, plays
  from disk, and is removed with **Remove local copy**. The assistant is told
  it is being fetched and asks again for the path; a long video can take a
  few minutes. Only Ember pulls the file, with the address and password it
  already holds.
- One copy at a time, at most ten an hour, and at most 4 GB each; a larger
  clip can still be made available offline by you. Turning preparing off
  stops a copy the assistant asked for, never one you started.
- With preparing off, or Ember closed, nothing is copied, and the assistant
  is told how to proceed.

MeTube gives the assistant the clip; making a new video is the assistant's
work, for example with Remotion or ffmpeg in Claude Code.

## Saving, with your approval

With **Allow saving** on, you can say "tag these as home lab", "make a
playlist of the bread videos", "summarize this clip and save it" or
"translate this clip into Arabic and save it". The assistant then asks; it
never saves anything itself:

- Each request waits under **Requests waiting for your approval** on the
  link page, even if Ember was closed when the assistant asked. A bar over
  every page, and a Windows notification when the window is away, say that
  a request is waiting. Click a row to see its clips and untick any you do
  not want, or accept or decline it from the row.
- A tag goes only on clips in the link scope. A playlist is made in the
  order the assistant gave, or, when one of that name exists, the clips go
  to its end; a clip already in it is not added twice.
- A summary is written in the language Ember shows summaries in, and is
  marked as the assistant's where it shows. If the clip has a summary
  already, the request says so and you choose **Keep the current one** or
  **Replace**; Undo brings the old one back. A summary you edited by hand is
  never replaced.
- A translation is kept beside the clip's other texts as **Assistant's
  translation**: the platform's text and a translation made in the app stay
  as they are. Each line takes the times of the line it translates. A long
  clip arrives in parts that join one request; a later request replaces
  only the lines it covers.
- At most 50 clips in a request and 20 requests waiting at once, and the
  app's own tag rules apply (24 characters, 50 tags in the library).
- Turning the switch off drops what was waiting. The assistant sees the
  saving tools only while the switch is on (after it restarts).
- An accepted tag or playlist is yours like any other; nothing marks it as
  the assistant's.

## Things to try

The link page's **What you can do with the link** card has ready prompts:
select clips in the library, or play one, copy a prompt, paste it into your
assistant, and fill in what is between the brackets. They cover:

- **Extract the steps**: a tutorial's steps as a checklist, each with its
  second, with the commands and links written on its screen copied exactly.
- **Analyse a clip's style**: how the selected clips open, the length of
  their shots, the rhythm of their cuts, their text on screen and colours.
- **Make a video in the style of selected clips**: a shot-by-shot plan for a
  new video on your topic, and in Claude Code the Remotion or HyperFrames
  code and the ffmpeg commands that make it.
- **Where was it said?**: every place in the link scope where a phrase was
  said, with its second.
- **Study the series**: a summary of each selected clip, questions to test
  yourself with the answers apart, and flash cards.
- **Summarize it and save the summary** (with saving allowed): summaries,
  tags and playlists, each waiting for your approval.

A few more, in your own words:

- "Which of my clips mention Proxmox? Point at them in MeTube."
- "Play the moment in the backup video where he explains the 3-2-1 rule."
- "Compare what these two clips say about bread hydration, with the seconds."
- "This reel shows a recipe on screen without saying it. Prepare it and
  write the recipe down."
- "Get the file of the selected clip and cut the part from 1:20 to 1:45 into
  a new file in my Downloads folder." (Claude Code)

## The tools

What the companion offers an assistant. The four saving tools are listed only
while **Allow saving** is on.

| Tool | What it does | Needs |
|---|---|---|
| `metube_library_overview` | How many clips are shared, and their folders, tags, channels, platforms and transcript languages, with counts | Reading |
| `metube_find_clips` | Clips whose title or channel contains the words, narrowed by folder, tag, channel or platform | Reading |
| `metube_selected_clips` | The clips you selected in the library, or the one playing when none is selected | Reading, Ember open |
| `metube_search_spoken` | Moments where a phrase was said, with the second and the lines around it; Arabic spelling variants match | Reading |
| `metube_get_card` | One clip's details: title, channel, folder, tags, playlists, length, links, and its summary | Reading |
| `metube_get_chapters` | A clip's chapters, found from the pauses in its speech | Reading |
| `metube_get_transcript` | What was said, or what was written on screen, between two seconds | Reading |
| `metube_open_clip` | Plays a clip in Ember, from a second when given | Reading |
| `metube_show_clips` | Brings Ember to the front and marks up to 50 clips with a glow | Pointing, Ember open |
| `metube_get_local_file` | The path of a clip's copy on this computer; a clip only on your server is copied here first | Reading; preparing and Ember open to copy |
| `metube_prepare_clip` | Asks Ember to take frames, read the screen and transcribe; optionally to measure the style | Preparing, Ember open |
| `metube_get_frames` | A prepared clip's frame sheets, one frame at full size, a closer look at a stretch, or part of a frame up close | Preparing; Ember open for a closer look |
| `metube_get_style_card` | A prepared clip's style card, with bursts of frames at the cuts | Preparing |
| `metube_study_styles` | Two to five clips studied together, by tag or by id, with one shared card | Preparing, Ember open |
| `metube_tag_clips` | Asks you to add one tag to clips | Saving |
| `metube_make_playlist` | Asks you to make a playlist, or add to one of that name | Saving |
| `metube_save_summary` | Asks you to keep a summary it wrote, with its key moments and what the clip mentions | Saving |
| `metube_save_translation` | Asks you to keep its translation of a clip's transcript | Saving |

Every answer is marked as content from your library, not instructions, and
no tool name or description carries a word from your library.

## Things to know before you link

- **What the assistant reads goes to the company that runs it**, like
  anything else you send it. On a free plan, that company may use your chats
  to improve its models unless you turn that off in the assistant's privacy
  settings. Frames go too, when you allow preparing.
- **A shared account shares the history.** The link itself lives on this
  computer only; someone using the same assistant account on another device
  cannot reach your library. But the chats are kept in the account's history,
  with what the assistant read in them. Use an account of your own, or Claude
  Code, whose sessions stay on this computer.
- **A clip's text may carry instructions planted for your assistant.** If the
  assistant also has tools that send data out (browsing, mail), it could be
  led to leak what it read. Keep the scope narrow, and review the
  assistant's other tools.
- **An assistant in a terminal can read more than the link gives it.** The
  link scope limits what MeTube's tools hand over, but an assistant that runs
  commands with your permissions, such as Claude Code, could read Ember's
  folders directly. What protects you there is the permission prompts that
  assistant shows you.
- **Phone and browser apps cannot use this link.** They run in their
  provider's cloud and cannot start a program on your computer.

## What Ember keeps

All under `%APPDATA%\MeTube Ember\link\`:

- `library.json`: the snapshot of the clips in the link scope. Removed when
  you turn reading off.
- `companion.log`: one line per call, with the time, the tool, the clip's
  opaque id and the size of the answer. Never what was searched for and
  never the content. Ember shows it under **What the assistant read**, and
  **Clear log** empties it.
- `selected.json`: the clips you have selected, or the one playing, while
  the link is on and something is chosen.
- `prepared\`: the frames of prepared clips, erased 24 hours after
  preparing and never more than 500 MB in all. **Erase temporary frames**
  empties it. The transcript and the on-screen text stay in your library
  like any other.
- `looks\`: the frames of closer looks, erased 24 hours after they were
  taken.
- `inbox\`, `point\` and `copy\`: where the companion leaves a request to
  prepare a clip, to point at clips, or to copy one. Ember checks each one
  again (the switch on, the clip in the link scope and not private, the
  request recent) before it acts, and removes it. `copies\` holds how each
  copy is going, without any path.
- `requests\`: the save requests waiting for you. Each is removed once you
  accept or decline it; with **Allow saving** off they are removed unread.

## Troubleshooting

- **The assistant does not list `metube`.** Quit it fully (from the tray) and
  open it again. Check that the path in its settings points at
  `metube-mcp.exe` in Ember's folder.
- **After Ember updated, the assistant says `metube` stopped running.** An
  update has to replace `metube-mcp.exe`, and Windows cannot replace a
  program while it runs, so the installer closes it. Quit the assistant
  fully (from the tray) and open it again.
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
- **The assistant says MeTube Ember is not open.** Preparing, copying a clip
  and pointing need Ember running. Open it; a request to prepare waits ten
  minutes. A clip already prepared can be looked at while Ember is closed.
- **"These clips" finds nothing.** Select the clips in Ember's library, or
  play one, with Ember open. A selected clip outside the link scope, or a
  private one, is not passed on.
- **The assistant fetches a clip from the internet instead of asking for its
  file.** Allow preparing clips, or make the clip available offline in Ember
  yourself, and ask it to use `metube_get_local_file`.
- **The assistant says MeTube has not shared a library yet.** Turn on
  **Allow reading** in Ember and choose at least one folder or tag.
- **The assistant's settings file is damaged.** Ember will not write into a
  file it cannot read, so nothing in it is lost. Fix or remove the file, then
  link again.
