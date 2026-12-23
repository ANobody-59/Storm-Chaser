--!strict
-- STORM DANGER for the Storm Chaser mod (GTA VI 1.0.2.1, VISE)
--
-- Makes the eye wall dangerous. Follows the storm through the
-- "storm_chaser:state" event that storm_chaser.luau broadcasts.
--
--   * Wind: the storm's winds (counter-clockwise around the centre, like the
--     debris) push your vehicle sideways, harder in the eye wall, with gusts.
--   * Big gusts: every few seconds in the eye wall a gust slams in: a hard
--     sideways shove in a vehicle, and on foot it can knock you off your feet.
--   * Lightning: in the core and eye wall, bolts sometimes hit your vehicle
--     (engine damage, a stall, flickering lights) or land right next to you.
--   * Camera shake and controller rumble that build as you get closer.
--
-- Emits "storm_danger:event" { kind = "gust" | "knockdown" | "vehicle_hit" |
-- "near_miss", detail } so the stream chat can react.
--
-- Every effect has a switch in CONFIG. Natives are pcall'd; each failure is
-- logged once with "storm_danger: ".

local CONFIG = {
    wind_push_vehicle = true,
    wind_push_foot = true,
    knockdowns = true,
    lightning_hits = false,    -- off: bolts aimed at the player (vehicle hits / near misses)
    camera_shake = true,
    rumble = true,

    vehicle_push = 1.6,        -- m/s^2 of sideways wind push at full intensity (moving vehicles only)
    vehicle_push_min_speed = 4, -- below this (m/s) a vehicle's tyres hold: no wind push at all
    foot_slow = 0.55,          -- on foot your walk/run slows to this in the eye wall (no pushing)
    knockdown_cooldown = 14,   -- at least this many seconds between ANY two knockdowns of the player
    getup_s = 3,               -- and you must have been back on your feet this long first
    knockdown_up = 0.6,        -- m/s upward in a player knockdown (a shove over, not a launch)
    gust_every = { 6, 14 },    -- seconds between big gusts in the eye wall
    gust_length = 1.4,         -- seconds a big gust lasts
    gust_kick_vehicle = 5.5,   -- m/s sideways kick to a vehicle at a gust's peak
    knockdown_chance_eye = 0.55,
    knockdown_chance_core = 0.15,
    knockdown_kick = 6.0,      -- m/s along the wind when knocked down
    lightning_every = { 18, 40 }, -- seconds between bolts aimed at you (core/eye)
    engine_damage = 0.22,      -- engine health lost per vehicle hit (0..1 scale)
    stall_seconds = 2.5,
    max_shake = 1.4,           -- camera shake amplitude in the eye wall

    -- Tornadoes (EF2 / EF4 storms)
    tornado_pull = true,       -- suction toward the funnel and spin around it
    tornado_lift = true,       -- vehicles and people inside the funnel get lifted
    -- Peds and cars come from the game's nearby lists (asking for "any car" by
    -- model 0 crashed the game on 1.0.2.1, so that's not used).
    tornado_grab_traffic = true, -- other peds and cars near the funnel get picked up and thrown
    suction_range = 2.5,       -- suction reaches this many funnel radii out
    suction = 7.0,             -- m/s^2 inward at the funnel's edge
    spin = 9.0,                -- m/s^2 around the funnel at its edge
    lift = 14.0,               -- m/s^2 upward in the funnel (gravity is 9.8)
    max_lift_m = 45,           -- above this the funnel throws things out
    max_grabbed = 24,
    -- On foot near a tornado: knocked over (shared knockdown cooldown above). Only right
    -- in the funnel's core do you get one real toss, at most once per toss_cooldown.
    tornado_toss = true,
    tornado_toss_core = 0.4,   -- inside this share of the funnel radius
    tornado_toss_up = 6.0,     -- m/s upward for that one toss
    tornado_toss_cooldown = 60,
    -- The ride (on foot, in the core): picked up and spun round the funnel by a few lifts
    -- (never every frame), then flung out of its side ONCE. No new ride until you've been
    -- clear of the funnel for ride_clear_s AND ride_cooldown has passed, so it can't loop.
    -- You can't be hurt from the pickup until ride_safe_s after the fling (landing included).
    ride_pulses = 4,           -- lifts before the fling
    ride_every = 0.7,          -- seconds between lifts
    ride_up = 9.0,             -- m/s up per lift (none above ride_max_m)
    ride_spin = 9.0,           -- m/s round the funnel per lift
    ride_max_m = 25,           -- no more lift above this height over the ground
    ride_fling = 16.0,         -- m/s out of the side at the end
    ride_safe_s = 6,           -- seconds you can't be hurt after the fling
    ride_cooldown = 45,        -- seconds after a fling before the next ride
    ride_clear_s = 4,          -- seconds you must spend clear of the funnel before the next ride
}

local TAG = "storm_danger: "
local N = vise.native.call
local Perf = require("storm_perf") -- frame-time logging (off unless switched on there)
local prof = Perf.new(TAG)

local HAND_SHAKE = 0xEC6AA82D - 0x100000000 -- joaat("HAND_SHAKE") as a signed i32
local RAGDOLL_EXPLOSION = 0xDD91088F         -- ragdoll type "explosion" (NPCs)
-- The player falls over with a plain ragdoll: "explosion" plays the blast reaction,
-- which flung the player high into the air on every knockdown.
local PLAYER_RAGDOLLS = { 0x4349E22B, RAGDOLL_EXPLOSION } -- "relax" (limp fall), fallback. Not "script" (0xE7A8CDF1): it T-poses the player.

-- ---------------------------------------------------------------------------

local warned: { [string]: boolean } = {}
local function warn_once(key: string, msg: string)
    if not warned[key] then
        warned[key] = true
        vise.log(TAG .. msg)
    end
end

local function call(key: string, name: string, sig: string, ...): (boolean, any, any, any)
    local ok, a, b, c = pcall(N, name, sig, ...)
    if not ok then
        warn_once(key, name .. " failed: " .. tostring(a))
    end
    return ok, a, b, c
end

local seed = 0x51F15EED
local function rand(): number
    return math.random()
end

local function between(r: { number }): number
    return r[1] + (r[2] - r[1]) * rand()
end

local function clamp(v: number, lo: number, hi: number): number
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function emit(kind: string, detail: string)
    pcall(vise.events.emit, "storm_danger:event", { kind = kind, detail = detail })
    vise.log(TAG .. kind .. ": " .. detail)
end

-- ---------------------------------------------------------------------------
-- Storm state from storm_chaser.luau
-- ---------------------------------------------------------------------------

local storm = { active = false, x = 0.0, y = 0.0, intensity = 0.0, wind = 0.0, zone = "", seen = 0.0, in_chase = false, chase_wind = 1.0,
    tornado = false, funnel = 45.0 }

vise.events.on("storm_chaser:state", function(s: any)
    if type(s) ~= "table" then
        return
    end
    storm.active = s.active == true
    storm.x = tonumber(s.x) or 0
    storm.y = tonumber(s.y) or 0
    storm.intensity = tonumber(s.intensity) or 0
    storm.wind = tonumber(s.wind) or 0
    storm.zone = tostring(s.zone or "")
    storm.in_chase = s.in_chase_vehicle == true
    storm.chase_wind = tonumber(s.chase_wind) or 1
    storm.tornado = s.tornado == true
    storm.funnel = tonumber(s.eye_radius) or 45
    storm.seen = 0
end)

-- ---------------------------------------------------------------------------
-- Effects
-- ---------------------------------------------------------------------------

local gust_timer = between(CONFIG.gust_every)
local gust_left = 0.0
local gust_hit_done = false
local bolt_timer = between(CONFIG.lightning_every)
local stall_left = 0.0
local stalled_vehicle: string? = nil
local flicker_left = 0.0
local shaking = false
local shake_check = 0
local ragdoll_form: string? = nil -- which call form worked ("buf" or "u64")
local clock_t = 0.0

-- Wind direction at the player: around the centre (counter-clockwise), a bit inward.
local function wind_dir(px: number, py: number): (number, number)
    local rx, ry = px - storm.x, py - storm.y
    local len = math.sqrt(rx * rx + ry * ry)
    if len < 1 then
        return 1, 0
    end
    rx, ry = rx / len, ry / len
    local wx, wy = -ry * 0.85 - rx * 0.15, rx * 0.85 - ry * 0.15
    local wl = math.sqrt(wx * wx + wy * wy)
    return wx / wl, wy / wl
end

local function push(entity: string, ax: number, ay: number, az: number)
    local ok, vx, vy, vz = call("getvel", "ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", entity, -1)
    if not ok or type(vx) ~= "number" then
        return
    end
    call("setvel", "ENTITY::SET_ENTITY_VELOCITY", "h,v3->", entity, vx + ax, vy + ay, vz + az)
end

local function rumble(ms: number, strength: number)
    if CONFIG.rumble then
        call("rumble", "PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, math.floor(ms), math.floor(clamp(strength, 0, 1) * 255))
    end
end

local function set_shake(amp: number)
    if not CONFIG.camera_shake then
        return
    end
    if amp <= 0.05 then
        if shaking then
            shaking = false
            call("shake_stop", "CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", false)
        end
        return
    end
    -- (Re)start the shake if the game dropped it (camera change, cutscene).
    shake_check -= 1
    if not shaking or shake_check <= 0 then
        shake_check = 30
        local okq, still = pcall(N, "CAMERA::IS_GAMEPLAY_CAM_SHAKING", "->b")
        if not shaking or (okq and still == false) then
            shaking = true
            call("shake", "CAMERA::SHAKE_GAMEPLAY_CAM", "i32,f32->", HAND_SHAKE, amp)
        end
    end
    call("shake_amp", "CAMERA::SET_GAMEPLAY_CAM_SHAKE_AMPLITUDE", "f32->", amp)
end

-- Knock the player off their feet. 1.0.2.1 replaced SET_PED_TO_RAGDOLL with
-- PED::_REQUEST_RAGDOLL_FOR_PED, which takes a ragdoll request whose first
-- field is the ragdoll type; try a request block first, then the bare type.
local function ragdoll_request(ped: string, rtype: number, max_ms: number): boolean
    -- RagdollParams is bigger than the first 16 bytes (+0x50 explosion param, +0x70
    -- source entity): hand over a zeroed block that covers all of it.
    local req = buffer.create(0x90)
    buffer.writeu32(req, 0, rtype)
    buffer.writei32(req, 4, 1000)
    buffer.writei32(req, 8, max_ms)
    buffer.writei32(req, 12, 0)
    local ok, took = pcall(N, "PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", ped, req)
    return ok and took == true
end

local player_ragdoll = 1 -- index into PLAYER_RAGDOLLS of the type that works
local said_ptype = false

local function knock_down(ped: string, wx: number, wy: number, is_player: boolean?): boolean
    local took = false
    if is_player then
        while player_ragdoll <= #PLAYER_RAGDOLLS do
            took = ragdoll_request(ped, PLAYER_RAGDOLLS[player_ragdoll], 2500)
            if took then
                if not said_ptype then
                    said_ptype = true
                    vise.log(string.format(TAG .. "player ragdoll type 0x%08X", PLAYER_RAGDOLLS[player_ragdoll]))
                end
                break
            end
            player_ragdoll += 1
        end
        if not took then
            player_ragdoll = 1
        end
    else
        took = ragdoll_request(ped, RAGDOLL_EXPLOSION, 3000)
    end
    if took then
        ragdoll_form = "buf"
    else
        warn_once("ragdoll", "ragdoll request not taken; knockdowns are shoves only")
    end
    -- One shove (never repeated while down): sideways for the player, a hop for NPCs.
    push(ped, wx * CONFIG.knockdown_kick, wy * CONFIG.knockdown_kick, if is_player then CONFIG.knockdown_up else 2.0)
    local okr, rag = pcall(N, "PED::IS_PED_RAGDOLL", "h->b", ped)
    return took or (okr and rag == true)
end

local function lightning_at(x: number, y: number, z: number)
    local ok = pcall(N, "MISC::_FORCE_LIGHTNING_STRIKE_AT_COORDS", "v3->", x, y, z)
    if not ok then
        call("flash", "MISC::FORCE_LIGHTNING_FLASH", "->")
    end
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

if not vise.native.available() then
    vise.log(TAG .. "natives unavailable here; nothing to do")
    return
end
vise.log(TAG .. "loaded; the eye wall bites now")

-- ---------------------------------------------------------------------------
-- Tornado: suction, spin and lift around the funnel, and traffic thrown about
-- ---------------------------------------------------------------------------

local ground_z = 0.0 -- your height when last outside the funnel
type Grabbed = { h: string, t: number, ground: number, thrown: boolean, is_ped: boolean, pulse: number, air: boolean }
local said_grab = false
local said_nearby: { [string]: boolean } = {}
local grab_diag_t = 0.0
local grabbed: { Grabbed } = {}
local grab_t = 0.0
local lifted_said = false
local toss_cool = 0.0 -- seconds until the funnel core can toss you again on foot
-- The tornado ride (see CONFIG.ride_*): one at a time, never looping.
local ride = { on = false, t = 0.0, pulses = 0, next = 0.0, safe = 0.0, cool = 0.0, clear = 99.0, ped = nil :: string?, shielded = false }
local knock_cool = 0.0 -- seconds until anything can knock you down again (gust, funnel, bolt)
local stand_t = 0.0 -- seconds you've been on your feet (not ragdolled) since the last fall
local foot_slowed = false -- we've slowed your walk (put back when the wind drops)

-- Whether the player may be knocked over now: off cooldown and properly back up.
local function can_knock(): boolean
    return CONFIG.knockdowns and knock_cool <= 0 and stand_t >= CONFIG.getup_s
end

local function knocked()
    knock_cool = CONFIG.knockdown_cooldown
    stand_t = 0
end

-- Velocity change around the funnel for something at (x, y, z): inward, around
-- (counter-clockwise) and up, scaled by how close it is. hold: 1 = full effect.
local function funnel_push(x: number, y: number, z: number, ground: number, hold: number, dt: number): (number, number, number, number)
    local dx, dy = x - storm.x, y - storm.y
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    local r0 = storm.funnel
    local reach = r0 * CONFIG.suction_range
    if d > reach then
        return 0, 0, 0, d
    end
    local f = 1 - (d - r0) / (reach - r0) -- 0 at the edge of reach, 1 at the funnel wall
    f = clamp(f, 0, 1)
    local ix, iy = -dx / d, -dy / d
    local tx, ty = -dy / d, dx / d
    local inside = d < r0
    local pull = CONFIG.suction * f * (if inside then 0.3 else 1)
    local spin = CONFIG.spin * (if inside then 1.6 else f)
    local up = 0.0
    if inside and CONFIG.tornado_lift and z - ground < CONFIG.max_lift_m then
        up = CONFIG.lift * (0.6 + 0.4 * (1 - d / r0))
    end
    local k = hold * dt
    return (ix * pull + tx * spin) * k, (iy * pull + ty * spin) * k, up * k, d
end

-- The game's own lists of peds and vehicles near you (what VISE's sandbox tornado
-- uses). Each comes back as a managed array: +0x10 count, 16-byte handles from +0x28.
local function nearby(native: string, ped: string): { string }
    local out: { string } = {}
    local cell = buffer.create(64)
    local ok = if native == "PED::GET_PED_NEARBY_PEDS"
        then pcall(N, native, "h,buf,i32->", ped, cell, -1)
        else pcall(N, native, "h,buf->", ped, cell)
    if not ok then
        warn_once(native, native .. " failed; nothing picked up")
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
    -- Count: +0x08 in this game (checked in the log; +0x10 holds the capacity).
    local count = buffer.readu32(head, 0x08)
    if count > 128 then
        count = buffer.readu32(head, 0x10)
    end
    if not said_nearby[native] then
        said_nearby[native] = true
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

-- (Looking vehicles up by model around the funnel crashed the game the same way
-- "any model" did, so only the game's nearby lists are used: yours, plus those of
-- peds standing near the funnel, which reach parked cars around them.)

-- The player's ped never goes in the grab list (a handle that compares unequal,
-- e.g. after a character swap, is caught by asking the game).
local function is_a_player(h: string): boolean
    local ok, yes = pcall(N, "PED::IS_PED_A_PLAYER", "h->b", h)
    return not ok or yes ~= false
end

local function grab_traffic(dt: number, player_veh: string?, pz: number, ped: string)
    -- Twice a second, pick up peds and cars that are inside or right at the funnel.
    grab_t -= dt
    if grab_t <= 0 and #grabbed < CONFIG.max_grabbed then
        grab_t = 0.5
        local reach = storm.funnel * 2.0 -- caught out here, then sucked into the funnel
        grab_diag_t -= 0.5
        local near_peds = nearby("PED::GET_PED_NEARBY_PEDS", ped)
        local extra: { string } = {}
        local asked = 0
        for _, p in ipairs(near_peds) do
            if asked >= 4 then
                break
            end
            local okp, qx, qy = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", p, true)
            if okp and type(qx) == "number" and (qx - storm.x) ^ 2 + (qy - storm.y) ^ 2 < (reach * 1.5) ^ 2 then
                asked += 1
                for _, v in ipairs(nearby("PED::GET_PED_NEARBY_VEHICLES", p)) do
                    table.insert(extra, v)
                end
            end
        end
        local lists = { { nearby("PED::GET_PED_NEARBY_VEHICLES", ped), false }, { near_peds, true }, { extra, false } }
        if grab_diag_t <= 0 then
            grab_diag_t = 5
            local best, high = 1e9, -1e9
            for _, list in ipairs(lists) do
                for _, h in ipairs(list[1] :: { string }) do
                    local okz, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                    if okz and type(ex) == "number" then
                        best = math.min(best, math.sqrt((ex - storm.x) ^ 2 + (ey - storm.y) ^ 2))
                        if not (list[2] :: boolean) then
                            high = math.max(high, ez - pz)
                        end
                    end
                end
            end
            vise.log(string.format(TAG .. "tornado nearby: %d vehicles (highest %.0f m above you), %d peds, %d more from peds by the funnel, closest %.0f m from the funnel (reach %.0f m), %d caught",
                #(lists[1][1] :: { string }), high, #(lists[2][1] :: { string }), #(lists[3][1] :: { string }), best, reach, #grabbed))
        end
        for _, list in ipairs(lists) do
            for _, h in ipairs(list[1] :: { string }) do
                if #grabbed >= CONFIG.max_grabbed then
                    break
                end
                local is_player = h == ped or ((list[2] :: boolean) and is_a_player(h))
                if h ~= player_veh and not is_player then
                    local known = false
                    for _, g in ipairs(grabbed) do
                        if g.h == h then
                            known = true
                            break
                        end
                    end
                    local okz, ex, ey, ez = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                    if not known and okz and type(ex) == "number" then
                        local dx, dy = ex - storm.x, ey - storm.y
                        if dx * dx + dy * dy < reach * reach then
                            local air = not (list[2] :: boolean) and ez - pz > 15 -- a helicopter or plane
                            local base = if air then pz else ez
                            table.insert(grabbed, { h = h, t = 0, ground = base, thrown = false, is_ped = list[2] :: boolean, pulse = 0, air = air })
                            if air then
                                vise.log(string.format(TAG .. "tornado caught an aircraft %.0f m up", ez - pz))
                            end
                            if not said_grab then
                                said_grab = true
                                vise.log(TAG .. "tornado picked up a " .. (if list[2] then "ped" else "vehicle"))
                            end
                        end
                    end
                end
            end
        end
    end
    for i = #grabbed, 1, -1 do
        local g = grabbed[i]
        g.t += dt
        local okc, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", g.h, true)
        if not okc or type(x) ~= "number" or g.t > 20 or g.h == ped then
            table.remove(grabbed, i) -- (never the player, even after a character swap)
        elseif g.is_ped then
            -- Peds: ragdolled, then kicked up and round every 0.8 s while in the funnel
            -- (never every frame: that crashed the game on the player).
            g.pulse -= dt
            local dx, dy = x - storm.x, y - storm.y
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            if d > storm.funnel * CONFIG.suction_range or g.t > 12 then
                table.remove(grabbed, i)
            elseif g.pulse <= 0 then
                g.pulse = 0.8
                local tx, ty = -dy / d, dx / d
                knock_down(g.h, tx, ty)
                local up = if z - g.ground < CONFIG.max_lift_m then 9 else 0
                push(g.h, tx * 8 - dx / d * 2, ty * 8 - dy / d * 2, up)
            end
        elseif g.air then
            -- Helicopters: whipped round the funnel, rolled over and dragged down.
            local dx, dy = x - storm.x, y - storm.y
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            if d > storm.funnel * CONFIG.suction_range * 1.5 or g.t > 15 then
                table.remove(grabbed, i)
            else
                local tx, ty = -dy / d, dx / d
                local k = dt * 1.6
                push(g.h, (tx * CONFIG.spin * 1.5 - dx / d * CONFIG.suction) * k, (ty * CONFIG.spin * 1.5 - dy / d * CONFIG.suction) * k, -6 * k)
                g.pulse -= dt
                if g.pulse <= 0 then
                    g.pulse = 0.7
                    pcall(N, "ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", g.h, (rand() - 0.5) * 3, (rand() - 0.5) * 3, 2.5)
                end
            end
        elseif not g.thrown then
            local ax, ay, az, d = funnel_push(x, y, z, g.ground, 1.3, dt)
            if d > storm.funnel * CONFIG.suction_range then
                table.remove(grabbed, i)
            elseif z - g.ground >= CONFIG.max_lift_m * 0.8 then
                -- Thrown out of the side of the funnel.
                g.thrown = true
                local dx, dy = x - storm.x, y - storm.y
                local l = math.max(1, math.sqrt(dx * dx + dy * dy))
                push(g.h, dx / l * 22 - dy / l * 10, dy / l * 22 + dx / l * 10, 4)
                pcall(N, "ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", g.h, (rand() - 0.5) * 4, (rand() - 0.5) * 4, (rand() - 0.5) * 4)
            else
                push(g.h, ax, ay, az)
                if az > 0 and rand() < 0.05 then
                    pcall(N, "ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", g.h, (rand() - 0.5) * 2, (rand() - 0.5) * 2, 1.5)
                end
            end
        end
    end
end

local function ride_shield(ped: string?, on: boolean)
    if ped ~= nil and vise.native.handle_valid(ped) then
        pcall(N, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, on)
    end
    ride.shielded = on
end

-- Ends the ride (if one is on) without a fling: tornado gone, you got in a vehicle, etc.
local function ride_stop(why: string)
    if ride.on then
        ride.on = false
        ride.safe = CONFIG.ride_safe_s
        ride.cool = CONFIG.ride_cooldown
        ride.clear = 0
        emit("knockdown", "tornado ride ended: " .. why)
    end
end

-- Runs every tick, storm or no storm: timers, and the shield comes off on time.
local function ride_tick(dt: number)
    ride.cool = math.max(0, ride.cool - dt)
    if ride.on then
        ride.t += dt
        if ride.t > 8 then
            ride_stop("took too long")
        end
    elseif ride.safe > 0 then
        ride.safe -= dt
        if ride.safe <= 0 and ride.shielded then
            ride_shield(ride.ped, false)
        end
    end
end

local function tornado_tick(dt: number, ped: string, veh: string?, px: number, py: number, pz: number)
    if not CONFIG.tornado_pull then
        return
    end
    local dx, dy = px - storm.x, py - storm.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d > storm.funnel * 1.1 then
        ground_z = pz
        lifted_said = false
    end
    if CONFIG.tornado_grab_traffic and d < 500 then
        grab_traffic(dt, veh, pz, ped)
    elseif #grabbed > 0 then
        table.clear(grabbed)
    end
    if d > storm.funnel * 1.3 then
        ride.clear += dt
    elseif not ride.on and ride.safe <= 0 then
        ride.clear = 0
    end
    if veh ~= nil then
        ride_stop("in a vehicle")
        local hold = if storm.in_chase then storm.chase_wind else 1
        local ax, ay, az = funnel_push(px, py, pz, ground_z, hold, dt)
        push(veh, ax, ay, az)
        if az > 0 and not lifted_said and pz - ground_z > 3 then
            lifted_said = true
            rumble(1500, 1)
            emit("lifted", string.format("vehicle %.0f m up", pz - ground_z))
        end
    else
        -- On foot: never touch your velocity while you're ragdolled (doing that every
        -- frame crashed the game). Near the funnel you get knocked over now and then
        -- (shared knockdown cooldown, and only once you're back up); only right in the
        -- core do you get one real toss, at most every tornado_toss_cooldown seconds.
        local ax, ay, _, pd = funnel_push(px, py, pz, ground_z, 0.8, dt)
        toss_cool = math.max(0, toss_cool - dt)
        local tx, ty = -dy / math.max(d, 1), dx / math.max(d, 1)
        if ride.on then
            -- Up and round: a lift every ride_every s (never every frame), then one fling.
            ride.next -= dt
            if ride.next <= 0 then
                if ride.pulses < CONFIG.ride_pulses then
                    ride.pulses += 1
                    ride.next = CONFIG.ride_every
                    local up = if pz - ground_z < CONFIG.ride_max_m then CONFIG.ride_up else 0.5
                    local il = math.max(d, 1)
                    knock_down(ped, tx, ty, true) -- keeps the ragdoll going ("relax", never "script")
                    push(ped, tx * CONFIG.ride_spin - dx / il * 2, ty * CONFIG.ride_spin - dy / il * 2, up)
                    rumble(700, 0.8)
                else
                    local il = math.max(d, 1)
                    local ox, oy = dx / il, dy / il
                    push(ped, ox * CONFIG.ride_fling + tx * 8, oy * CONFIG.ride_fling + ty * 8, 5)
                    rumble(1500, 1)
                    ride.on = false
                    ride.safe = CONFIG.ride_safe_s
                    ride.cool = CONFIG.ride_cooldown
                    ride.clear = 0
                    knocked()
                    emit("knockdown", "flung out of the funnel")
                end
            end
            return -- nothing else knocks you about during the ride
        end
        if pd < storm.funnel * CONFIG.suction_range and can_knock() then
            if CONFIG.tornado_toss and CONFIG.tornado_lift and pd < storm.funnel * CONFIG.tornado_toss_core
                and ride.cool <= 0 and ride.clear >= CONFIG.ride_clear_s and ride.safe <= 0 then
                -- Picked up: the ride starts (one at a time; see CONFIG.ride_*).
                ride.on, ride.t, ride.pulses, ride.next, ride.ped = true, 0, 0, 0, ped
                ride_shield(ped, true)
                knocked()
                emit("knockdown", "picked up by the funnel")
            elseif pd < storm.funnel or rand() < dt * 0.15 then
                -- In the funnel: over you go. Outside it the suction trips you now and then.
                knocked()
                local il = math.max(1e-3, math.sqrt(ax * ax + ay * ay))
                local kx, ky = if pd < storm.funnel then tx else ax / il, if pd < storm.funnel then ty else ay / il
                knock_down(ped, kx, ky, true)
                rumble(900, 1)
                emit("knockdown", if pd < storm.funnel then "knocked over by the funnel" else "pulled toward the funnel")
            end
        end
    end
end

local function tick(dt: number)
    dt = clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    storm.seen += dt
    clock_t += dt
    if storm.seen > 3 then
        storm.active = false -- storm_chaser stopped talking (unloaded or paused)
    end

    -- Recover a stalled engine even after the storm ends.
    if stall_left > 0 then
        stall_left -= dt
        if stall_left <= 0 and stalled_vehicle ~= nil then
            call("engine_on", "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", stalled_vehicle, true, false, false)
            stalled_vehicle = nil
        end
    end
    if flicker_left > 0 then
        flicker_left -= dt
        if stalled_vehicle ~= nil then
            local on = math.floor(flicker_left * 9) % 2 == 0
            call("lights", "VEHICLE::SET_VEHICLE_LIGHTS", "h,i32->", stalled_vehicle, if on then 2 else 1)
            if flicker_left <= 0 then
                call("lights", "VEHICLE::SET_VEHICLE_LIGHTS", "h,i32->", stalled_vehicle, 0)
            end
        end
    end

    ride_tick(dt)
    local I = if storm.active then storm.intensity else 0
    if I <= 0.02 then
        ride_stop("the storm is gone")
        ride.clear = 99
        set_shake(0)
        gust_left = 0
        if foot_slowed then
            foot_slowed = false
            local okp0, p0 = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
            if okp0 and vise.native.handle_valid(p0) then
                pcall(N, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", p0, 1.0)
            end
        end
        return
    end

    local okp, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or not vise.native.handle_valid(ped) then
        return
    end
    local okd, dead = pcall(N, "PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true)
    if okd and dead then
        set_shake(0)
        return
    end
    local okc, px, py, pz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not okc or type(px) ~= "number" then
        return
    end
    local okv, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    local in_vehicle = okv and vise.native.handle_valid(veh)
    local wx, wy = wind_dir(px, py)
    local eye = I >= 0.95
    -- Time back on your feet since the last fall (no knockdown while down or getting up).
    local okrg, ragnow = pcall(N, "PED::IS_PED_RAGDOLL", "h->b", ped)
    if in_vehicle or not (okrg and ragnow == true) then
        stand_t += dt
    else
        stand_t = 0
    end

    Perf.mark(prof, "player")
    -- Big gusts (eye wall; rarer and weaker in the core).
    local gust = 0.0
    if I >= 0.4 then
        gust_timer -= dt * (if eye then 1 else 0.35)
        if gust_timer <= 0 and gust_left <= 0 then
            gust_left = CONFIG.gust_length
            gust_hit_done = false
            gust_timer = between(CONFIG.gust_every)
            rumble(900, I)
            emit("gust", string.format("%s, intensity %.2f", if in_vehicle then "vehicle" else "on foot", I))
        end
    end
    if gust_left > 0 then
        gust_left -= dt
        local t = 1 - gust_left / CONFIG.gust_length
        gust = math.sin(t * math.pi) -- 0 -> 1 -> 0
    end
    local breeze = 0.55 + 0.45 * math.abs(math.sin(clock_t * 0.7 + px * 0.01))

    -- Steady wind push.
    knock_cool = math.max(0, knock_cool - dt)
    if in_vehicle and CONFIG.wind_push_vehicle then
        -- Parked or crawling vehicles aren't pushed (tyres hold; this made parked
        -- trucks slide sideways). Moving ones drift, more the faster they go.
        local oks, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", veh)
        speed = if oks and type(speed) == "number" then speed else 0
        if speed > CONFIG.vehicle_push_min_speed then
            local fast = clamp((speed - CONFIG.vehicle_push_min_speed) / 15, 0, 1)
            -- Bought chase vehicles shrug off more of the wind.
            local hold = if storm.in_chase then storm.chase_wind else 1
            local a = CONFIG.vehicle_push * I * (breeze + gust * 1.5) * dt * hold * fast
            push(veh, wx * a, wy * a, 0)
            if gust > 0.85 and not gust_hit_done then
                gust_hit_done = true
                local k = CONFIG.gust_kick_vehicle * I * hold * fast
                push(veh, wx * k, wy * k, 0)
            end
        end
    elseif not in_vehicle and CONFIG.wind_push_foot then
        -- On foot nothing pushes you any more (that slid you along walls and dragged
        -- you along the ground). The wind slows you down instead, and a strong gust
        -- can knock you over, at most once every knockdown_cooldown seconds.
        local slow = 1 - (1 - CONFIG.foot_slow) * I * (0.7 + 0.3 * gust)
        pcall(N, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", ped, slow)
        foot_slowed = true
        if gust > 0.85 and not gust_hit_done then
            gust_hit_done = true
            local chance = if eye then CONFIG.knockdown_chance_eye else CONFIG.knockdown_chance_core * I
            if can_knock() and rand() < chance then
                knocked()
                local fell = knock_down(ped, wx, wy, true)
                rumble(700, 1)
                emit("knockdown", if fell then "ragdolled" else "shoved (no ragdoll)")
            end
        end
    end
    if in_vehicle and foot_slowed then
        foot_slowed = false
        pcall(N, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", ped, 1.0)
    end

    Perf.mark(prof, "wind")
    -- Lightning aimed at you (core and eye wall).
    if CONFIG.lightning_hits and I >= 0.3 then
        bolt_timer -= dt * (0.4 + I)
        if bolt_timer <= 0 then
            bolt_timer = between(CONFIG.lightning_every)
            if in_vehicle and stall_left <= 0 then
                local okx, vx, vy, vz = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", veh, true)
                if okx and type(vx) == "number" then
                    lightning_at(vx, vy, vz)
                end
                local oke, health = pcall(N, "VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", veh)
                if oke and type(health) == "number" then
                    call("engine_hp", "VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", veh, math.max(0.05, health - CONFIG.engine_damage))
                end
                call("engine_off", "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", veh, false, true, false)
                stalled_vehicle = veh
                stall_left = CONFIG.stall_seconds
                flicker_left = CONFIG.stall_seconds
                rumble(1200, 1)
                emit("vehicle_hit", string.format("engine %.2f", if oke and type(health) == "number" then health - CONFIG.engine_damage else -1))
            else
                -- A near miss: 8-15 m away, never a direct hit on foot.
                local ang = rand() * math.pi * 2
                local d = 8 + rand() * 7
                lightning_at(px + math.cos(ang) * d, py + math.sin(ang) * d, pz)
                rumble(600, 0.8)
                if not in_vehicle and can_knock() and d < 11 and rand() < 0.5 then
                    knocked()
                    knock_down(ped, math.cos(ang + math.pi), math.sin(ang + math.pi), true)
                end
                emit("near_miss", string.format("%.0f m", d))
            end
        end
    end

    Perf.mark(prof, "lightning")
    if storm.tornado then
        tornado_tick(dt, ped, if in_vehicle then veh else nil, px, py, pz)
        Perf.mark(prof, "tornado")
    elseif #grabbed > 0 then
        table.clear(grabbed)
    end

    -- Camera shake that builds toward the eye wall, peaking in gusts.
    set_shake(CONFIG.max_shake * (I * 0.6 + gust * 0.4))
    Perf.mark(prof, "shake")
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
    if shaking then
        pcall(N, "CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", true)
    end
    if ride.shielded then
        ride_shield(ride.ped, false)
    end
    if foot_slowed then
        local okp0, p0 = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
        if okp0 and vise.native.handle_valid(p0) then
            pcall(N, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", p0, 1.0)
        end
    end
    if stalled_vehicle ~= nil then
        pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", stalled_vehicle, true, true, false)
        pcall(N, "VEHICLE::SET_VEHICLE_LIGHTS", "h,i32->", stalled_vehicle, 0)
    end
end)
