# Twitch chat for Storm Chaser (optional)

> **UNTESTED:** this hasn't been tried with a live Twitch stream yet. If you stream, please try it and report how it goes.

A small VISE plugin, `storm_twitch.asi`, that shows your real Twitch chat inside
Storm Chaser's Snapmatic LIVE chat overlay.

- **Read-only.** It logs in anonymously, the same way a logged-out viewer
  watches chat. No password, token or OAuth key, and it can't post anything.
- **Only talks to Twitch.** It connects to `irc.chat.twitch.tv` for the one
  channel you type into the settings file, and nowhere else.
- **Off until you set it up.** With no channel set, it makes no connection.

Each release is scanned on VirusTotal; the links are in the [release notes](../../../releases).

## Files

| File | Goes in | What it does |
| --- | --- | --- |
| `storm_twitch.asi` | `plugins\` | The plugin. Connects to Twitch chat in the background and passes messages to the mod. |
| `storm_twitch.ini` | `plugins\` | Where you put your channel name. |

(`scripts\lib\storm_twitch.luau`, the piece the mod uses to read the messages, comes with the main mod.)

## Install

1. Install the Storm Chaser mod first, and find your VISE folder: the one that
   holds `vise_core.dll`, `vise.ini`, a `plugins` folder (with
   `vise-luau.asi`) and a `scripts` folder.
2. Copy `storm_twitch.asi` and `storm_twitch.ini` into `plugins\`.
3. Open `plugins\storm_twitch.ini` in Notepad and set your channel (the part
   after `twitch.tv/`):
   ```ini
   [twitch]
   channel = yourchannelname
   enabled = true
   ```
4. Start the game. In Storm Chaser's Chaser HQ, **Settings > Twitch chat**
   turns the chat feed on or off.

## Uninstall

Delete these two files:

- `plugins\storm_twitch.asi`
- `plugins\storm_twitch.ini`

Nothing else on your PC is changed. To switch it off without uninstalling,
set `enabled = false` in the ini.

## Checking that it works

Open `vise.log` in the VISE folder and look for lines starting with
`storm_twitch:`:

```
storm_twitch: loaded; reading Twitch chat for #yourchannel (read-only, anonymous)
storm_twitch: connected as justinfan12345 (read-only); joining #yourchannel
storm_twitch: joined #yourchannel; chat is live in game
```

| Log line | What it means |
| --- | --- |
| `no storm_twitch.ini in ...; wrote a template` | The ini wasn't in `plugins`. Set the channel in the file it made and restart. |
| `storm_twitch.ini has no valid channel` | The channel is still `yourchannelname`, or has characters Twitch doesn't allow. |
| `enabled = false in storm_twitch.ini` | The plugin is switched off in the ini. |
| `disconnected: could not look up irc.chat.twitch.tv` | No internet, or a firewall is blocking the game. It retries by itself. |
| `no reply to JOIN #name after 15 s` | Check the spelling of the channel. |

Set `log_chat = true` in the ini to copy every chat line into `vise.log`.

## Privacy

The plugin connects only to Twitch's public chat server
(`irc.chat.twitch.tv`, port 6667) for the channel you set, using an anonymous
read-only login. It sends no personal information, no game data and no
telemetry anywhere, and it makes no connection at all until you set a channel.
Twitch's own [privacy notice](https://www.twitch.tv/p/legal/privacy-notice/)
covers its chat service.

## Limits

- Read-only: the mod can't post to chat.
- The plugin reads chat over a plain (non-TLS) connection. Nothing secret is
  sent, but the chat text itself isn't encrypted on the way in.

## Moderation and the chat filter

- **Moderation carries over.** When a moderator deletes a message, times
  someone out, bans them or clears chat on Twitch, those lines disappear from
  the game's overlay too, including lines already on screen.
- **Chat filter**, on by default. In Chaser HQ, **Settings > Twitch chat
  filter** cycles between:
  - **Strict** (default): swear words are starred out (`f***`), and any message
    with a slur is hidden. Offensive usernames show as "viewer".
  - **Slurs only**: only messages with slurs are hidden.
  - **Off**: chat is shown exactly as typed.
- The filter also catches common tricks like `f.u.c.k`, `fuuuck` and `5h1t`.
  No word filter is perfect, so for a public stream also turn on Twitch's own
  **AutoMod** for your channel. Messages AutoMod holds never reach the game.

## Building from source

The source is in `twitch-plugin/`. Official releases are built by GitHub
Actions and scanned on VirusTotal. To build it yourself on Windows with
Visual Studio 2022 and CMake, from the repo root:

```
git clone https://github.com/letilav0/VISE --branch v0.9.1 --depth 1 vise
cmake -S twitch-plugin -B build -G "Visual Studio 17 2022" -A x64 -DVISE_SDK_INCLUDE_DIR=vise/sdk/include
cmake --build build --config Release
```

The plugin is written to `build\out\Release\storm_twitch.asi`.
