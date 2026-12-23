# Changelog

## 1.1.0 (2026-12-22)

- **Chaser HQ on your real phone** (`storm_phone.luau`): the Chaser HQ tile opens a
  folder of five apps (LIVE, STORM, CONTRACTS, AFTERMATH, SETTINGS) drawn on Jason
  or Lucia's actual 3D phone screen with the game's own drawing, so it should also
  show with frame generation on (not tested yet). Controller or keyboard (arrows, Enter, Backspace).
  Footage and Garage still open the full panel (F6). Method credited to phone-kit,
  vise-trailer and Palmshift (see CONTRIBUTORS.md).
- **Career mode** (SETTINGS, phone or VISE Menu): Weazel News contracts (film a
  tornado up close, go live in the eye wall, reach a viewer count...) pay cash and
  reputation; rank up from Rookie to Legend for better pay and bigger audiences.
  While it's on, storms only come on their own (no starting, photo spawns, freezing
  or picking the next storm's type). Off is free play, with contracts paused.
- **Aftermath runs** (`storm_aftermath.luau`): when a storm ends, jobs appear along
  its path. Drive a stranded person from the roadside to a shelter, or park your
  chase vehicle at a supply drop for 10 s. Custom map icons; a goodwill viewer bump
  while you're live. No jobs in prisons, airports, military sites, refineries or
  water.
- **Tornadoes are dangerous on foot:** near the funnel you're pushed over, and in its
  core it grabs you and throws you far out of its side. One throw at a time (45 s,
  and you must get clear of the funnel first). The landing can hurt or kill you.
- **Tornado funnel** reads as one column up close (its smoke was drawn in rings,
  which looked like two tornadoes side by side).

### Known issues

- The chase van can still show two map icons.
- Twitch chat is still untested with a real stream.

## 1.0.0 (2026-12-22)

First public release.

- Storms from Tropical Storm to Category 5, with five zones and matching weather.
- EF2 and EF4 tornadoes, marked `[EXPERIMENTAL]`.
- Phone filming, Snapmatic-style LIVE overlay with viewers, tips and storm chat
  (separate chat lines for tornadoes).
- Footage library; footage sells for real game cash.
- Chaser HQ panel (F6 or phone tile): live, footage, garage and settings tabs;
  works on foot and in vehicles.
- Seven chase vehicles, paid from wallet then bank; Brute Riot in black or
  olive. Vehicles are delivered by a driver from down the road.
- Van radar station (F7).
- Wind, gusts, knockdowns, lightning strikes and debris.
- Storm sirens at the eye and along the forecast path.
- People and traffic panic near the eye.
- Storms steer away from open water.
- Optional Twitch chat plugin (read-only, anonymous), with a chat filter
  (strict / slurs only / off) and Twitch moderation carried over to the overlay.
  Untested with a live stream.
- Chase vehicle marked on the map with the game's personal-vehicle car icon.
- Chaser gear: a storm-chasing outfit for Jason and Lucia, toggled in Chaser HQ.
- Settings for the time between automatic storms (5, 15, 30, 45 min; 1, 2, 5,
  10 hours) and
  how often storms are tornadoes (off / sometimes / often / only).
- Storm Chaser page in VISE Menu (F4 › Extensions & Custom Menus).
- Filming pose for photo-mode screenshots, with four pose styles (VISE Menu page).
- Photo tools (VISE Menu page): a still hurricane or tornado that forms close by
  and stays put, and a "freeze the storm in place" switch.
- Language setting (Chaser HQ › SETTINGS, VISE Menu page): English, Spanish,
  Brazilian Portuguese, French, German, Italian, Polish and Turkish.

### Known issues

- Frame generation must be off (`frame_gen_compat = off` in `vise.ini`).
- The phone camera doesn't work in vehicles (the game blocks it).
- Tornadoes are experimental; the funnel still pulses a little.
- Twitch chat is untested with a live stream.
- The chase van shows two map icons (ours, labelled "Chase vehicle", and the
  game's own).
