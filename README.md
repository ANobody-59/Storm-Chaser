# Storm Chaser

> **THIS MOD IS 100% VIBECODED.** Every line of code and every asset made for it was written
> by AI (Claude and its subagents), directed and play-tested by A Nobody.
> (The Barlow fonts are by The Barlow Project Authors.)

A storm-chasing mod for GTA VI single player, built on
[VISE](https://github.com/letilav0/VISE). Hurricanes and (experimental)
tornadoes form near you and drift across Leonida. Chase them, film them on your
phone, stream them live to a chat that reacts to what you're seeing, and sell the
footage for real in-game cash.

**[Download the latest release](../../releases/latest)** · **[VirusTotal scans](#is-it-safe)** · **[Changelog](CHANGELOG.md)** · **[Report a bug or suggest an idea](../../issues/new/choose)**

## Features

- **Storms from Tropical Storm to Category 5**, each with five zones (storm
  edge, outer bands, rain bands, core, eye wall). The weather follows how close
  you are: clouds, then rain, thunder and lightning, then hurricane conditions.
- **EF2 and EF4 tornadoes** `[EXPERIMENTAL]`: a particle funnel that lifts and
  throws cars and people, and you too if you walk into its core.
- **Career mode:** Weazel News contracts and a chaser rank from Rookie to Legend.
  Storms only come on their own while it's on, so ranks are earned. Turn it off
  for free play.
- **Aftermath runs:** after a storm, rescue stranded people along its path and
  hand out supplies for cash.
- **Film and stream:** pull out the phone camera to film. A Snapmatic-style LIVE
  overlay shows viewers, tips and a chat that reacts to the storm. The closer
  and wilder the shot, the more it's worth, and lightning caught on camera is
  the money shot.
- **Get paid:** footage sells for real game cash. Keep clips in your footage
  library and sell them later, but they lose value over time.
- **Chaser HQ on your phone:** the Chaser HQ tile opens a folder of five apps
  drawn on your character's real phone screen: go live, storm controls,
  contracts, aftermath jobs and settings (how often storms form, how often
  they're tornadoes, career mode, language). F6 opens the full panel for selling
  footage and buying chase vehicles.
- **Seven chase vehicles**, from a free Burrito van to an armored Brute Riot
  (black or olive). A driver brings yours from down the road.
- **Chaser gear:** one button in Chaser HQ's LIVE tab puts on a storm-chasing outfit
  (windbreaker, cap, cargos, boots) for Jason or Lucia, and gives your own
  clothes back.
- **Filming pose:** your character holds the phone up as if filming, without the
  phone camera, so the game's photo mode can open for screenshots. Turn it on
  and pick a pose style (arm out, held up high, snap photo, kneeling) in the
  VISE Menu page; walk off to stop.
- **VISE Menu page:** F4 › Extensions & Custom Menus › Storm Chaser has the
  storm, stream, vehicle, gear and pose buttons and all the settings.
- **Languages:** English, Español, Português (BR), Français, Deutsch, Italiano,
  Polski and Türkçe. Pick one in Chaser HQ › SETTINGS › Language or on the VISE
  Menu page; it changes Chaser HQ, the LIVE overlay, alerts, the van radar and
  the VISE Menu page at once. In the HUD and Chaser HQ, Polish and Turkish
  letters outside Latin-1 (ą, ł, ğ, ş...) show without their accents for now.
- **Van radar station:** three monitors with live radar, wind, pressure and
  the storm's track.
- **The storm fights back:** wind that slows you and shoves your car, gusts that
  knock you down, lightning strikes, flying debris.
- **The city reacts:** storm sirens near the eye and along the forecast path,
  people who run, cower or get knocked over, and drivers who floor it or swerve.
- **Twitch chat (optional, UNTESTED):** your real Twitch chat in the LIVE overlay. It's
  read-only, with no login. A built-in filter stars out swearing and hides
  slurs, and Twitch moderation (deletes, timeouts, bans, clears) carries over
  to the overlay. See [docs/TWITCH.md](docs/TWITCH.md).

## Requirements

- GTA VI build **1.0.2.1**
- **VISE 0.9.1** with Luau scripting (`vise-luau.asi`)
- In `vise.ini`, set **`frame_gen_compat = off`**. Without it the mod's
  overlays don't draw. This turns frame generation off.

## Install

1. Download the latest release and unzip it.
2. Copy everything in its `scripts` folder into your VISE `scripts` folder.
   Keep the `lib` and `storm_chaser_assets` folders as they are.
3. **Optional, for Twitch chat (untested):** copy both files from the
   download's `plugins` folder into your VISE `plugins` folder: the plugin
   (`storm_twitch.asi`) and its settings file (`storm_twitch.ini`). Then open
   the settings file and type your channel name. See [docs/TWITCH.md](docs/TWITCH.md).
4. Start the game.

## Controls

| Key | What it does |
| --- | --- |
| F9 | Start a storm now, or call off the current one (your footage is sold) |
| F8 | Call your chase vehicle |
| F6 | Chaser HQ (also a tile on your phone) |
| F7 | Show or hide the van radar |
| F4 | VISE Menu › Extensions & Custom Menus › Storm Chaser |

In Chaser HQ, use the D-pad on foot. In a vehicle, use the left stick to move,
D-pad right to select and Circle (B) to go back.

## Uninstall

Delete these from your VISE folder:

- `scripts\storm_chaser.luau`, `storm_danger.luau`, `storm_debris.luau`,
  `storm_delivery.luau`, `storm_panic.luau`, `storm_radar.luau`,
  `storm_sirens.luau`, `storm_gear.luau`, `storm_menu.luau`, `storm_pose.luau`,
  `storm_phone.luau`, `storm_contracts.luau`, `storm_aftermath.luau`
- `scripts\storm_chaser_icon.png`, `scripts\storm_chaser_app_icon.png`,
  `scripts\storm_aftermath_stranded.png` and `scripts\storm_aftermath_supplies.png`
- `scripts\storm_chaser_assets\` (the whole folder)
- `scripts\lib\storm_chat.luau`, `storm_chat_tornado.luau`, `storm_twitch.luau`,
  `storm_filter.luau`, `storm_perf.luau`, and every `storm_lang*.luau` and
  `storm_chat_*.luau` file
- `scripts\.data\storm_chaser.json` (your saved settings and footage)
- If you installed Twitch chat: `plugins\storm_twitch.asi` and
  `plugins\storm_twitch.ini`

You can set `frame_gen_compat` in `vise.ini` back to what it was.

## Known limits

- **Frame generation must be off.** The mod's screens are drawn by VISE's
  overlay, which doesn't work with DLSS/FSR frame generation, so set
  `frame_gen_compat = off` in `vise.ini`. A frame-gen-friendly UI is planned.
- The phone camera doesn't work in vehicles; the game blocks it. Use the
  chase vehicle's roof dashcam instead (it pays half rate).
- **Tornadoes are experimental.** The funnel is built from smoke effects, so it
  looks dark and still pulses a little. The game can stutter briefly near it.
- **Twitch chat is untested** with a live stream (the chat feed, the filter
  and moderation carry-over).
- Tornadoes only pick up parked cars where pedestrians are nearby.
- The Twitch plugin isn't code-signed, so Windows or an antivirus may warn
  about it. It's optional; see [Is it safe?](#is-it-safe).

## Is it safe?

- The mod itself is plain-text Luau scripts plus images, sounds and fonts.
  You can read every line in `scripts/`.
- The only program file is the optional Twitch plugin, `storm_twitch.asi`.
  It's built from the source in `twitch-plugin/` by GitHub Actions, not on
  anyone's PC, and every release is scanned on **VirusTotal**. The scan links
  and SHA-256 hashes are in each [release's notes](../../releases).
- It isn't code-signed, so some antivirus programs may flag it just for being
  an unsigned DLL that opens a network connection. If you'd rather not run it,
  skip it: the rest of the mod works without it.

## Privacy

The Lua scripts make no network connections. The optional Twitch plugin
connects only to Twitch's public chat server, for the channel you set, with an
anonymous read-only login. It sends nothing about you or your game. See
[docs/TWITCH.md](docs/TWITCH.md#privacy).

## For developers

| Folder | What's there |
| --- | --- |
| `scripts/` | The mod: Luau scripts, chat lines, images, sounds, fonts |
| `twitch-plugin/` | C++ source of the Twitch plugin (CMake, MSVC) |
| `plugins/` | The plugin's settings file |
| `tools/` | Python scripts that generated the sounds, icons and chat lines |

Every push is checked by GitHub Actions: every script must compile with the
Luau compiler and pass VISE's native checker, and the plugin must build.
Pushing a `v*` tag builds a release zip (see `.github/workflows/build.yml`).

## Ideas and bug reports

- **Bug or idea:** open an [issue](../../issues/new/choose). There's a short
  form for each. For bugs, attach `vise.log` from your VISE folder.
- **Questions and chat:** use [Discussions](../../discussions).

## Credits and licence

- **A Nobody**: creator, designer and tester.
- **Claude** (Anthropic's AI) and the Claude subagents it ran wrote the code
  and assets under A Nobody's direction. See [CONTRIBUTORS.md](CONTRIBUTORS.md).
- Code and assets: MIT licence, see [LICENSE](LICENSE).
- Barlow fonts by The Barlow Project Authors, SIL Open Font License, see
  `scripts/storm_chaser_assets/OFL-Barlow.txt`.
- Built on [VISE](https://github.com/letilav0/VISE) (MIT).

Storm Chaser is a fan-made mod. It isn't affiliated with or endorsed by
Rockstar Games or Take-Two Interactive. Grand Theft Auto is their trademark.
