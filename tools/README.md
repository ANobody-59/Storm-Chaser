# Asset tools

The Python scripts that made the mod's generated assets. You don't need them
to play or change the mod; they're here so the assets can be rebuilt or
tweaked. Run them from the repo root.

| Script | Makes | Needs |
| --- | --- | --- |
| `gen_siren.py scripts/storm_chaser_assets` | `siren_wail.wav`, `siren_wail_far.wav` (plus a spectrogram preview) | numpy, scipy, matplotlib |
| `draw_icon.py <out.png> [size]` | the storm map icon | cairocffi |
| `draw_radar_icon.py <out.png> <size>` | the radar icon | cairocffi |
| `draw_ui.py` | overlay pieces in `scripts/storm_chaser_assets/` (card, bars, badge, toast, live) | cairocffi |
| `chat/gen_storm_chat.py` | `scripts/lib/storm_chat.luau` | Python only |
| `chat/gen_tornado_chat.py` | `scripts/lib/storm_chat_tornado.luau` | Python only |

The chat generators use a fixed random seed, so they write the same lines each
time. Edit the word lists in them to change what chat says.
