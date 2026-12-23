# Idea: Aftermath runs between storms

## What it does
While a storm is out, `storm_aftermath.luau` samples its path every 3 s from
`storm_chaser:state`. When the storm ends, it puts 2-4 jobs near points on that path,
250-1600 m from you (far points are pulled closer). Each job has a map marker.

- **Stranded**: a person (a copy of a civilian model near you) waits at the roadside.
  Pull up in any vehicle with a free seat; they get in. A shelter marker and waypoint
  appear. Stop within 30 m of the shelter; they get out and walk off. Paid on drop-off.
- **Supplies**: drive your chase vehicle to the marker and stay stopped (within 14 m,
  under 1.5 m/s) for 10 s. Paid on finish.

Pay grows with distance and the storm's category. If you're live on Snapmatic, a
finished job adds a goodwill bump in viewers and a chat line.

Jobs end when the next storm starts, or after 10 minutes if not under way.

## How to play
Let a storm end (or end it from the phone). Open Chaser HQ on the phone, go to the
AFTERMATH page (right of SETTINGS), pick a job to set a waypoint.

## Files changed
- `scripts/storm_aftermath.luau` (new)
- `scripts/storm_phone.luau`: AFTERMATH page (4th tab) with one row per job.
- `scripts/storm_chaser.luau`: `goodwill` branch in the `storm_chaser:cmd` listener.
- `scripts/lib/storm_lang_*.luau`: 24 new strings in all 8 languages.
- `CHANGELOG.md`, `README.md`, `CONTRIBUTORS.md`, this file.

## Needs in-game testing
- The ped appears at the spot (`VISE::_CREATE_PED` + `GET_CLOSEST_PED` find), stands
  still, and is visible.
- `TASK_ENTER_VEHICLE` (seat 0..n, timeout 12000) gets them into the player's vehicle.
  After 16 s the ped is put in the seat directly if you're stopped next to them.
- `TASK_LEAVE_VEHICLE` at the shelter, then they walk off and are deleted later.
- Road snapping of job spots and shelters (`GET_CLOSEST_VEHICLE_NODE_WITH_HEADING`)
  once you are within 450 m.
- Coordinate waypoint (`HUD::_SET_NEW_WAYPOINT_AT_COORD`) from the phone row.
- Markers are removed when jobs end, on storm start and on script unload.
- The 4-tab header fits on the phone (tab names are squeezed by max_width).

## Known risks
- Shelters are 8 fixed landmark points from VISE's leonida_tour example (no hospital
  list exists). Some jobs can be several km from the nearest one; pay scales with it.
- No civilian near you means no model to copy: the ped spawn retries every 3 s.
- Ped model match uses the same model as an ambient ped; a stranger of the same model
  standing at the spot could be picked (the ped there before the spawn is skipped).
- Pay goes straight to the wallet; it is not added to the mod's career "earned" total.
- The goodwill bump fades back toward the normal viewer target over time.
