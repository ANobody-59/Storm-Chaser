# Contributors

**THIS MOD IS 100% VIBECODED.** A Nobody directed and tested it; AI wrote it.

## A Nobody

Creator of Storm Chaser. Came up with the mod, directed every feature, and
tested every build in game, crashes included.

## Claude (Anthropic)

The AI model that wrote all of the code and assets, working with A Nobody in
one long conversation: the storm system, filming and the LIVE overlay, the
footage library and payouts, Chaser HQ and the menus, the garage, wind and
debris, the van radar, the tornadoes, the pushing fixes, the round app icon,
the release setup and this repository.

## Claude subagents

Separate Claude instances that Claude started for one job each, at A Nobody's
request. Their work was checked and installed by the main Claude session.

| Subagent | What it did |
| --- | --- |
| Twitch chat bridge | Wrote the `storm_twitch.asi` plugin (C++) and `lib/storm_twitch.luau` |
| Vehicle delivery | Wrote `storm_delivery.luau`: a driver brings your chase vehicle from down the road |
| Storm sirens | Wrote `storm_sirens.luau` and the first siren sound |
| NPC panic | Wrote `storm_panic.luau`: people and drivers react near the eye |
| Code reviewer | Reviewed the release build and found two crashes and several bugs, all fixed |
| Driver fix | Changed `storm_panic.luau` so drivers stay in their cars |
| Chat filter | Wrote `lib/storm_filter.luau`: stars out swearing and hides slurs in real Twitch chat |
| Funnel smoothing | Made the tornado funnel glide instead of jumping between storm updates |
| Funnel de-sync | Staggered and drifted the funnel's smoke emitters to cut the pulsing |
| Knockdown fix | Stopped the player being thrown up into the air over and over in the eye wall |
| Delivery fix | Found the invisible delivery driver and the T-pose, and made hand-over safe |
| Airport avoidance | Made storms steer around Leonida's airports like they do water |
| Performance | Found the save-file hitches and spread heavy work over frames; added the timing log |
| Frame-gen research | Worked out why overlays vanish with frame generation and how to fix it later |
| Tornado mod research | Studied how another tornado mod finds parked cars (for ideas, no code copied) |
| Vehicle marker | Gave the chase vehicle the game's personal-vehicle map icon |
| Game marker hunt | Tried to hide the game's own second marker on the chase van |
| Ownership test | Tested not marking the chase van as owned (rolled back, kept for reference) |
| Chaser gear | Wrote `storm_gear.luau`: the storm-chasing outfit for Jason and Lucia |
| Filming pose | Wrote `storm_pose.luau`: phone-filming poses for photo-mode screenshots |
| VISE menu page | Wrote `storm_menu.luau`: the Storm Chaser page in F4 › Extensions & Custom Menus |
| Screenshot edit | Edited a promo screenshot's chat line to match the mod's look |
| Mod page translations | Translated the mod page text and screenshot captions into 11 languages |
| Language setting | Built the in-game language setting for menus, overlay, alerts and radar |
| Spanish and Portuguese chat | Wrote the Spanish and Brazilian Portuguese viewer chat |
| French and Italian chat | Wrote the French and Italian viewer chat |
| German, Polish and Turkish chat | Wrote the German, Polish and Turkish viewer chat |
| Weazel News contracts + chaser rank | Wrote `storm_contracts.luau`: Weazel News jobs, rank tiers and the phone's CONTRACTS page |
| Aftermath jobs | Wrote `storm_aftermath.luau`: stranded-person rides and supply drops after each storm |
| Storm probes | Built Twister-style storm probes (kept on a branch, not in this release) |
| Tornado funnel fix | Found the funnel's hollow cone and filled it in |
| Tornado funnel fix, second pass | Spread the smoke toward the middle and filled in the wall cloud |
| Tornado funnel fix, third pass | Found the smoke rings that looked like two tornadoes and replaced them |

## Thanks

The Chaser HQ phone app draws on the handset's own screen the way
[phone-kit](https://github.com/dazacode/phone-kit) by dazacode (MIT or Apache-2.0) does it.
The method was worked out by vise-trailer (bagelshootingvertigo) and Palmshift (Piixell).
`storm_phone.luau` is new code written for this mod; no phone-kit code is copied.

Claude and its subagents are AI tools. They hold no copyright in this work.
