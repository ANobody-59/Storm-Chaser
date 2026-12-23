# Changelog

## Unreleased (1.1)

- Tornadoes are dangerous on foot: near the funnel you're pushed over, and in its core
  it grabs you and throws you far out of its side, like the people and cars it flings.
  One throw at a time (45 s, and you must get clear of the funnel first). The landing
  can hurt or kill you.
- Tornado funnel reads as one column up close (smoke no longer drawn in rings).
- Aftermath: stranded people only on the storm's path, at a main road's edge; custom
  map icons for stranded people and supply drops; shorter notices.

- Career mode (Chaser HQ > SETTINGS, phone, VISE Menu): contracts and the chaser rank
  only count while it's on, and storms only come on their own (no starting, photo
  spawns, freezing or picking the next storm's type). Off is free play.

- Aftermath jobs (`storm_aftermath.luau`): when a storm ends, 2-4 jobs appear near
  its path. Drive a stranded person to the nearest shelter, or stop your chase
  vehicle at a supply drop for 10 s. Paid on finish; a goodwill viewer bump while
  you're live. Listed on a new AFTERMATH page in the Chaser HQ phone app (pick one
  to set a waypoint). Jobs end when the next storm starts or after 10 minutes.
- Chaser HQ phone app (`storm_phone.luau`): the phone tile now opens an app drawn
  on Jason or Lucia's real 3D phone screen (LIVE, STORM and SETTINGS pages). It uses
  the game's own drawing, so it also shows with frame generation on. Footage and
  Garage still open the full panel (F6). Method credited to phone-kit, vise-trailer
  and Palmshift (see CONTRIBUTORS.md).
- Weazel News contracts and chaser rank (`storm_contracts.luau`): up to 3 jobs at a
  time ("film a tornado within 300 m", "reach 15K viewers", ...), taken one at a time
  from the phone app's new CONTRACTS page. Jobs pay cash and reputation; reputation
  raises your rank from Rookie to Legend for better-paying jobs and a small viewer bonus.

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
