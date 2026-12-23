# Weazel News contracts + chaser rank

## What it does
Weazel News offers up to 3 short jobs at a time. You take one at a time from the
Chaser HQ phone app. Finishing a job pays cash into your wallet and gives reputation.
Reputation raises your chaser rank: Rookie, Spotter (150), Chaser (400),
Storm Veteran (900), Legend (1800). A higher rank gets harder jobs that pay more
(x1.0 up to x2.5) and a small Snapmatic viewer bonus (+0% up to +25%).

## The jobs
- Tornado within 300 m: film a tornado from close by (closer at higher ranks).
- Live in the eye: stream live inside the EYE WALL zone for N seconds.
- Reach N viewers: have that many viewers watching live (best count counts).
- Cat 4+ up close: film a Category 4 or 5 hurricane from the core.
- Chase vehicle: film from a chase vehicle while in the core.
- Wind hold: film N seconds nonstop while wind is above X m/s. A break resets it.

Tornado jobs are not offered when Tornadoes is OFF; hurricane jobs not when it is ONLY.

## Rules
- Offers are replaced when a storm ends and when a new in-game day starts (no storm running).
- An accepted job carries over: it has 2 storms (3 for tornado and Cat 4+ jobs).
  Each storm that ends uses one up. At 0 it expires, with no penalty.
  Nonstop (wind hold) progress resets each storm.
- Abandon from the phone: no penalty, the job is gone.
- Pay that can't reach the wallet yet is kept and retried every few seconds.

## How to play
Open the phone, Chaser HQ, page right to CONTRACTS. The card shows your rank, the
active job, its progress bar and what it pays. Rows: Abandon contract (with %),
then the offers with their pay. Press A on an offer to take it. Notices pop up on
accept, done, rank up, expire and new offers.

## Files changed
- scripts/storm_contracts.luau (new): offers, progress, rank, pay, saving.
- scripts/storm_chaser.luau: `storm_opts.viewer_bonus` (no new locals), applied to the
  viewer target; new "storm_chaser:cmd" branches `contract_bonus` and `contract_toast`.
- scripts/storm_phone.luau: CONTRACTS page (4th tab), its card, rows and progress bar.
- scripts/lib/storm_lang_*.luau: 40 new strings, in all 8 languages.
- CHANGELOG.md, README.md (uninstall list), CONTRIBUTORS.md.

## Needs in-game testing
- The CONTRACTS tab fits next to the other three; long job names shrink but stay readable.
- Cash lands in the wallet (VISE::_ADD_CASH) and the HUD money updates.
- Toasts show while the phone is open.
- CLOCK::GET_CLOCK_HOURS wraps at midnight so daily offers refresh.
- Save and reload keeps rank, reputation, active job and offers.

## Known risks
- If storm_chaser.luau reloads, the viewer bonus is 0 until the next resend (every 15 s).
- Abandoning several jobs can leave no offers until the next storm or day.
- Saves are throttled (one key at a time, batches 5 s apart); a crash may lose ~10 s of progress.
- Tested only with a mock harness outside the game (accept, abandon, viewers job,
  rank up, carry-over, expiry, daily refresh).

## Career mode

Contracts and the chaser rank only count with **Career mode** on (Chaser HQ > SETTINGS,
the phone's SETTINGS page, or the VISE Menu page). While it's on:

- Storms only come on their own, on the "Time between storms" timer, even if
  "Storms form on their own" is off.
- Starting a storm or tornado (F9, Chaser HQ, the phone, the VISE Menu), photo spawns,
  freezing a storm and picking the next storm's type are all refused, with a notice.
- Calling off a storm still works (the next one comes after the usual wait).

With it off, the mod is free play: spawn anything, and contracts are paused (offers stay,
progress and the rank's viewer bonus stop until it's turned back on).

Files: `storm_chaser.luau` (the setting, saved as `career_mode`; one spawn gate in the
tick; command gate; `toggle_career`), `storm_contracts.luau`, `storm_phone.luau`,
`storm_menu.luau`, 16 new phrases in all 8 languages.
