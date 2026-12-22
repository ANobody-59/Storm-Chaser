--!strict
-- STORM SIRENS for the Storm Chaser mod (GTA VI 1.0.2.1, VISE 0.9.1)
--
-- Outdoor civil-defence sirens where the storm is and where it's heading.
-- Siren "towers" stand at fixed spots:
--
--   * Eye towers: one or two right around the eye (tornado: the funnel area).
--   * Track towers: ahead of the storm on its forecast path (centre + drift x
--     30 s / 60 s / 90 s for tornadoes, longer for slow hurricanes), spread a
--     little sideways: "warning the towns in its path". None behind the storm
--     or off to the sides. With no drift, only the eye towers sound.
--
-- Each tower plays one long wail (~30 s: slow wind-up, sustain while the horn
-- rotates past twice, slow wind-down), then a short random pause, out of step
-- with the others. As the storm moves, the worst-placed silent tower is moved
-- to its new spot (one at a time, never mid-wail). You only hear towers within
-- `far` metres, so you hear them near the eye or near the forecast path.
--
-- Sounds stop at once when the game is paused (script ticks stop but the HUD
-- callback still runs), when the screen fades out, and when the player dies;
-- they start again, staggered, afterwards.
--
-- Follows "storm_chaser:state" from storm_chaser.luau. Sound files (made for
-- this mod): storm_chaser_assets/siren_wail.wav (close) and
-- storm_chaser_assets/siren_wail_far.wav (distant: duller, more echo).
-- Natives are pcall'd; failures are logged once with "storm_sirens: ".

local CONFIG = {
    enabled = true,
    volume = 1.0,              -- master volume (multiplies the per-storm volumes below)
    tornado_sirens = true,     -- sirens for EF2 / EF4 tornadoes
    hurricane_sirens = true,   -- sirens for tropical storms and hurricanes

    tornado_eye_towers = 2,    -- towers around the funnel
    tornado_track = { 30, 60, 90 },     -- track towers this many seconds ahead of the funnel
    hurricane_eye_towers = 1,
    hurricane_track = { 90, 180 },      -- hurricanes drift slowly: look further ahead
    tornado_eye_max = 300,     -- tornado eye towers stand within this many m of the funnel
    eye_spread = 1.5,          -- eye towers stand within eye_radius x this of the centre
    track_side = 150,          -- track towers spread up to this many m sideways of the path
    track_min_ahead = 250,     -- a track tower is at least this many m ahead of the centre
    min_drift = 0.5,           -- m/s; slower than this the storm "isn't going anywhere"
    tornado_volume = 2.6,      -- play_at volume (1 = file level, at most 4)
    hurricane_volume = 2.0,
    max_voices = 4,            -- at most this many wails at once (VISE has 32 voices for all scripts)

    near = 40,                 -- full volume within this many metres of a tower
    far = 800,                 -- silent beyond this many metres
    far_file_from = 350,       -- farther than this, a wail uses the duller "far" recording
    replace_at = 220,          -- a silent tower this far from where it should be gets moved
    pole_height = 12,          -- tower height above your ground level, m
    gap = { 0.0, 1.5 },        -- random pause between a tower's wails, s
    start_spread = 9.0,        -- towers' first wails start up to this many seconds apart
    wail_length = 29.5,        -- length of siren_wail.wav, s (used if playing() can't be asked)
    pause_frames = 8,          -- HUD frames without a script tick = game paused
}

local TAG = "storm_sirens: "
local N = vise.native.call
local Perf = require("storm_perf") -- frame-time logging (off unless switched on there)
local prof = Perf.new(TAG)
local NEAR_FILE = "storm_chaser_assets/siren_wail.wav"
local FAR_FILE = "storm_chaser_assets/siren_wail_far.wav"

-- ---------------------------------------------------------------------------

local warned: { [string]: boolean } = {}
local function warn_once(key: string, msg: string)
    if not warned[key] then
        warned[key] = true
        vise.log(TAG .. msg)
    end
end

local function rand_between(lo: number, hi: number): number
    return lo + (hi - lo) * math.random()
end

local function dist2d(ax: number, ay: number, bx: number, by: number): number
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

-- ---------------------------------------------------------------------------
-- Storm state from storm_chaser.luau
-- ---------------------------------------------------------------------------

local storm = {
    active = false, x = 0.0, y = 0.0, z = 0.0, vx = 0.0, vy = 0.0, dist = math.huge,
    eye_radius = 250.0, tornado = false, category = "", radii = {} :: { number },
    seen = 99.0, sirens = true,
}

vise.events.on("storm_chaser:state", function(s: any)
    if type(s) ~= "table" then
        return
    end
    storm.active = s.active == true
    storm.x = tonumber(s.x) or 0
    storm.y = tonumber(s.y) or 0
    storm.z = tonumber(s.z) or 0
    storm.vx = tonumber(s.vx) or 0
    storm.vy = tonumber(s.vy) or 0
    storm.dist = tonumber(s.dist) or math.huge
    storm.eye_radius = tonumber(s.eye_radius) or 250
    storm.tornado = s.tornado == true
    storm.sirens = s.sirens ~= false -- Chaser HQ > SETTINGS > Storm sirens
    storm.category = tostring(s.category or "")
    local r: { number } = {}
    if type(s.radii) == "table" then
        for i = 1, 5 do
            r[i] = tonumber(s.radii[i]) or 0
        end
    end
    storm.radii = r
    storm.seen = 0
end)

-- ---------------------------------------------------------------------------
-- Listener (camera) and player position
-- ---------------------------------------------------------------------------

local player = { ok = false, x = 0.0, y = 0.0, z = 0.0 }

local function read_player(): boolean
    local okp, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not vise.native.handle_valid(ped) then
        warn_once("ped", "player ped unavailable")
        return false
    end
    local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not okc or type(x) ~= "number" then
        warn_once("coords", "player coords unavailable: " .. tostring(x))
        return false
    end
    player.ok, player.x, player.y, player.z = true, x, y, z
    return true
end

-- Put this script's ears at the camera (falls back to the player and their heading).
local function set_listener()
    local okc, cx, cy, cz = pcall(N, "CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    local okr, _rx, _ry, rz = pcall(N, "CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
    if okc and okr and type(cx) == "number" and type(rz) == "number"
        and dist2d(cx, cy, player.x, player.y) < 250 then
        local yaw = rz
        if math.abs(yaw) > 7 then
            yaw = math.rad(yaw) -- degrees, not radians
        end
        pcall(vise.audio.listener, cx, cy, cz, yaw)
        return
    end
    if not okc or not okr then
        warn_once("cam", "camera position unavailable, hearing from the player instead")
    end
    local heading = 0.0
    local okp, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if okp and vise.native.handle_valid(ped) then
        local okh, h = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
        if okh and type(h) == "number" then
            heading = h -- 1.0.2.1 gives radians
        end
    end
    pcall(vise.audio.listener, player.x, player.y, player.z + 1.0, heading)
end

-- ---------------------------------------------------------------------------
-- Towers
-- ---------------------------------------------------------------------------

-- kind "eye": offset (ox, oy) from the centre. kind "track": `ahead` seconds
-- along the drift, `side` metres to the right of the path.
type Tower = {
    kind: string, ahead: number, side: number, ox: number, oy: number,
    x: number, y: number, placed: boolean, id: number?, wait: number, left: number,
}

local towers: { Tower } = {}
local running = false
local running_tornado = false
local disabled = false
local paused_stop = false -- sounds were cut because the game paused / faded / player died
local hud_frames = 0
local any_played = false
local fail_count = 0
local move_t = 0.0

local function stop_all()
    for _, t in ipairs(towers) do
        if t.id ~= nil then
            pcall(vise.audio.stop, t.id)
            t.id = nil
        end
    end
end

-- Start the towers again a few seconds apart (after a start or a pause).
local function stagger()
    local count = #towers
    for i, t in ipairs(towers) do
        t.wait = (i - 1) * CONFIG.start_spread / math.max(count, 1) + rand_between(0, 1.0)
    end
end

local function drift(): (number, number, number)
    local sp = math.sqrt(storm.vx * storm.vx + storm.vy * storm.vy)
    if sp < CONFIG.min_drift then
        return 0, 0, 0
    end
    return storm.vx / sp, storm.vy / sp, sp
end

local function eye_reach(): number
    local r = storm.eye_radius * CONFIG.eye_spread
    if storm.tornado then
        r = math.min(r, CONFIG.tornado_eye_max)
    end
    return math.max(r, 40)
end

-- Where a tower should stand now (nil: nowhere, e.g. a track tower while the storm sits still).
local function target(t: Tower): (number?, number?)
    if t.kind == "eye" then
        return storm.x + t.ox, storm.y + t.oy
    end
    local ux, uy, sp = drift()
    if sp <= 0 then
        return nil, nil
    end
    local d = math.max(sp * t.ahead, CONFIG.track_min_ahead * (t.ahead / (if storm.tornado then CONFIG.tornado_track[1] else CONFIG.hurricane_track[1])))
    -- right of the path is (uy, -ux)
    return storm.x + ux * d + uy * t.side, storm.y + uy * d - ux * t.side
end

local function place(t: Tower)
    if t.kind == "eye" then
        local a = rand_between(0, 2 * math.pi)
        local r = eye_reach() * math.sqrt(math.random())
        t.ox, t.oy = math.cos(a) * r, math.sin(a) * r
    else
        t.side = rand_between(-CONFIG.track_side, CONFIG.track_side)
    end
    local x, y = target(t)
    if x ~= nil and y ~= nil then
        t.x, t.y, t.placed = x, y, true
    else
        t.placed = false
    end
end

-- How far a tower is from where it should be (math.huge: it shouldn't sound at all).
local function misplaced(t: Tower): number
    local x, y = target(t)
    if x == nil or y == nil then
        return math.huge
    end
    if not t.placed then
        return math.huge
    end
    local off = dist2d(t.x, t.y, x, y)
    if t.kind == "eye" then
        -- an eye tower left outside the eye area (storm moved on)
        local from_centre = dist2d(t.x, t.y, storm.x, storm.y)
        return math.max(off, from_centre - eye_reach())
    end
    -- a track tower the storm has passed (it is now behind or beside the centre)
    local ux, uy = drift()
    local along = (t.x - storm.x) * ux + (t.y - storm.y) * uy
    if along < CONFIG.track_min_ahead * 0.5 then
        return math.huge
    end
    return off
end

local function start_sirens(tornado: boolean)
    running = true
    running_tornado = tornado
    paused_stop = false
    table.clear(towers)
    local eyes = math.clamp(math.floor(if tornado then CONFIG.tornado_eye_towers else CONFIG.hurricane_eye_towers), 0, 2)
    for _ = 1, eyes do
        table.insert(towers, { kind = "eye", ahead = 0, side = 0, ox = 0, oy = 0, x = 0, y = 0, placed = false, id = nil, wait = 0, left = 0 })
    end
    for _, secs in ipairs(if tornado then CONFIG.tornado_track else CONFIG.hurricane_track) do
        table.insert(towers, { kind = "track", ahead = secs, side = 0, ox = 0, oy = 0, x = 0, y = 0, placed = false, id = nil, wait = 0, left = 0 })
    end
    for _, t in ipairs(towers) do
        place(t)
    end
    stagger()
    local _, _, sp = drift()
    vise.log(string.format("%sstarted: %d eye + %d track towers for %s %s (drift %.1f m/s)",
        TAG, eyes, #towers - eyes, if tornado then "tornado" else "hurricane", storm.category, sp))
end

local function stop_sirens(why: string)
    if running then
        stop_all()
        table.clear(towers)
        running = false
        paused_stop = false
        vise.log(TAG .. "stopped (" .. why .. ")")
    end
end

local function disable(why: string)
    stop_all()
    table.clear(towers)
    running = false
    disabled = true
    vise.log(TAG .. "disabled: " .. why)
end

-- Cut every siren now (pause, fade, death); they restart staggered later.
local function hush(why: string)
    if running and not paused_stop then
        stop_all()
        paused_stop = true
        vise.log(TAG .. "hushed (" .. why .. ")")
    end
end

-- Start a tower's next wail. Returns false if audio can't play at all.
local function wail(t: Tower, volume: number): boolean
    local dp = dist2d(t.x, t.y, player.x, player.y)
    if dp > CONFIG.far then
        return true -- out of earshot: skip this cycle
    end
    local file = if dp > CONFIG.far_file_from then FAR_FILE else NEAR_FILE
    local z = player.z + CONFIG.pole_height
    local opts = { volume = math.clamp(volume, 0, 4), near = CONFIG.near, far = CONFIG.far }
    local ok, sid = pcall(vise.audio.play_at, file, t.x, t.y, z, opts)
    if not ok then
        warn_once("play_err", "play_at error: " .. tostring(sid))
        return false
    end
    if sid == nil and file == FAR_FILE then
        -- far file missing? fall back to the close recording
        ok, sid = pcall(vise.audio.play_at, NEAR_FILE, t.x, t.y, z, opts)
        if ok and sid ~= nil then
            warn_once("far_missing", "far siren file did not play, using " .. NEAR_FILE)
        end
    end
    if not ok or sid == nil then
        return false
    end
    t.id = sid
    t.left = CONFIG.wail_length + 0.5
    return true
end

local function update_towers(dt: number)
    local volume = CONFIG.volume * (if running_tornado then CONFIG.tornado_volume else CONFIG.hurricane_volume)
    local voices = 0
    for _, t in ipairs(towers) do
        if t.id ~= nil then
            t.left -= dt
            local okq, still = pcall(vise.audio.playing, t.id)
            if (okq and still == false) or t.left <= 0 then
                if t.left <= 0 and okq and still == true then
                    t.left = 0.5 -- still going past the expected length: let it finish
                else
                    pcall(vise.audio.stop, t.id :: number)
                    t.id = nil
                    t.wait = rand_between(CONFIG.gap[1], CONFIG.gap[2])
                end
            end
        end
        if t.id ~= nil then
            voices += 1
        end
    end

    -- Between wails, move the worst-placed silent tower (one at a time, once a second).
    move_t -= dt
    if move_t <= 0 then
        local worst: Tower? = nil
        local worst_off = CONFIG.replace_at
        for _, t in ipairs(towers) do
            local tx = target(t)
            if t.id == nil and tx ~= nil then -- (a track tower with no drift has nowhere to go)
                local off = misplaced(t)
                if off > worst_off then
                    worst, worst_off = t, off
                end
            end
        end
        if worst ~= nil then
            place(worst)
            move_t = 1.0
        end
    end

    -- vise.audio.play_at reads (and for .opus decodes) the whole sound file each time
    -- it starts a sound, on the game's frame: at most one new wail a tick, the
    -- others start a tick later.
    local started = false
    for _, t in ipairs(towers) do
        if t.id == nil then
            t.wait -= dt
            if t.wait <= 0 and started then
                t.wait = 0 -- its turn comes next tick
            elseif t.wait <= 0 then
                if not t.placed or misplaced(t) == math.huge or voices >= CONFIG.max_voices then
                    t.wait = 1.0 -- nowhere to stand right now, or too many sirens going
                elseif wail(t, volume) then
                    if t.id ~= nil then
                        started = true
                        any_played = true
                        fail_count = 0
                        voices += 1
                    else
                        t.wait = 1.0 -- out of earshot; look again in a second
                    end
                else
                    fail_count += 1
                    t.wait = 2.0
                    if not any_played and fail_count >= 3 then
                        disable("vise.audio.play_at returned nil (no XAudio2 / sound device, or "
                            .. NEAR_FILE .. " missing)")
                        return
                    end
                end
            end
        end
    end
end

-- Should sirens sound right now, and is it a tornado?
local function wanted(): (boolean, boolean, string)
    if not storm.active then
        return false, false, "storm over"
    end
    if storm.tornado and not CONFIG.tornado_sirens then
        return false, true, "tornado sirens off"
    end
    if not storm.tornado and not CONFIG.hurricane_sirens then
        return false, false, "hurricane sirens off"
    end
    -- Far outside the storm nothing is in earshot; don't keep voices around.
    local edge = storm.radii[5] or 0
    if edge > 0 and storm.dist > edge + CONFIG.far * 2 then
        return false, storm.tornado, "left the storm"
    end
    return true, storm.tornado, ""
end

local function player_out(): string?
    local okf, faded = pcall(N, "CAMERA::IS_SCREEN_FADED_OUT", "->b")
    if okf and faded == true then
        return "screen faded out"
    end
    local okp, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if okp and vise.native.handle_valid(ped) then
        local okd, dead = pcall(N, "PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true)
        if okd and dead == true then
            return "player died"
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------

-- The HUD callback runs every frame, even while paused (when ticks stop).
local ok_hud, hud_err = pcall(vise.ui.on_hud, function()
    hud_frames += 1
    if hud_frames > CONFIG.pause_frames then
        hush("game paused")
    end
end)
if not ok_hud then
    vise.log(TAG .. "no HUD callback (" .. tostring(hud_err) .. "); sirens may run on a few seconds into a pause")
end

local function tick(dt: number)
    hud_frames = 0
    dt = math.clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    if disabled or not CONFIG.enabled or storm.sirens == false then
        if running then
            stop_sirens("turned off")
        end
        return
    end
    storm.seen += dt
    if storm.seen > 3 and storm.active then
        storm.active = false -- storm_chaser stopped talking (unloaded or paused)
    end

    local want, tornado, why = wanted()
    if not want then
        if running then
            stop_sirens(why)
        end
        return
    end
    if running then
        local out = player_out()
        if out ~= nil then
            hush(out)
            return
        end
    end
    Perf.mark(prof, "checks")
    if not read_player() then
        return
    end
    set_listener()
    Perf.mark(prof, "listener")

    if running and running_tornado ~= tornado then
        stop_sirens("storm changed")
    end
    if not running then
        start_sirens(tornado)
        Perf.mark(prof, "start")
    end
    if paused_stop then
        paused_stop = false
        stagger()
        vise.log(TAG .. "resumed")
    end
    update_towers(dt)
    Perf.mark(prof, "towers")
end

vise.on_tick(function(dt: number)
    Perf.start(prof)
    tick(dt)
    Perf.finish(prof)
end)

vise.on_unload(function(_reason: string)
    stop_all()
end)
