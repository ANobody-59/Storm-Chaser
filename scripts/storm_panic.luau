--!strict
-- STORM PANIC for the Storm Chaser mod (GTA VI 1.0.2.1, VISE)
--
-- Ambient people and traffic react to the storm, more the closer they are to
-- its centre. Follows the storm through the "storm_chaser:state" event that
-- storm_chaser.luau broadcasts (about 4 times a second).
--
--   Eye / eye wall (1.2 x eye radius; tornadoes: 2.5 x funnel radius)
--     On foot (weighted pick per ped): run from the storm, cower (crouch, hands
--     over head), get knocked over by a gust (one ragdoll, never repeated), or
--     flinch in a gust; after cowering / falling they run.
--     Drivers: floor it away from the storm, or swerve / slam the brakes
--     first and then floor it. Drivers and passengers always stay in the car.
--   Rain bands (out to the radius of zone CONFIG.hurry_zone)
--     On foot: hurry (run instead of walk), some run for shelter (away from the
--     storm), some take cover or flinch. Drivers: drive faster, away.
--   Further out: nothing.
--
-- Natives used (1.0.2.1 signatures; "live" = the VISE docs record it called in
-- the running game, "static" = verified from disassembly only):
--   flee        TASK::TASK_FLEE_COORD           h,v3,i32,u64->   static (ragetools diff, re-shards)
--               (checked with PED::IS_PED_FLEEING h->b; if peds don't flee the
--               script switches to:)
--               TASK::TASK_GO_STRAIGHT_TO_COORD h + 10 u64 cells (80-byte packed
--               struct, docs/re-deep/ped-flags-anims-tasks 5.3)        live (outfits-and-peds-tasks 3)
--   run faster  PED::SET_PED_MOVE_RATE_OVERRIDE h,f32->              verified (the mod uses it on the player)
--   hurry       PED::SET_PED_MIN_MOVE_BLEND_RATIO h,f32-> / PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO h->  static
--   cower       TASK::TASK_COWER                h,i32,h,i32->    static (re-shards/ped-camera-world)
--   knockdown   PED::_REQUEST_RAGDOLL_FOR_PED   h,buf->b         live (storm_danger's knock_down form)
--               + one ENTITY::SET_ENTITY_VELOCITY h,v3-> shove (once, before the ped is ragdolled)
--   flinch      TASK::TASK_EVASIVE_ANIM         h,h,i32->        live (outfits-and-peds-tasks 3, flags 0x2081)
--   scream      AUDIO::PLAY_PAIN                h,i32,f32,b->    static only; OFF by default
--   floor it    TASK::TASK_VEHICLE_DRIVE_TO_COORD h,h,v3,f32,i32,u64,i32,f32,f32-> (u64 = skipped cell) static,
--               same call as storm_delivery.luau
--   swerve      TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT h,h,v3,f32,f32,u32,b->  live (vehicles-driving-traffic 6)
--   brake       TASK::TASK_VEHICLE_TEMP_ACTION  h,h,i32,i32-> action 27 only   live (vehicles-driving-traffic 6)
--               (other temp actions crashed GTA V and are not used)
--   back to normal  TASK::TASK_WANDER_STANDARD h,f32,i32-> / TASK::TASK_VEHICLE_DRIVE_WANDER h,h,f32,u32,b->  static
--   keep task   PED::SET_PED_KEEP_TASK          h,b->            live
--   filters     PED::IS_PED_A_PLAYER, IS_PED_DEAD_OR_DYING, IS_PED_RAGDOLL, IS_PED_HUMAN,
--               IS_PED_IN_ANY_VEHICLE, GET_PED_GROUP_INDEX / IS_PED_GROUP_MEMBER,
--               ENTITY::IS_ENTITY_A_MISSION_ENTITY, VEHICLE::GET_PED_IN_VEHICLE_SEAT
--
-- Never touches the player, the player's vehicle, the player's group, mission
-- (script) peds or vehicles, dead peds or ragdolled peds. A ped gets at most one
-- new reaction every few seconds; at most CONFIG.max_tasks_per_sec new tasks a
-- second over everyone. Natives are pcall'd; each failure is logged once with
-- "storm_panic: ".

local CONFIG = {
    enabled = true,

    -- Reactions on foot
    flee = true,               -- run away from the storm
    cower = true,              -- crouch with hands over head for a few seconds (TASK_COWER: not tested in game yet)
    knockdowns = true,         -- gusts knock people over (one ragdoll per ped, never repeated)
    flinch = true,             -- stumble / flinch in a gust
    hurry = true,              -- rain bands: walk -> run
    screams = false,           -- PLAY_PAIN on panicking peds (not tested in game: off)
    restore_wander = true,     -- when the storm has passed, send people back to wandering

    -- Reactions in traffic
    drivers_flee = true,       -- floor it away from the storm
    drivers_erratic = true,    -- swerve or brake hard before fleeing
    restore_traffic = true,    -- when the storm has passed, drivers go back to normal wandering

    -- Ranges
    eye_scale = 1.2,           -- panic inside this many eye radii of the centre
    tornado_scale = 2.5,       -- tornadoes: panic inside this many funnel radii
    hurry_zone = 3,            -- rain bands reach out to this zone's radius (2..5)
    hurry_chance_edge = 0.35,  -- share of people who react at the outer edge of the rain bands (1.0 at the eye wall)

    -- Weights of each reaction (relative; 0 = never)
    panic_foot = { flee = 50, cower = 22, knockdown = 14, flinch = 14 },
    band_foot = { hurry = 50, flee = 30, cower = 10, flinch = 10 },
    panic_drive = { floor_it = 65, erratic = 35 }, -- nobody ever leaves their car

    -- Timing
    max_tasks_per_sec = 8,     -- new task assignments per second over everyone
    scan_every = 1.0,          -- seconds between looks at the game's nearby lists
    reeval = { 3, 5 },         -- seconds between looks at one ped
    flee_s = { 8, 14 },        -- how long a flight lasts before it may be re-picked
    cower_ms = { 3500, 7000 },
    knockdown_every = 1.2,     -- at most one knockdown in this many seconds over everyone
    knockdown_shove = 2.5,     -- m/s along the wind given once with a knockdown (0 = none)
    scream_chance = 0.3,
    scream_pain_id = 8,        -- PLAY_PAIN id (GTA V numbering; unverified on VI)

    -- Movement
    panic_rate = 1.15,         -- move rate while panicking (the game clamps to 1.15)
    hurry_rate = 1.1,
    flee_run_m = 120,          -- straight-run fallback: run this far away from the storm

    -- Driving
    drive_away_m = 450,        -- drivers head for a point this far away from the storm
    panic_speed = { 30, 40 },  -- m/s
    hurry_speed = { 20, 26 },
    -- eDrivingFlags (docs/re-deep/ped-flags-anims-tasks 3.5): panic = off-road when avoiding,
    -- oncoming lanes, shortcuts, lane changes, no stopping for cars, peds or lights.
    panic_flags = 0x00184300,
    hurry_flags = 0x00184101,  -- as panic but still stops for cars, no oncoming lanes
    wander_flags = 0x00104083, -- the game's default wander style
    wander_speed = 15.0,

    max_tracked = 80,
    helper_lists = 3,          -- also read the nearby lists of this many peds standing near the storm
}

local TAG = "storm_panic: "
local N = vise.native.call
local Perf = require("storm_perf") -- frame-time logging (off unless switched on there)
local prof = Perf.new(TAG)
local ZERO = string.rep("\0", 16)
local RAGDOLL_EXPLOSION = 0xDD91088F

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local warned: { [string]: boolean } = {}
local function warn_once(key: string, msg: string)
    if not warned[key] then
        warned[key] = true
        vise.log(TAG .. msg)
    end
end

local function call(name: string, sig: string, ...): (boolean, any, any, any)
    local ok, a, b, c = pcall(N, name, sig, ...)
    if not ok then
        warn_once(name, name .. " failed: " .. tostring(a))
    end
    return ok, a, b, c
end

local function ask(name: string, sig: string, ...): boolean?
    local ok, v = pcall(N, name, sig, ...)
    if not ok then
        warn_once(name, name .. " failed: " .. tostring(v))
        return nil
    end
    return v == true
end

local function between(r: { number }): number
    return r[1] + (r[2] - r[1]) * math.random()
end

local function valid(h: any): boolean
    return type(h) == "string" and #h == 16 and h ~= ZERO and vise.native.handle_valid(h)
end

local function pick(weights: { [string]: number }, allowed: { [string]: boolean }): string?
    local total = 0
    for k, w in pairs(weights) do
        if allowed[k] and w > 0 then
            total += w
        end
    end
    if total <= 0 then
        return nil
    end
    local r = math.random() * total
    for k, w in pairs(weights) do
        if allowed[k] and w > 0 then
            r -= w
            if r <= 0 then
                return k
            end
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Storm state from storm_chaser.luau
-- ---------------------------------------------------------------------------

local storm = {
    active = false, x = 0.0, y = 0.0, z = 0.0, dist = 1e9, eye = 250.0,
    tornado = false, intensity = 0.0, radii = {} :: { number }, seen = 99.0,
}

vise.events.on("storm_chaser:state", function(s: any)
    if type(s) ~= "table" then
        return
    end
    storm.active = s.active == true
    storm.x = tonumber(s.x) or 0
    storm.y = tonumber(s.y) or 0
    storm.z = tonumber(s.z) or 0
    storm.dist = tonumber(s.dist) or 1e9
    storm.eye = tonumber(s.eye_radius) or 250
    storm.tornado = s.tornado == true
    storm.intensity = tonumber(s.intensity) or 0
    if type(s.radii) == "table" then
        local r: { number } = {}
        for i, v in ipairs(s.radii) do
            r[i] = tonumber(v) or 0
        end
        storm.radii = r
    end
    storm.seen = 0
end)

-- Panic radius and rain-band radius around the centre.
local function zone_radii(): (number, number)
    local r1 = storm.radii[1] or storm.eye
    if r1 <= 0 then
        r1 = storm.eye
    end
    local panic = r1 * (if storm.tornado then CONFIG.tornado_scale else CONFIG.eye_scale)
    local band = storm.radii[math.clamp(CONFIG.hurry_zone, 2, 5)] or panic * 2.5
    return panic, math.max(band, panic)
end

-- 2 = panic, 1 = rain bands, 0 = nothing; plus how far in (0 at the band edge, 1 at the panic edge).
local function zone_level(d: number): (number, number)
    local panic, band = zone_radii()
    if d <= panic then
        return 2, 1
    end
    if d <= band then
        return 1, 1 - (d - panic) / math.max(1, band - panic)
    end
    return 0, 0
end

-- ---------------------------------------------------------------------------
-- State
-- ---------------------------------------------------------------------------

type Track = {
    h: string,             -- ped (on foot) or vehicle
    is_veh: boolean,
    driver: string?,       -- vehicles: the driver we tasked
    d: number,             -- distance to the storm centre at the last scan
    x: number, y: number, z: number,
    seen_t: number,
    next_t: number,        -- next look at this one
    kind: string,          -- current reaction ("" = none)
    level: number,         -- zone level the reaction was picked for
    until_t: number,       -- reaction lasts until then
    tasked: boolean,       -- we gave it a task (send it back to normal later)
    rate: boolean,         -- we changed its move rate
    minblend: boolean,     -- we forced running
    keep: boolean,         -- SET_PED_KEEP_TASK true
    knocked: boolean,      -- already knocked down once
    ignore_until: number,  -- not ours to touch until then
}

local S = {
    tracked = {} :: { [string]: Track },
    count = 0,
    tokens = 0.0,
    clock = 0.0,
    scan_t = 0.0,
    summary_t = 10.0,
    knock_t = 0.0,
    live = false,
    releasing = false,
    me = ZERO,
    myveh = ZERO,
    group = ZERO,
    -- Flee check: TASK_FLEE_COORD is not tested in game; the first few uses are
    -- checked with IS_PED_FLEEING and the script falls back to straight runs.
    flee_mode = "flee",       -- "flee" | "straight"
    probes = {} :: { { h: string, at: number } },
    probe_n = 0, probe_ok = 0,
    said = {} :: { [string]: boolean },
    tasks_given = 0,
    said_nearby = {} :: { [string]: boolean },
    -- Peds near the storm whose nearby lists are still to be read: one a tick, so the
    -- once-a-second scan doesn't read all the lists (and look up every entry) in one frame.
    helper_q = {} :: { string },
    helper_band = 0.0,
}

local function first_use(kind: string, how: string)
    if not S.said[kind] then
        S.said[kind] = true
        vise.log(TAG .. "first " .. kind .. " (" .. how .. ")")
    end
end

local function spend(n: number): boolean
    if S.tokens < n then
        return false
    end
    S.tokens -= n
    if n > 0 then
        S.tasks_given += 1
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Nearby lists (same as storm_danger.luau)
-- ---------------------------------------------------------------------------

local function nearby(native: string, ped: string): { string }
    local out: { string } = {}
    local cell = buffer.create(64)
    local ok = if native == "PED::GET_PED_NEARBY_PEDS"
        then pcall(N, native, "h,buf,i32->", ped, cell, -1)
        else pcall(N, native, "h,buf->", ped, cell)
    if not ok then
        warn_once(native, native .. " failed; no one reacts")
        return out
    end
    local addr = buffer.readu32(cell, 4) * 4294967296 + buffer.readu32(cell, 0)
    if addr < 0x10000 then
        return out
    end
    local head = vise.memory.read(addr, 0x28)
    if head == nil then
        return out
    end
    -- Count: +0x08 in this game (+0x10 holds the capacity).
    local count = buffer.readu32(head, 0x08)
    if count > 128 then
        count = buffer.readu32(head, 0x10)
    end
    if not S.said_nearby[native] then
        S.said_nearby[native] = true
        vise.log(string.format(TAG .. "%s: count@8 %d count@16 %d", native, buffer.readu32(head, 0x08), buffer.readu32(head, 0x10)))
    end
    if count == 0 or count > 128 then
        return out
    end
    local body = vise.memory.read(addr + 0x28, count * 16)
    if body == nil then
        return out
    end
    for i = 0, count - 1 do
        local h = buffer.readstring(body, i * 16, 16)
        if vise.native.handle_valid(h) then
            table.insert(out, h)
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Reactions on foot
-- ---------------------------------------------------------------------------

-- Unit vector from the storm centre to (x, y): "away from the storm".
local function away(x: number, y: number): (number, number)
    local dx, dy = x - storm.x, y - storm.y
    local l = math.sqrt(dx * dx + dy * dy)
    if l < 1 then
        local a = math.random() * math.pi * 2
        return math.cos(a), math.sin(a)
    end
    return dx / l, dy / l
end

-- TASK_GO_STRAIGHT_TO_COORD takes an 80-byte packed struct by value in 10 cells
-- (docs/re-deep/ped-flags-anims-tasks 5.3): coord, f32 move blend ratio and
-- i32 timeout share a cell, so the struct is built in a buffer and sent as u64s.
local function go_straight(ped: string, x: number, y: number, z: number, mbr: number, ms: number): boolean
    local b = buffer.create(80)
    buffer.writef32(b, 0, x)
    buffer.writef32(b, 4, y)
    buffer.writef32(b, 8, z)
    buffer.writef32(b, 16, mbr)                    -- 1 walk, 2 run, 3 sprint
    buffer.writei32(b, 20, math.max(1000, ms))     -- must be -1 or > 0
    buffer.writeu8(b, 24, 0)                       -- stop at end
    buffer.writef32(b, 28, 0)                      -- distance to slide
    buffer.writef32(b, 32, 40000.0)                -- heading: don't care
    local c: { string } = {}
    for i = 0, 9 do
        c[i + 1] = string.format("0x%08X%08X", buffer.readu32(b, i * 8 + 4), buffer.readu32(b, i * 8))
    end
    local ok = call("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->",
        ped, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10])
    return ok
end

local function set_rate(t: Track, rate: number)
    if call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", t.h, rate) then
        t.rate = rate ~= 1.0
    end
end

local function keep_task(t: Track, on: boolean)
    if call("PED::SET_PED_KEEP_TASK", "h,b->", t.h, on) then
        t.keep = on
    end
end

local function scream(t: Track)
    if CONFIG.screams and math.random() < CONFIG.scream_chance then
        call("AUDIO::PLAY_PAIN", "h,i32,f32,b->", t.h, CONFIG.scream_pain_id, 0.0, false)
        first_use("scream", "AUDIO::PLAY_PAIN")
    end
end

local function do_flee(t: Track, level: number)
    local ax, ay = away(t.x, t.y)
    local ok: boolean
    if S.flee_mode == "flee" then
        ok = call("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", t.h, storm.x, storm.y, t.z, 0, 0)
        if ok and S.probe_n + #S.probes < 4 then
            table.insert(S.probes, { h = t.h, at = S.clock + 1.5 })
        end
        first_use("flee", "TASK_FLEE_COORD")
    else
        local dist = CONFIG.flee_run_m * (0.8 + 0.4 * math.random())
        ok = go_straight(t.h, t.x + ax * dist, t.y + ay * dist, t.z, if level >= 2 then 3.0 else 2.0, 20000)
        first_use("flee", "TASK_GO_STRAIGHT_TO_COORD (straight run away)")
    end
    if ok then
        t.tasked = true
        set_rate(t, if level >= 2 then CONFIG.panic_rate else CONFIG.hurry_rate)
        keep_task(t, true)
    end
    t.kind = "flee"
    t.until_t = S.clock + between(CONFIG.flee_s)
end

local function do_cower(t: Track)
    local ms = math.floor(between(CONFIG.cower_ms))
    if call("TASK::TASK_COWER", "h,i32,h,i32->", t.h, ms, ZERO, 0) then
        t.tasked = true
        keep_task(t, true)
    end
    first_use("cower", "TASK_COWER")
    t.kind = "cower"
    t.until_t = S.clock + ms / 1000 + 0.5
end

local function do_flinch(t: Track)
    if call("TASK::TASK_EVASIVE_ANIM", "h,h,i32->", t.h, S.me, 0x2081) then
        t.tasked = true
    end
    first_use("flinch", "TASK_EVASIVE_ANIM")
    t.kind = "flinch"
    t.until_t = S.clock + 1.8
end

local function do_knockdown(t: Track)
    -- RagdollParams: +0 u32 type, +4 i32 min ms, +8 i32 max ms, +0xC i32 mode
    -- (the form storm_danger.luau uses on the player).
    local req = buffer.create(16)
    buffer.writeu32(req, 0, RAGDOLL_EXPLOSION)
    buffer.writei32(req, 4, 1000)
    buffer.writei32(req, 8, 2500)
    buffer.writei32(req, 12, 0)
    local ok, took = pcall(N, "PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", t.h, req)
    if not ok then
        warn_once("ragdoll", "PED::_REQUEST_RAGDOLL_FOR_PED failed: " .. tostring(took))
    end
    -- One shove along the wind (counter-clockwise round the centre), once only:
    -- velocity is never set again on this ped while it is down.
    if CONFIG.knockdown_shove > 0 then
        local ax, ay = away(t.x, t.y)
        local wx, wy = -ay, ax
        local okv, vx, vy, vz = pcall(N, "ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", t.h, -1)
        if okv and type(vx) == "number" then
            local k = CONFIG.knockdown_shove
            call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", t.h, vx + wx * k, vy + wy * k, vz + 1.0)
        end
    end
    first_use("knockdown", "_REQUEST_RAGDOLL_FOR_PED, took=" .. tostring(took))
    t.knocked = true
    t.kind = "knockdown"
    t.until_t = S.clock + 3.0
    S.knock_t = CONFIG.knockdown_every
end

local function do_hurry(t: Track)
    set_rate(t, CONFIG.hurry_rate)
    if call("PED::SET_PED_MIN_MOVE_BLEND_RATIO", "h,f32->", t.h, 2.0) then
        t.minblend = true
    end
    first_use("hurry", "SET_PED_MIN_MOVE_BLEND_RATIO 2.0 + move rate")
    t.kind = "hurry"
    t.until_t = S.clock + 6.0
end

-- Undo what we changed on a ped; optionally send it back to wandering.
local function release_foot(t: Track, wander: boolean)
    if not valid(t.h) then
        return
    end
    if t.rate then
        pcall(N, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", t.h, 1.0)
        t.rate = false
    end
    if t.minblend then
        pcall(N, "PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO", "h->", t.h)
        t.minblend = false
    end
    if t.keep then
        pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", t.h, false)
        t.keep = false
    end
    if wander and t.tasked and CONFIG.restore_wander then
        call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", t.h, 10.0, 10)
        first_use("calm down", "TASK_WANDER_STANDARD")
    end
    t.tasked = false
    t.kind = ""
end

-- Not ours to touch: the player, their group, dead peds, animals, mission peds.
local function off_limits(ped: string): boolean
    if ped == S.me then
        return true
    end
    if ask("PED::IS_PED_A_PLAYER", "h->b", ped) ~= false then
        return true
    end
    if ask("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) ~= false then
        return true
    end
    if ask("PED::IS_PED_HUMAN", "h->b", ped) == false then
        return true
    end
    if ask("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped) ~= false then
        return true
    end
    if S.group ~= ZERO and ask("PED::IS_PED_GROUP_MEMBER", "h,h,b->b", ped, S.group, false) == true then
        return true
    end
    return false
end

local function eval_foot(t: Track)
    t.next_t = S.clock + between(CONFIG.reeval)
    if not valid(t.h) then
        S.tracked[t.h] = nil
        S.count -= 1
        return
    end
    if ask("PED::IS_PED_RAGDOLL", "h->b", t.h) ~= false then
        t.next_t = S.clock + 1.5 -- down (or unknown): never touch it now
        return
    end
    if ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", t.h, false, false, false) ~= false then
        t.next_t = S.clock + 4 -- drivers are handled through their vehicle; passengers left alone
        return
    end
    local level, depth = zone_level(t.d)
    local busy = t.kind ~= "" and S.clock < t.until_t
    if level == 0 then
        if t.kind ~= "" and not busy then
            if spend(if t.tasked then 1 else 0) then
                release_foot(t, true)
            end
        end
        return
    end
    if busy and (t.level >= level or t.kind == "knockdown" or t.kind == "cower") then
        return
    end
    if t.kind == "calm" and t.level >= level and S.clock < t.until_t then
        return
    end
    if not spend(1) then
        t.next_t = S.clock + 0.3
        return
    end
    if off_limits(t.h) then
        t.ignore_until = S.clock + 30
        release_foot(t, false)
        return
    end
    t.level = level
    local allowed = {
        flee = CONFIG.flee,
        cower = CONFIG.cower,
        knockdown = CONFIG.knockdowns and not t.knocked and S.knock_t <= 0,
        flinch = CONFIG.flinch,
        hurry = CONFIG.hurry,
    }
    local kind: string?
    if level >= 2 then
        -- After cowering, flinching or falling: run.
        if t.kind == "cower" or t.kind == "knockdown" or t.kind == "flinch" then
            kind = if CONFIG.flee then "flee" else nil
        else
            kind = pick(CONFIG.panic_foot, allowed)
        end
    else
        local chance = CONFIG.hurry_chance_edge + (1 - CONFIG.hurry_chance_edge) * depth
        if t.kind == "" and math.random() > chance then
            kind = nil
        else
            kind = pick(CONFIG.band_foot, allowed)
        end
    end
    if kind == "flee" then
        do_flee(t, level)
        if level >= 2 then
            scream(t)
        end
    elseif kind == "cower" then
        do_cower(t)
        scream(t)
    elseif kind == "knockdown" then
        do_knockdown(t)
        scream(t)
    elseif kind == "flinch" then
        do_flinch(t)
    elseif kind == "hurry" then
        do_hurry(t)
    else
        t.kind = "calm"
        t.until_t = S.clock + 8
    end
end

-- ---------------------------------------------------------------------------
-- Reactions in traffic
-- ---------------------------------------------------------------------------

local function drive_away(t: Track, driver: string, level: number)
    local ax, ay = away(t.x, t.y)
    local d = CONFIG.drive_away_m
    local speed = between(if level >= 2 then CONFIG.panic_speed else CONFIG.hurry_speed)
    local flags = if level >= 2 then CONFIG.panic_flags else CONFIG.hurry_flags
    -- The u64 is the cell the 1.0.2.1 stub skips (old model hash); see storm_delivery.luau.
    if call("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->",
        driver, t.h, t.x + ax * d, t.y + ay * d, t.z, speed, 0, 0, flags, 10.0, 5.0) then
        t.tasked = true
        call("PED::SET_PED_KEEP_TASK", "h,b->", driver, true)
    end
    first_use(if level >= 2 then "floor it" else "drive away", "TASK_VEHICLE_DRIVE_TO_COORD")
    t.kind = if level >= 2 then "floor_it" else "drive_away"
    t.until_t = S.clock + between({ 15, 25 })
end

local function erratic(t: Track, driver: string)
    local okv, vx, vy = pcall(N, "ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", t.h, -1)
    local speed = if okv and type(vx) == "number" then math.sqrt(vx * vx + vy * vy) else 0
    if speed > 5 and math.random() < 0.55 then
        -- Swerve: a short straight dash to a point ahead and off to one side.
        local fx, fy = vx / speed, vy / speed
        local side = if math.random() < 0.5 then -1 else 1
        local tx = t.x + fx * 22 - fy * side * 9
        local ty = t.y + fy * 22 + fx * side * 9
        if call("TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT", "h,h,v3,f32,f32,u32,b->",
            driver, t.h, tx, ty, t.z, speed + 4, 2.0, 0, false) then
            t.tasked = true
        end
        first_use("swerve", "TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT")
        t.kind = "swerve"
        t.until_t = S.clock + 1.0 + math.random() * 0.6
    else
        local ms = math.floor(1000 + math.random() * 1200)
        if call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", driver, t.h, 27, ms) then
            t.tasked = true
        end
        first_use("brake", "TASK_VEHICLE_TEMP_ACTION 27")
        t.kind = "brake"
        t.until_t = S.clock + ms / 1000
    end
    t.next_t = t.until_t
end

local function release_vehicle(t: Track, driver: string?)
    if driver ~= nil and valid(driver) then
        pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", driver, false)
        if t.tasked and CONFIG.restore_traffic and valid(t.h)
            and ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", driver, false, false, false) == true then
            call("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", driver, t.h, CONFIG.wander_speed, CONFIG.wander_flags, false)
            first_use("traffic calm down", "TASK_VEHICLE_DRIVE_WANDER")
        end
    end
    t.tasked = false
    t.kind = ""
end

local function new_track(h: string, is_veh: boolean): Track
    return {
        h = h, is_veh = is_veh, driver = nil, d = 1e9, x = 0, y = 0, z = 0,
        seen_t = S.clock, next_t = S.clock + math.random() * 0.8, kind = "", level = 0,
        until_t = 0, tasked = false, rate = false, minblend = false, keep = false,
        knocked = false, ignore_until = 0,
    }
end

local function eval_vehicle(t: Track)
    t.next_t = S.clock + between(CONFIG.reeval)
    if not valid(t.h) then
        S.tracked[t.h] = nil
        S.count -= 1
        return
    end
    if t.h == S.myveh then
        t.ignore_until = S.clock + 10
        return
    end
    local okd, driver = pcall(N, "VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", t.h, -1)
    if not okd or not valid(driver) then
        t.next_t = S.clock + 4
        return
    end
    if t.driver ~= driver then
        t.driver = driver
        t.kind = ""
        t.tasked = false
    end
    local level = zone_level(t.d)
    local busy = t.kind ~= "" and S.clock < t.until_t
    if level == 0 then
        if t.kind ~= "" and not busy then
            if spend(if t.tasked then 1 else 0) then
                release_vehicle(t, driver)
            end
        end
        return
    end
    if busy and t.level >= level then
        return
    end
    if not spend(1) then
        t.next_t = S.clock + 0.3
        return
    end
    if driver == S.me or off_limits(driver) or ask("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", t.h) ~= false then
        t.ignore_until = S.clock + 30
        t.kind = ""
        return
    end
    local was = t.kind
    t.level = level
    if level >= 2 then
        if was == "swerve" or was == "brake" then
            drive_away(t, driver, 2) -- after the swerve / brake: floor it
            return
        end
        local kind = pick(CONFIG.panic_drive, {
            floor_it = CONFIG.drivers_flee,
            erratic = CONFIG.drivers_erratic,
        })
        if kind == "floor_it" then
            drive_away(t, driver, 2)
        elseif kind == "erratic" then
            erratic(t, driver)
        else
            t.kind = "calm"
            t.until_t = S.clock + 8
        end
    else
        local _, depth = zone_level(t.d)
        local chance = CONFIG.hurry_chance_edge + (1 - CONFIG.hurry_chance_edge) * depth
        if CONFIG.drivers_flee and (t.kind ~= "" and t.kind ~= "calm" or math.random() < chance) then
            drive_away(t, driver, 1)
        else
            t.kind = "calm"
            t.until_t = S.clock + 10
        end
    end
end

-- ---------------------------------------------------------------------------
-- Scanning
-- ---------------------------------------------------------------------------

local function consider(h: string, is_veh: boolean, band: number)
    local t = S.tracked[h]
    if t == nil and h == S.me then
        return
    end
    local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if not ok or type(x) ~= "number" then
        return
    end
    local dx, dy = x - storm.x, y - storm.y
    local d = math.sqrt(dx * dx + dy * dy)
    if t == nil then
        if d > band or S.count >= CONFIG.max_tracked then
            return
        end
        t = new_track(h, is_veh)
        S.tracked[h] = t
        S.count += 1
    end
    local tt = t :: Track
    tt.x, tt.y, tt.z, tt.d = x, y, z, d
    tt.seen_t = S.clock
end

local function scan()
    local okp, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not valid(me) then
        return
    end
    S.me = me
    local okv, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    S.myveh = if okv and valid(veh) then veh else ZERO
    local okg, grp = pcall(N, "PED::GET_PED_GROUP_INDEX", "h->h", me)
    S.group = if okg and type(grp) == "string" and #grp == 16 then grp else ZERO

    local _, band = zone_radii()
    -- The lists reach about 100 m around you (more through helpers): skip when far away.
    if storm.dist > band + 250 then
        return
    end
    local peds = nearby("PED::GET_PED_NEARBY_PEDS", me)
    local vehs = nearby("PED::GET_PED_NEARBY_VEHICLES", me)
    for _, h in ipairs(peds) do
        consider(h, false, band)
    end
    for _, h in ipairs(vehs) do
        consider(h, true, band)
    end
    -- Peds standing nearest the storm also lend their lists (reaches further in).
    local helpers: { { h: string, d: number } } = {}
    for _, h in ipairs(peds) do
        local t = S.tracked[h]
        if t ~= nil and t.d <= band then
            table.insert(helpers, { h = h, d = t.d })
        end
    end
    table.sort(helpers, function(a, b)
        return a.d < b.d
    end)
    table.clear(S.helper_q)
    S.helper_band = band
    for i = 1, math.min(CONFIG.helper_lists, #helpers) do
        table.insert(S.helper_q, helpers[i].h)
    end
end

-- One queued helper's lists per tick (see S.helper_q).
local function scan_helper()
    local hp = table.remove(S.helper_q)
    if hp == nil or not valid(hp) then
        return
    end
    local band = S.helper_band
    for _, h in ipairs(nearby("PED::GET_PED_NEARBY_PEDS", hp)) do
        consider(h, false, band)
    end
    for _, h in ipairs(nearby("PED::GET_PED_NEARBY_VEHICLES", hp)) do
        consider(h, true, band)
    end
end

local function check_probes()
    for i = #S.probes, 1, -1 do
        local p = S.probes[i]
        if S.clock >= p.at then
            table.remove(S.probes, i)
            if valid(p.h) and ask("PED::IS_PED_RAGDOLL", "h->b", p.h) == false then
                S.probe_n += 1
                local fleeing = ask("PED::IS_PED_FLEEING", "h->b", p.h)
                if fleeing == true then
                    S.probe_ok += 1
                else
                    local t = S.tracked[p.h]
                    if t ~= nil then
                        t.until_t = S.clock -- pick again soon
                    end
                end
                if S.probe_n >= 4 and S.flee_mode == "flee" then
                    if S.probe_ok == 0 then
                        S.flee_mode = "straight"
                        vise.log(TAG .. "TASK_FLEE_COORD: 0 of 4 peds fleeing; switching to straight runs (TASK_GO_STRAIGHT_TO_COORD)")
                    else
                        vise.log(string.format(TAG .. "TASK_FLEE_COORD works (%d of %d peds fleeing)", S.probe_ok, S.probe_n))
                    end
                end
            end
        end
    end
end

local function summary()
    local c: { [string]: number } = {}
    local foot, cars = 0, 0
    for _, t in pairs(S.tracked) do
        if t.kind ~= "" and t.kind ~= "calm" and S.clock < t.until_t + 2 then
            c[t.kind] = (c[t.kind] or 0) + 1
            if t.is_veh then
                cars += 1
            else
                foot += 1
            end
        end
    end
    local parts: { string } = {}
    for k, n in pairs(c) do
        table.insert(parts, k .. " " .. n)
    end
    table.sort(parts)
    local panic, band = zone_radii()
    vise.log(string.format(TAG .. "%d on foot and %d drivers reacting (%s); %d tracked, %d tasks in 10 s, flee=%s, panic %.0f m / bands %.0f m, you %.0f m from the centre",
        foot, cars, if #parts > 0 then table.concat(parts, ", ") else "none", S.count, S.tasks_given, S.flee_mode, panic, band, storm.dist))
    S.tasks_given = 0
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

if not vise.native.available() then
    vise.log(TAG .. "natives unavailable here; nothing to do")
    return
end
vise.log(TAG .. "loaded; people near the eye panic now")

-- Storm over (or the mod stopped talking): undo what we did, a few per tick.
local function release_some()
    for h, t in pairs(S.tracked) do
        if S.tokens < 1 then
            return
        end
        if t.is_veh then
            if t.tasked then
                spend(1)
            end
            release_vehicle(t, t.driver)
        else
            if t.tasked then
                spend(1)
            end
            release_foot(t, true)
        end
        S.tracked[h] = nil
        S.count -= 1
    end
    if S.count <= 0 then
        S.count = 0
        S.releasing = false
        vise.log(TAG .. "storm gone; everyone back to normal")
    end
end

local function tick(dt: number)
    dt = math.clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    S.clock += dt
    storm.seen += dt
    S.tokens = math.min(CONFIG.max_tasks_per_sec, S.tokens + CONFIG.max_tasks_per_sec * dt)
    S.knock_t = math.max(0, S.knock_t - dt)
    if not CONFIG.enabled then
        return
    end

    local live = storm.active and storm.seen <= 3
    if not live then
        if S.live then
            S.live = false
            S.releasing = S.count > 0
            vise.log(TAG .. "no storm (or no word from storm_chaser for 3 s); stopping")
        end
        table.clear(S.helper_q)
        if S.releasing then
            release_some()
            Perf.mark(prof, "release")
        end
        return
    end
    if not S.live then
        S.live = true
        S.releasing = false
        vise.log(TAG .. "storm active; watching people near it")
    end

    S.scan_t -= dt
    if S.scan_t <= 0 then
        S.scan_t = CONFIG.scan_every
        scan()
        Perf.mark(prof, "scan")
    elseif #S.helper_q > 0 then
        scan_helper()
        Perf.mark(prof, "scan_helper")
    end

    check_probes()
    Perf.mark(prof, "probes")

    -- Look at the ones that are due (a few per tick).
    local _, band = zone_radii()
    local looked = 0
    for h, t in pairs(S.tracked) do
        if looked >= 6 then
            break
        end
        local idle = t.kind == "" or t.kind == "calm" or S.clock > t.until_t
        if idle and (S.clock - t.seen_t > 20 or t.d > band * 1.5) then
            -- Out of the lists for a while, or well clear of the storm: forget it
            -- (undo what we changed if it's still there).
            local wander = t.tasked and spend(1) -- back to normal if the budget allows
            if not t.is_veh then
                release_foot(t, wander)
            elseif wander then
                release_vehicle(t, t.driver)
            elseif t.driver ~= nil then
                pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", t.driver :: string, false)
            end
            S.tracked[h] = nil
            S.count -= 1
        elseif S.clock >= t.next_t and S.clock >= t.ignore_until then
            looked += 1
            if t.is_veh then
                eval_vehicle(t)
            else
                eval_foot(t)
            end
        end
    end

    Perf.mark(prof, "eval")
    S.summary_t -= dt
    if S.summary_t <= 0 then
        S.summary_t = 10
        summary()
    end
end

vise.on_tick(function(dt: number)
    Perf.start(prof)
    tick(dt)
    Perf.finish(prof)
end)

vise.on_unload(function(reason: string)
    if reason == "shutdown" then
        return
    end
    -- Put back what we changed on peds that are still around (no new tasks).
    for _, t in pairs(S.tracked) do
        if t.is_veh then
            if t.driver ~= nil and valid(t.driver) then
                pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", t.driver :: string, false)
            end
        else
            release_foot(t, false)
        end
    end
    table.clear(S.tracked)
    S.count = 0
end)
