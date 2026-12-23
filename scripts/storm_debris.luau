--!strict
-- STORM DEBRIS for the Storm Chaser mod (GTA VI 1.0.2.1, VISE 0.6.2+)
--
-- Light debris (bin bags, cardboard, plastic chairs, buckets, cones...)
-- (No table umbrellas: that model is static and just stood in the road.)
-- is torn up and whipped around in the eye wall of a Storm Chaser storm. It
-- swirls counter-clockwise around the storm's centre, with lift and gusts, and
-- some of it flies right past you.
--
-- Needs storm_chaser.luau, which sends "storm_chaser:state" about 4 times a
-- second. On its own this script does nothing.
--
-- How it works (all calls through pcall; each failure is logged once):
--   VISE::_CREATE_OBJECT "u64,v3,b->i32"  asks for a prop (no handle comes back)
--   OBJECT::GET_CLOSEST_OBJECT_OF_TYPE    finds it at the spot it was asked for
--     "v3,f32,u64,u64,b->h"               (same call VISE's body_prop.luau uses)
--   ENTITY::SET_ENTITY_DYNAMIC "h,b->"    lets physics take it
--   ENTITY::GET/SET_ENTITY_VELOCITY       steers it with the wind
--     "h,i32->v3" (-1 = root) / "h,v3->"
--   ENTITY::SET_ENTITY_ANGULAR_VELOCITY   makes it tumble
--   OBJECT::DELETE_OBJECT "buf->"         cleans up (pointer to the handle,
--                                         buffer.fromstring(h), as body_prop does)

local CONFIG = {
    start_intensity = 0.5,   -- debris starts this close to the eye (1 = inside the eye wall)
    max_debris = 16,         -- pool cap
    spawn_every_s = 0.3,     -- at most one new piece this often
    spawn_min_m = 15,        -- how far upwind of you pieces appear
    spawn_max_m = 60,
    spawn_up_min = 3,        -- metres above you
    spawn_up_max = 8,
    near_miss_share = 0.35,  -- share of pieces aimed to fly close past you
    max_speed = 24,          -- m/s cap on debris speed
    steer = 1.6,             -- how fast pieces take up the wind (per second)
    max_age_s = 25,
    max_dist_m = 120,
    find_timeout_s = 2.5,    -- how long to look for a piece after asking for it
    vehicle_push = false,    -- occasional sideways shove on your vehicle in the eye wall
    vehicle_push_mps = 1.2,

    -- Tornadoes: debris is drawn up into a spinning column around the funnel.
    tornado_max_debris = 30,
    tornado_spawn_every_s = 0.12,
    tornado_range_m = 450,   -- debris only while you're this close to the funnel
    tornado_spin = 24,       -- m/s around the funnel
    tornado_rise = 6,        -- m/s upward
    tornado_top_m = 85,      -- thrown out of the column above this height
}

-- 64-bit model hashes from VISE's object catalog (vise-menu extra_catalog_data.hpp).
local MODELS: { { name: string, hash: string } } = {
    { name = "prop_am_binbag_01a", hash = "0x08FA33BFBD24691E" }, -- vise-validate: model-hash
    { name = "prop_am_binbag_03a", hash = "0x8711B2B2DD0AEA02" }, -- vise-validate: model-hash
    { name = "prop_am_binbag_05a", hash = "0x30B9C7E89456909A" }, -- vise-validate: model-hash
    { name = "prop_am_box_cardboard_01a", hash = "0xA96A198DA252988F" }, -- vise-validate: model-hash
    { name = "prop_am_box_cardboard_04a", hash = "0x7AA5F14A4A8717BF" }, -- vise-validate: model-hash
    { name = "prop_am_box_cardboard_flat_01a", hash = "0x03851E8398944ABC" }, -- vise-validate: model-hash
    { name = "prop_am_chair_plastic_01a", hash = "0xD4683FF270FE3574" }, -- vise-validate: model-hash
    { name = "prop_am_chair_plastic_03a", hash = "0x80ED13DEDB97E2A2" }, -- vise-validate: model-hash
    { name = "prop_am_bucket_02a", hash = "0x1BE83B68E17C94DC" }, -- vise-validate: model-hash
    { name = "prop_am_beach_bucket_01a", hash = "0x78E8F1CD860C6CB4" }, -- vise-validate: model-hash
    { name = "prop_am_barrel_plastic_crushed_01a", hash = "0xAB73C06A3D2E13CD" }, -- vise-validate: model-hash
    { name = "prop_am_beach_safety_sign_01a", hash = "0x87AC87A3E08E5B0A" }, -- vise-validate: model-hash
    { name = "prop_am_ice_cooler_01a", hash = "0xEE6D92F1365975D9" }, -- vise-validate: model-hash
    { name = "prop_am_roadcone_01a", hash = "0x3505FBFE0F42198F" }, -- vise-validate: model-hash
}

local TAG = "storm_debris: "
local N = vise.native.call
local Perf = require("storm_perf") -- frame-time logging (off unless switched on there)
local prof = Perf.new(TAG)
-- Searches for asked-for props (OBJECT::GET_CLOSEST_OBJECT_OF_TYPE walks the object
-- pool) and delete retries are spread over frames: at most this many of each a tick.
local FINDS_PER_TICK = 4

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

local seed = 0x5EED1
local function rand(): number
    return math.random()
end

local function clamp(v: number, lo: number, hi: number): number
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function exists(h: string?): boolean
    if h == nil or not vise.native.handle_valid(h) then
        return false
    end
    local ok, yes = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and yes == true
end

-- Deletes can fail from another script context, so each one is checked and
-- retried on later ticks (as VISE's body_prop.luau does).
local doomed: { { h: string, tries: number } } = {}
local function delete(h: string)
    if exists(h) then
        call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
        table.insert(doomed, { h = h, tries = 0 })
    end
end

local function retry_deletes()
    local budget = FINDS_PER_TICK
    for i = #doomed, 1, -1 do
        if budget <= 0 then
            break
        end
        budget -= 1
        local d = doomed[i]
        if not exists(d.h) then
            table.remove(doomed, i)
        else
            d.tries += 1
            pcall(N, "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(d.h))
            if d.tries >= 20 then
                pcall(N, "ENTITY::SET_ENTITY_DYNAMIC", "h,b->", d.h, true) -- at least let it fall
                table.remove(doomed, i)
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Storm state from storm_chaser.luau
-- ---------------------------------------------------------------------------

type StormState = {
    active: boolean, x: number, y: number, z: number, dist: number,
    zone: string, eye_radius: number, wind: number, intensity: number, tornado: boolean,
    vx: number, vy: number,
}
local storm: StormState = { active = false, x = 0, y = 0, z = 0, dist = 1e9, zone = "", eye_radius = 250, wind = 0, intensity = 0, tornado = false, vx = 0, vy = 0 }
local heard_at = -1e9
local clock = 0.0

vise.events.on("storm_chaser:state", function(p: any)
    if type(p) ~= "table" then
        return
    end
    storm.active = p.active == true
    storm.x = tonumber(p.x) or 0
    storm.y = tonumber(p.y) or 0
    storm.z = tonumber(p.z) or 0
    storm.dist = tonumber(p.dist) or 1e9
    storm.zone = tostring(p.zone or "")
    storm.eye_radius = tonumber(p.eye_radius) or 250
    storm.wind = tonumber(p.wind) or 0
    storm.intensity = tonumber(p.intensity) or 0
    storm.tornado = p.tornado == true
    storm.vx = tonumber(p.vx) or 0
    storm.vy = tonumber(p.vy) or 0
    if p.frozen == true then
        -- A frozen storm keeps its heading but doesn't move: dead-reckoning on it
        -- would push the funnel ahead and snap it back at every message.
        storm.vx, storm.vy = 0, 0
    end
    heard_at = clock
end)

-- ---------------------------------------------------------------------------
-- Models
-- ---------------------------------------------------------------------------

local usable: { { name: string, hash: string } } = {}
local models_checked = false
local models_requested = false
local summary_logged = false

local function check_models()
    if models_checked then
        return
    end
    models_checked = true
    local bad = {}
    for _, m in ipairs(MODELS) do
        local ok, valid = pcall(N, "STREAMING::IS_MODEL_VALID", "u64->b", m.hash)
        if not ok or valid ~= false then
            -- keep it unless the game says outright it doesn't know the model
            table.insert(usable, m)
        else
            table.insert(bad, m.name)
        end
    end
    if #bad > 0 then
        vise.log(TAG .. "models the game doesn't know: " .. table.concat(bad, ", "))
    end
end

local function request_models(on: boolean)
    if on == models_requested then
        return
    end
    models_requested = on
    for _, m in ipairs(usable) do
        if on then
            pcall(N, "STREAMING::REQUEST_MODEL", "u64->", m.hash)
        else
            pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", m.hash)
        end
    end
end

local function loaded(hash: string): boolean
    local ok, yes = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", hash)
    return ok and yes == true
end

-- ---------------------------------------------------------------------------
-- Debris pool
-- ---------------------------------------------------------------------------

type Piece = { h: string, age: number, lift: number, phase: number, near: boolean, flung: boolean? }
type Pending = { model: string, name: string, x: number, y: number, z: number, t: number, near: boolean }

local pieces: { Piece } = {}
local pending: { Pending } = {}
local reap: { any } = {} -- requests given up on: deleted if they turn up late
local owned: { [string]: boolean } = {}
local spawn_t = 0.0
local made, refused, lost = 0, 0, 0
local push_t = 0.0

local function player_pos(): (string?, number, number, number)
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(ped) then
        return nil, 0, 0, 0
    end
    local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok2 or type(x) ~= "number" then
        return nil, 0, 0, 0
    end
    return ped, x, y, z
end

-- Wind direction at a point: counter-clockwise around the storm's centre
-- (as hurricanes turn in the northern hemisphere), slightly inward.
local function wind_dir(x: number, y: number): (number, number)
    local dx, dy = x - storm.x, y - storm.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 1 then
        return 1, 0
    end
    local tx, ty = -dy / d, dx / d          -- tangential (CCW)
    local ix, iy = -dx / d, -dy / d         -- inward
    local wx, wy = tx * 0.92 + ix * 0.25, ty * 0.92 + iy * 0.25
    local l = math.sqrt(wx * wx + wy * wy)
    return wx / l, wy / l
end

local function clear_all()
    for _, p in ipairs(pieces) do
        delete(p.h)
        owned[p.h] = nil
    end
    table.clear(pieces)
    -- Pieces still in the game's queue appear later: keep looking for them a
    -- little longer and delete what turns up, so nothing is left floating.
    for _, q in ipairs(pending) do
        q.t = 0
        table.insert(reap, q)
    end
    table.clear(pending)
end

-- Round-robin cursors: which entry the capped search starts from this tick.
local reap_rr, find_rr = 0, 0

local function reap_tick(dt: number)
    for _, q in ipairs(reap) do
        q.t += dt
    end
    local n = #reap
    local looks = math.min(n, FINDS_PER_TICK)
    local gone: { any } = {}
    for k = 1, looks do
        local q = reap[(reap_rr + k - 1) % n + 1]
        local ok, h = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            q.x, q.y, q.z, 1.5, q.model, 0, false)
        if ok and type(h) == "string" and exists(h) and not owned[h] then
            delete(h)
            table.insert(gone, q)
        end
    end
    reap_rr += looks
    for i = n, 1, -1 do
        local q = reap[i]
        if q.t > 4 or table.find(gone, q) ~= nil then
            table.remove(reap, i)
        end
    end
end

local function try_spawn(px: number, py: number, pz: number)
    local cap = if storm.tornado then CONFIG.tornado_max_debris else CONFIG.max_debris
    if #usable == 0 or #pieces + #pending >= cap then
        return
    end
    local m = usable[math.floor(rand() * #usable) + 1]
    if not loaded(m.hash) then
        return
    end
    if storm.tornado then
        -- At the foot of the funnel, all the way round.
        local a = rand() * math.pi * 2
        local r = storm.eye_radius * (0.5 + rand() * 0.7)
        local x, y, z = storm.x + math.cos(a) * r, storm.y + math.sin(a) * r, pz + 1 + rand() * 6
        local okx, there = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, 3.0, m.hash, 0, false)
        if okx and type(there) == "string" and exists(there) and not owned[there] then
            return
        end
        local ok, queued = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", m.hash, x, y, z, false)
        if ok and queued == 1 then
            table.insert(pending, { model = m.hash, name = m.name, x = x, y = y, z = z, t = 0, near = false })
        else
            refused += 1
        end
        return
    end
    local wx, wy = wind_dir(px, py)
    local near = rand() < CONFIG.near_miss_share
    local back = CONFIG.spawn_min_m + rand() * (CONFIG.spawn_max_m - CONFIG.spawn_min_m)
    local side = if near then (rand() - 0.5) * 8 else (rand() - 0.5) * 50
    if math.abs(side) < 3 then
        side = if side < 0 then -3 else 3 -- never right on top of you
    end
    -- upwind of the player, offset sideways (perpendicular to the wind)
    local x = px - wx * back + (-wy) * side
    local y = py - wy * back + wx * side
    local z = pz + CONFIG.spawn_up_min + rand() * (CONFIG.spawn_up_max - CONFIG.spawn_up_min)
    -- asked for as a static prop so it appears exactly here and can be found;
    -- physics is switched on once it's found
    -- A spot that already has this model nearby (a real bin bag, cone...) is
    -- skipped, so the finder never takes over a prop that belongs to the map.
    local okx, there = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, 3.0, m.hash, 0, false)
    if okx and type(there) == "string" and exists(there) and not owned[there] then
        return
    end
    local ok, queued = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", m.hash, x, y, z, false)
    if ok and queued == 1 then
        table.insert(pending, { model = m.hash, name = m.name, x = x, y = y, z = z, t = 0, near = near })
    else
        refused += 1
        if refused == 1 then
            vise.log(TAG .. "the game refused a piece (" .. m.name .. "): " .. tostring(queued))
        end
    end
end

local function launch(h: string, near: boolean, px: number, py: number, pz: number)
    pcall(N, "ENTITY::SET_ENTITY_DYNAMIC", "h,b->", h, true)
    if storm.tornado then
        local _, ex, ey = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if type(ex) == "number" then
            local dx, dy = ex - storm.x, ey - storm.y
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", h, -dy / d * 15, dx / d * 15, 4 + rand() * 3)
        end
        pcall(N, "ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", h, (rand() - 0.5) * 14, (rand() - 0.5) * 14, (rand() - 0.5) * 14)
        return
    end
    local _, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    local wx, wy = wind_dir(px, py)
    local speed = 8 + 10 * storm.intensity
    local vx, vy, vz = wx * speed, wy * speed, 1 + rand() * 3
    if near and type(ex) == "number" then
        -- aim it to pass a few metres from the player
        local ax, ay = px - ex + (rand() - 0.5) * 6, py - ey + (rand() - 0.5) * 6
        local l = math.max(1, math.sqrt(ax * ax + ay * ay))
        vx, vy = ax / l * speed, ay / l * speed
        vz = (pz + 1.5 - ez) / math.max(0.5, l / speed)
    end
    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", h, vx, vy, vz)
    pcall(N, "ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", h, (rand() - 0.5) * 12, (rand() - 0.5) * 12, (rand() - 0.5) * 12)
end

local function find_pending(dt: number, px: number, py: number, pz: number)
    -- Every request ages every tick; only FINDS_PER_TICK of them are searched for,
    -- taking turns (a piece is found a frame or two later than before, at most).
    local n = #pending
    local looks = math.min(n, FINDS_PER_TICK)
    local first = if n > 0 then find_rr % n + 1 else 1
    find_rr += looks
    for i = n, 1, -1 do
        local q = pending[i]
        q.t += dt
        local turn = (i - first) % n < looks
        local ok, h = false, nil :: any
        if turn then
            ok, h = pcall(N, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
                q.x, q.y, q.z, 1.5, q.model, 0, false)
        end
        if ok and type(h) == "string" and exists(h) and not owned[h] then
            owned[h] = true
            table.insert(pieces, { h = h, age = 0, lift = 2 + rand() * 4, phase = rand() * 6.28, near = q.near })
            launch(h, q.near, px, py, pz)
            made += 1
            table.remove(pending, i)
        elseif q.t > CONFIG.find_timeout_s then
            lost += 1
            if lost == 1 or lost % 20 == 0 then
                vise.log(string.format(TAG .. "%d pieces asked for but not found (e.g. %s)", lost, q.name))
            end
            table.remove(pending, i)
            q.t = 0
            table.insert(reap, q)
        end
    end
end

-- Tornado column: each piece spirals up around the funnel, wider as it climbs,
-- and is thrown out of the side near the top.
local function steer_tornado(dt: number, px: number, py: number, pz: number)
    local k = math.min(1, 2.5 * dt)
    local r0 = storm.eye_radius
    for i = #pieces, 1, -1 do
        local p = pieces[i]
        p.age += dt
        local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)
        local gone = not okc or type(x) ~= "number"
        local dx, dy, d = 0.0, 0.0, 0.0
        if not gone then
            dx, dy = x - storm.x, y - storm.y
            d = math.max(1, math.sqrt(dx * dx + dy * dy))
            local fx, fy = x - px, y - py
            gone = p.age > 35 or d > r0 * 6 or (fx * fx + fy * fy) > 600 * 600
        end
        if gone then
            delete(p.h)
            owned[p.h] = nil
            table.remove(pieces, i)
        elseif not p.flung then
            local h = z - pz
            if h > CONFIG.tornado_top_m * (0.8 + 0.4 * ((p.phase / 6.28) % 1)) then
                p.flung = true -- out of the side; gravity takes it from here
                call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.h, dx / d * 18 - dy / d * 12, dy / d * 18 + dx / d * 12, 2)
            else
                local want_r = r0 * (0.45 + math.max(0, h) / 70)
                local tx, ty = -dy / d, dx / d
                local spin = CONFIG.tornado_spin * (0.8 + 0.4 * math.abs(math.sin(p.phase)))
                local radial = clamp((want_r - d) * 1.5, -15, 15) -- + outward, - inward
                local tvx = tx * spin + dx / d * radial
                local tvy = ty * spin + dy / d * radial
                local tvz = CONFIG.tornado_rise + p.lift * 0.5
                local okv, vx, vy, vz = pcall(N, "ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", p.h, -1)
                if okv and type(vx) == "number" then
                    call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.h, vx + (tvx - vx) * k, vy + (tvy - vy) * k, vz + (tvz - vz) * k)
                end
            end
        end
    end
end

local function steer(dt: number, px: number, py: number)
    local k = math.min(1, CONFIG.steer * dt)
    local base = clamp(storm.wind, 8, 34) * (0.55 + 0.45 * storm.intensity)
    for i = #pieces, 1, -1 do
        local p = pieces[i]
        p.age += dt
        local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.h, true)
        local gone = not okc or type(x) ~= "number"
        if not gone then
            local dx, dy = x - px, y - py
            gone = p.age > CONFIG.max_age_s or (dx * dx + dy * dy) > CONFIG.max_dist_m * CONFIG.max_dist_m
        end
        if gone then
            delete(p.h)
            owned[p.h] = nil
            table.remove(pieces, i)
        elseif not (p.near and p.age < 1.2) then -- let near-miss shots fly their line first
            local wx, wy = wind_dir(x, y)
            local gust = 0.75 + 0.5 * math.abs(math.sin(clock * 1.7 + p.phase))
            local s = base * gust
            local tvx, tvy = wx * s, wy * s
            local tvz = p.lift * math.sin(clock * 1.3 + p.phase) + 1.0
            local okv, vx, vy, vz = pcall(N, "ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", p.h, -1)
            if okv and type(vx) == "number" then
                local nx = vx + (tvx - vx) * k
                local ny = vy + (tvy - vy) * k
                local nz = vz + (tvz - vz) * k * 0.6
                local sp = math.sqrt(nx * nx + ny * ny + nz * nz)
                if sp > CONFIG.max_speed then
                    local f = CONFIG.max_speed / sp
                    nx, ny, nz = nx * f, ny * f, nz * f
                end
                call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.h, nx, ny, nz)
            end
        end
    end
end

local function push_vehicle(dt: number, ped: string, px: number, py: number)
    if not CONFIG.vehicle_push or storm.intensity < 1 then
        return
    end
    push_t -= dt
    if push_t > 0 then
        return
    end
    push_t = 2 + rand() * 3
    local okv, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if not okv or not exists(veh) then
        return
    end
    local ok, vx, vy, vz = pcall(N, "ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", veh, -1)
    if ok and type(vx) == "number" then
        local wx, wy = wind_dir(px, py)
        local f = CONFIG.vehicle_push_mps * (0.5 + rand())
        call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", veh, vx + wx * f, vy + wy * f, vz)
    end
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

if not vise.native.available() then
    vise.log(TAG .. "natives unavailable here; nothing to do")
    return
end
if vise.native.resolve("VISE::_CREATE_OBJECT") == nil then
    vise.log(TAG .. "this VISE has no VISE::_CREATE_OBJECT; no debris")
    return
end

vise.log(TAG .. "loaded; waiting for Storm Chaser storms")

-- ---------------------------------------------------------------------------
-- Tornado funnel: smoke and dust effects in a spinning cone (the recipe VISE's own
-- sandbox tornado uses: "core" effects veh_engine_smoke_plane for the walls and
-- veh_air_downwash_dirt for the dust at the foot, moved every frame).
-- ---------------------------------------------------------------------------

local FX_ASSET = 0xC27BFEA1 -- joaat("core")
local funnel = {
    on = false,
    -- s: per-emitter scale factor; due: earliest start time; p1-p3/w1-w3: phases and
    -- rates of a slow personal drift, so no two emitters move or puff in step.
    -- ang: the emitter's own angle round the column, advanced by dt * its rate (so a
    -- change of radius never makes it jump).
    fx = {} :: { { h: number, arm: number, lv: number, kind: string, j: number, k: number, miss: number?,
        s: number, due: number, ang: number, ox: number?, oy: number?, tx: number?, ty: number?, p1: number, p2: number, p3: number, w1: number, w2: number, w3: number } },
    arms = 5, levels = 16, dust = 3, debris = 10, cloud = 10, frame = 0,
    smoke = vise.joaat("veh_engine_smoke_plane"),
    dirt = vise.joaat("veh_air_downwash_dirt"),
    ground = 0.0, ground_goal = 0.0, ground_t = 0.0, cx = 0.0, cy = 0.0, zbuf = buffer.create(16), nbuf = buffer.create(16),
    t = 0.0, said = false, range = 1600, ground_said = "", good = false,
}

function funnel.ready(): boolean
    local ok, loaded = pcall(N, "STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", FX_ASSET)
    if ok and loaded == true then
        return true
    end
    pcall(N, "STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", FX_ASSET)
    return false
end

function funnel.start(fx: number, x: number, y: number, z: number, scale: number): number
    pcall(N, "GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", FX_ASSET)
    local ok, h = pcall(N, "GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32",
        fx, x, y, z, 0, 0, 0, scale, false, false, false, false, 0)
    if ok and type(h) == "number" and h > 0 then
        pcall(N, "GRAPHICS::SET_PARTICLE_FX_LOOPED_FAR_CLIP_DIST", "i32,f32->", h, 2500.0)
        -- grey-brown like a dust-laden funnel instead of black engine smoke
        if fx == funnel.smoke then
            pcall(N, "GRAPHICS::SET_PARTICLE_FX_LOOPED_COLOUR", "i32,f32,f32,f32->", h, 0.55, 0.52, 0.48)
        end
        return h
    end
    return 0
end

-- A new emitter entry with its own random scale, start time and drift.
function funnel.entry(arm: number, lv: number, kind: string)
    return {
        h = 0, arm = arm, lv = lv, kind = kind, j = rand(), k = rand(),
        s = 0.85 + 0.3 * rand(), due = 0, ang = rand() * math.pi * 2,
        p1 = rand() * math.pi * 2, p2 = rand() * math.pi * 2, p3 = rand() * math.pi * 2,
        w1 = 0.35 + 0.5 * rand(), w2 = 0.35 + 0.5 * rand(), w3 = 0.5 + 0.7 * rand(),
    }
end

-- The column's slow lean and S-curve at a height share (0 foot .. 1 top).
function funnel.lean(share: number, r0: number): (number, number)
    local lx = r0 * 0.22 * math.sin(share * math.pi) * math.sin(funnel.t * 0.25)
    local ly = r0 * 0.12 * math.sin(share * math.pi * 2) * math.cos(funnel.t * 0.31)
    return lx, ly
end

-- A random point inside a disc of radius rmax, closer to the middle more often
-- (r = rmax * u^1.3: seen side-on the smoke is densest down the axis).
function funnel.pick(rmax: number): (number, number)
    local r = rmax * rand() ^ 1.3
    local a = rand() * math.pi * 2
    return math.cos(a) * r, math.sin(a) * r
end

-- Slow random walk inside a disc of radius R * lim: the emitter heads in a straight
-- line to a random target at its own speed (2.5-4 m/s, enough to keep trailing smoke),
-- and picks a new target when it gets there. Positions are kept as fractions of R so
-- they stay inside the disc as the funnel changes size. With place = true (the
-- emitter is about to (re)start) it jumps to a fresh random point. Returns the offset
-- in metres and its distance from the axis as a fraction of R * lim.
function funnel.wander(e: any, dt: number, R: number, lim: number, place: boolean): (number, number, number)
    local rmax = math.max(R * lim, 1.5)
    if place or e.ox == nil then
        e.ox, e.oy = funnel.pick(1)
        e.tx, e.ty = funnel.pick(1)
    end
    local dx, dy = e.tx - e.ox, e.ty - e.oy
    local d = math.sqrt(dx * dx + dy * dy)
    local step = dt * (2.5 + 1.5 * e.j) / rmax
    if d <= step or d < 1e-4 then
        e.ox, e.oy = e.tx, e.ty
        e.tx, e.ty = funnel.pick(1)
    else
        e.ox += dx / d * step
        e.oy += dy / d * step
    end
    local frac = math.min(1, math.sqrt(e.ox * e.ox + e.oy * e.oy))
    return e.ox * rmax, e.oy * rmax, frac
end

function funnel.stop_all()
    for _, e in ipairs(funnel.fx) do
        if e.h > 0 then
            pcall(N, "GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32->", e.h)
            pcall(N, "GRAPHICS::REMOVE_PARTICLE_FX", "i32->", e.h)
        end
    end
    table.clear(funnel.fx)
    funnel.on = false
    funnel.good = false
end

-- Ground height under the funnel. The probe only works where the map's collision
-- is loaded; otherwise it falls back to the lowest height known (your height on a
-- rooftop would put the funnel's foot in mid-air).
function funnel.ground_at(x: number, y: number, fallback: number): number
    local ok, hit = pcall(N, "MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, 1000.0, funnel.zbuf, funnel.nbuf)
    if ok and hit == true then
        local z = buffer.readf32(funnel.zbuf, 0)
        if z == z and z > -50 and z < 900 then
            funnel.good = true
            if funnel.ground_said == "" then
                funnel.ground_said = "probe"
                vise.log(string.format(TAG .. "tornado ground from the map: %.1f m", z))
            end
            return z
        end
    end
    if funnel.ground_said == "" then
        funnel.ground_said = "fallback"
        vise.log(string.format(TAG .. "tornado ground: no map hit, using %.1f m", fallback))
    end
    return fallback
end

function funnel.tick(dt: number, px: number, py: number, pz: number)
    local want = storm.active and storm.tornado and (clock - heard_at) < 3 and storm.dist < funnel.range
    if not want then
        if funnel.on then
            funnel.stop_all()
        end
        return
    end
    -- The asset check only gates starting new effects: once the funnel is up, a
    -- momentary "not loaded" must not freeze every puff in place for a frame.
    local can_start = funnel.ready()
    if not funnel.on and not can_start then
        return
    end
    funnel.t += dt
    funnel.frame += 1
    -- storm_chaser only sends the storm's centre 4 times a second. Using it raw made
    -- the whole funnel hop ~3 m every 0.25 s (tornadoes drift 11-13 m/s) and stand
    -- still in between, which read as a rhythmic pulse. Dead-reckon from the drift
    -- speed between messages and glide the funnel's own centre after it.
    local age = math.min(clock - heard_at, 0.5)
    local tx, ty = storm.x + storm.vx * age, storm.y + storm.vy * age
    if not funnel.on or (tx - funnel.cx) ^ 2 + (ty - funnel.cy) ^ 2 > 60 * 60 then
        funnel.cx, funnel.cy = tx, ty
    else
        local f = math.min(1, dt * 6)
        funnel.cx += (tx - funnel.cx) * f
        funnel.cy += (ty - funnel.cy) * f
    end
    local cx, cy = funnel.cx, funnel.cy
    funnel.ground_t -= dt
    if funnel.ground_t <= 0 then
        funnel.ground_t = 1
        -- On a probe miss keep the last real ground height rather than guessing.
        local g = funnel.ground_at(cx, cy, if funnel.good then funnel.ground_goal else math.min(pz, storm.z))
        -- A sudden jump up is a rooftop under the funnel, not the ground: ignore it.
        if funnel.on and funnel.good and g > funnel.ground_goal + 15 then
            g = funnel.ground_goal
        end
        funnel.ground_goal = g
        if not funnel.on then
            funnel.ground = g
        end
    end
    -- Ease toward the probed height every frame (it used to jump half-way once a
    -- second, bobbing the whole column up and down at 1 Hz).
    funnel.ground += (funnel.ground_goal - funnel.ground) * math.min(1, dt * 1.5)
    local r0 = storm.eye_radius
    local height = 200 + r0 * 1.5 -- ~270 m for an EF2, ~300 m for an EF4: up into the cloud
    local rb, rt = r0 * 0.08, r0 * 0.6 -- a thin rope at the ground, flaring under the cloud
    if not funnel.on then
        funnel.on = true
        funnel.frame = 0
        for arm = 1, funnel.arms do
            for lv = 1, funnel.levels do
                table.insert(funnel.fx, funnel.entry(arm, lv, "wall"))
            end
        end
        -- a solid core up the middle, so up close you don't see through a hollow cone
        -- (its two sides looked like two tornadoes)
        for lv = 1, funnel.levels do
            table.insert(funnel.fx, funnel.entry(0, lv, "core"))
        end
        for i = 1, funnel.dust do
            table.insert(funnel.fx, funnel.entry(i, 0, "dust"))
        end
        for i = 1, funnel.debris do
            table.insert(funnel.fx, funnel.entry(i, 0, "debris"))
        end
        for i = 1, funnel.cloud do
            table.insert(funnel.fx, funnel.entry(i, 0, "cloud"))
        end
        -- Stagger the starts over ~2.2 s in a shuffled order. Emitters started in the
        -- same frame run their emission cycles in lock-step, so whole levels/arms swelled
        -- and faded together and their puffs stacked into dark beads up the column.
        local n0 = #funnel.fx
        local order = table.create(n0, 0)
        for i = 1, n0 do
            order[i] = i
        end
        for i = n0, 2, -1 do
            local r = math.floor(rand() * i) + 1
            order[i], order[r] = order[r], order[i]
        end
        for slot, idx in ipairs(order) do
            funnel.fx[idx].due = funnel.t + 0.05 + 2.2 * (slot - 1) / n0 + 0.04 * rand()
        end
    end
    local started = 0
    local n = #funnel.fx
    -- Check one effect a frame for having died (cheaper than all of them every frame).
    -- Only a clear "no" counts, and only twice running: a false "dead" used to start a
    -- second copy while the first one stayed behind, unmoved and never removed.
    -- Before restarting, the old handle is stopped and removed so nothing leaks.
    local check = funnel.fx[funnel.frame % n + 1]
    if check.h > 0 then
        local okx, alive = pcall(N, "GRAPHICS::DOES_PARTICLE_FX_LOOPED_EXIST", "i32->b", check.h)
        if okx and (alive == false or alive == 0) then
            check.miss = (check.miss or 0) + 1
            if check.miss >= 2 then
                pcall(N, "GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32->", check.h)
                pcall(N, "GRAPHICS::REMOVE_PARTICLE_FX", "i32->", check.h)
                check.h = 0
                check.miss = 0
                -- restart on its own, a random moment later, never in step with others
                check.due = funnel.t + 0.2 + 0.8 * rand()
            end
        else
            check.miss = 0
        end
    end
    for _, e in ipairs(funnel.fx) do
        -- Every running effect is moved every frame. (Moving half of them on alternate
        -- frames left each emitter parked for two frames and then jumping metres at
        -- the game's ~16-30 fps, so the puffs came out in beating clumps.)
        do
            local x, y, z, scale
            if e.kind == "dust" then
                -- dirt spun up right where the rope touches down
                local a = funnel.t * 2.2 + e.arm * (math.pi * 2 / funnel.dust)
                local r = rb * 1.5
                x, y, z = cx + math.cos(a) * r, cy + math.sin(a) * r, funnel.ground + 0.5
                scale = 2 -- small: the dirt effect sprays leaves, and a lot of them
            elseif e.kind == "core" then
                -- the dense middle of the column: wanders inside the inner third
                local share = (e.lv - 1) / (funnel.levels - 1)
                local R = rb + (rt - rb) * share ^ 2.2
                local band = (height + 6) / funnel.levels
                local ox, oy, frac = funnel.wander(e, dt, R, 0.35, e.h <= 0)
                local lx, ly = funnel.lean(share, r0)
                local spin = funnel.t * 0.12
                local cs, sn = math.cos(spin), math.sin(spin)
                x = cx + lx + ox * cs - oy * sn
                y = cy + ly + ox * sn + oy * cs
                z = funnel.ground - 6 + share * (height + 6) + (e.k - 0.5) * band * 1.2 + math.sin(funnel.t * e.w3 + e.p3) * band * 0.35
                scale = (9 + 14 * share ^ 1.2) * (1.1 - 0.2 * frac)
            elseif e.kind == "debris" then
                -- a wider debris cloud churning round the base. It wanders like the wall
                -- puffs (a fast orbit here painted a ring whose two sides stood either
                -- side of the rope as two dark feet).
                local ox, oy = funnel.wander(e, dt, r0, 0.35, e.h <= 0)
                local spin = funnel.t * 0.12
                local cs, sn = math.cos(spin), math.sin(spin)
                x = cx + ox * cs - oy * sn
                y = cy + ox * sn + oy * cs
                z = funnel.ground + 1 + 8 * e.j + 3 * math.sin(funnel.t * 1.1 + e.arm)
                scale = 6 + 4 * e.k
            elseif e.kind == "cloud" then
                -- the wall cloud: a wide, slowly turning lowering the funnel hangs from.
                -- A filled disc round the funnel's top, not a ring: the old ring (1.6-3.4
                -- eye radii out) had a hole over the funnel, and from close by its left and
                -- right sides hung either side of the funnel top as two dark masses.
                local r = r0 * (0.25 + 2.0 * math.sqrt(e.k))
                e.ang += dt * math.max(0.12, 2 / r)
                local a = e.ang + e.arm * (math.pi * 2 / funnel.cloud)
                x, y, z = cx + math.cos(a) * r, cy + math.sin(a) * r, funnel.ground + height - 10 + 25 * e.j
                scale = 18 + 8 * e.j
            else
                local share = (e.lv - 1) / (funnel.levels - 1) -- 0 at the foot, 1 at the top
                -- No orbits. Every looped smoke emitter leaves its smoke along the path it
                -- moves on, so an emitter circling the axis painted a ring of smoke, and a
                -- ring seen side-on is densest at its left and right ends. Two fixes that
                -- only changed the orbit radii and speeds still gave two edge columns.
                -- Now each emitter wanders slowly in straight lines between random points
                -- inside the level's disc (picked closer to the middle more often), so
                -- its trail is a scatter of short chords: densest down the middle, no
                -- edges. The whole pattern turns very slowly (one turn in ~50 s) to hint
                -- at rotation without painting rings.
                local R = rb + (rt - rb) * share ^ 2.2
                local ox, oy, frac = funnel.wander(e, dt, R, 0.9, e.h <= 0)
                local lx, ly = funnel.lean(share, r0)
                local spin = funnel.t * 0.12 + e.lv * 0.4
                local cs, sn = math.cos(spin), math.sin(spin)
                x = cx + lx + ox * cs - oy * sn
                y = cy + ly + ox * sn + oy * cs
                -- starts a little below the ground so the rope always meets it
                local band = (height + 6) / funnel.levels
                z = funnel.ground - 6 + share * (height + 6) + (e.k - 0.5) * band * 1.4 + math.sin(funnel.t * e.w3 + e.p3 + e.lv) * 3
                -- bigger puffs near the axis, smaller toward the edge
                scale = (8 + 12 * share ^ 1.2) * (1.15 - 0.35 * frac)
            end
            -- a slow personal drift of +-1.5 m (more vertically) on every emitter so puffs
            -- from neighbours never land on the same spot in the same rhythm
            if e.kind ~= "dust" then
                x += math.sin(funnel.t * e.w1 + e.p1) * 1.5
                y += math.sin(funnel.t * e.w2 + e.p2) * 1.5
                z += math.sin(funnel.t * e.w3 * 0.7 + e.p2 + e.p3) * 2
            end
            scale *= e.s
            if e.h <= 0 then
                if can_start and started < 3 and funnel.t >= e.due then -- a few new ones a frame, staggered
                    e.h = funnel.start(if e.kind == "dust" then funnel.dirt else funnel.smoke, x, y, z, scale)
                    started += 1
                end
            else
                pcall(N, "GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", e.h, x, y, z, 0, 0, 0)
            end
        end
    end
    if not funnel.said then
        local live = 0
        for _, e in ipairs(funnel.fx) do
            if e.h > 0 then
                live += 1
            end
        end
        if live > 0 and (live == #funnel.fx or funnel.t > 5) then
            funnel.said = true
            vise.log(string.format(TAG .. "tornado funnel: %d of %d effects running", live, #funnel.fx))
        end
    end
end

local was_on = false

local function tick(dt: number)
    dt = clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    clock += dt
    if #reap > 0 then
        reap_tick(dt)
    end
    if #doomed > 0 then
        retry_deletes()
    end
    Perf.mark(prof, "cleanup")
    do
        local _, fx, fy, fz = player_pos()
        if fx ~= 0 or fy ~= 0 then
            funnel.tick(dt, fx, fy, fz)
        end
    end
    Perf.mark(prof, "funnel")

    -- No word from storm_chaser for 3 s counts as no storm.
    local heard = storm.active and (clock - heard_at) < 3
    local on, warm
    if storm.tornado then
        on = heard and storm.dist < CONFIG.tornado_range_m
        warm = heard and storm.dist < CONFIG.tornado_range_m * 1.6
    else
        on = heard and storm.intensity >= CONFIG.start_intensity
        warm = heard and storm.intensity >= CONFIG.start_intensity * 0.6
    end

    if not on then
        if was_on then
            was_on = false
            clear_all()
        end
        if not warm then
            request_models(false)
        end
        if warm then
            check_models()
            request_models(true)
        end
        return
    end

    local ped, px, py, pz = player_pos()
    if ped == nil then
        return
    end

    if not was_on then
        was_on = true
        check_models()
        request_models(true)
        if not summary_logged then
            summary_logged = true
            local ready = 0
            for _, m in ipairs(usable) do
                if loaded(m.hash) then
                    ready += 1
                end
            end
            vise.log(string.format(TAG .. "debris on: %d of %d models usable, %d loaded so far", #usable, #MODELS, ready))
        end
    end

    spawn_t -= dt
    if spawn_t <= 0 then
        spawn_t = if storm.tornado then CONFIG.tornado_spawn_every_s else CONFIG.spawn_every_s
        try_spawn(px, py, pz)
        Perf.mark(prof, "spawn")
    end
    find_pending(dt, px, py, pz)
    Perf.mark(prof, "find")
    if storm.tornado then
        steer_tornado(dt, px, py, pz)
    else
        steer(dt, px, py)
        push_vehicle(dt, ped :: string, px, py)
    end
    Perf.mark(prof, "steer")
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
    funnel.stop_all()
    clear_all()
    request_models(false)
    if made > 0 or lost > 0 then
        vise.log(string.format(TAG .. "unloaded: %d pieces made, %d not found, %d refused", made, lost, refused))
    end
end)
