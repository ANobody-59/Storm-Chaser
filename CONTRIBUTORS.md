# Contributors

**THIS MOD IS 100% VIBECODED.** A Nobody directed and tested it; AI wrote it.

## A Nobody

Creator of Storm Chaser. Came up with the mod, directed every feature, and
tested every build in game, crashes included.

## Claude (Anthropic)

The AI model that wrote most of the code and assets, working with A Nobody in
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

Claude and its subagents are AI tools. They hold no copyright in this work.
