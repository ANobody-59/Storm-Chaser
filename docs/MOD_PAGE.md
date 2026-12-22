# Storm Chaser: mod page text

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

**Translations and captions.** The same page, with the same layout, in other
languages (same placeholders to replace): `MOD_PAGE.es.md` (Spanish),
`MOD_PAGE.pt-BR.md` (Brazilian Portuguese), `MOD_PAGE.fr.md` (French),
`MOD_PAGE.de.md` (German), `MOD_PAGE.it.md` (Italian), `MOD_PAGE.ru.md`
(Russian), `MOD_PAGE.zh-CN.md` (Simplified Chinese), `MOD_PAGE.ja.md`
(Japanese), `MOD_PAGE.ko.md` (Korean), `MOD_PAGE.pl.md` (Polish),
`MOD_PAGE.tr.md` (Turkish). Screenshot captions in all of these languages are
in `SCREENSHOT_CAPTIONS.md`. If you change this English page, update the
translations too.

---

**Ideas and bug reports:** https://github.com/ANobody-59/Storm-Chaser/issues (comments here are read too)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** Every line of code and every asset made for it
was written by AI (Claude and its subagents), directed and play-tested by
A Nobody.

Chase hurricanes and experimental tornadoes across Leonida, film them on your
phone, stream to a live chat that reacts to what you're seeing, and sell the
footage for real in-game cash.

**Features**
- Storms from Tropical Storm to Category 5, each with five zones and matching weather
- EF2 and EF4 tornadoes [EXPERIMENTAL]
- Phone filming with a Snapmatic-style LIVE overlay, viewers, tips and storm chat
- Footage library; footage sells for real game cash
- Chaser HQ panel (F6): go live, sell footage, buy chase vehicles, settings
- Storm Chaser page in the VISE Menu (F4 > Extensions & Custom Menus): storms, stream, vehicle and settings
- Filming pose for photo-mode screenshots (in the VISE Menu page)
- Seven chase vehicles, delivered by a driver from down the road (F8)
- Van radar station (F7)
- Wind, gusts, knockdowns, lightning and flying debris
- Storm sirens near the eye and along the forecast path
- People and traffic panic near the eye
- Optional, UNTESTED: your real Twitch chat in the overlay, with a chat filter and Twitch moderation carried over (not yet tried with a live stream)

**Requirements**
- GTA VI build 1.0.2.1
- VISE 0.9.1 with Luau scripting
- In `vise.ini`, set `frame_gen_compat = off` (turns frame generation off; the overlays need it)

**Known limits**
- Frame generation must be off (`frame_gen_compat = off`); a frame-gen-friendly UI is planned
- The phone camera doesn't work in vehicles (the game blocks it); the chase vehicle's dashcam films instead
- Tornadoes are experimental: the funnel looks dark and still pulses a little
- Twitch chat hasn't been tested with a live stream yet

**Install:** copy the `scripts` folder into your VISE folder. For Twitch chat, also copy both files from the download's `plugins` folder into your VISE `plugins` folder: the plugin (`storm_twitch.asi`) and its settings file (`storm_twitch.ini`), then type your channel name in the settings file.

**Is it safe?**
- The mod is plain-text Luau scripts plus images, sounds and fonts.
- The only program file is the optional Twitch plugin, built from public source by GitHub Actions.
- VirusTotal, Twitch plugin: VIRUSTOTAL-LINK
- VirusTotal, whole download: VIRUSTOTAL-LINK
- The plugin isn't code-signed, so some antivirus programs may flag it. It's optional; skip it if you'd rather.

**Source code and docs:** https://github.com/ANobody-59/Storm-Chaser

**Bugs and ideas:** https://github.com/ANobody-59/Storm-Chaser/issues (for bugs, attach `vise.log` from your VISE folder)

**Credits:** A Nobody (creator). Code by Claude (Anthropic) and its subagents. Barlow fonts by The Barlow Project Authors (SIL Open Font License). Built on VISE.

Storm Chaser is a fan-made mod, not affiliated with or endorsed by Rockstar Games or Take-Two Interactive.
