--!strict
-- STORM DELIVERY for the Storm Chaser mod (GTA VI 1.0.2.1, VISE)
--
-- "Scooter Brothers"-style chase vehicle delivery. Instead of the vehicle popping
-- up in front of you, it is spawned out of sight down the road (120-250 m away),
-- a driver brings it to you, pulls up at the roadside, gets out and walks off.
-- The vehicle is left with the engine running and the doors unlocked; you get in.
--
-- If something goes wrong (no road found, spawn refused, the driver can't be made,
-- is killed, or gets stuck) the vehicle is put at the curb 25-40 m from you, out of
-- view if possible (or the nearest road point, or as a last resort 8 m in front).
--
-- Events (payloads are JSON only; entity handles are never sent):
--   listens  "storm_chaser:deliver"        { model = "0x...", name = "...", idx = n }
--   listens  "storm_chaser:deliver_cancel" (no payload)
--   emits    "storm_delivery:status"       { state = "dispatched" | "arriving" |
--            "arrived" | "failed", eta_s?, dist?, reason?, x, y, z, name, idx,
--            mode = "driver" | "near", fallback? }
--   "arrived" is sent once the driver is out of the seat (or at once for the parked
--   fallback). Don't seat the player: they walk up and get in themselves.
--   On "arrived" x, y, z is where the vehicle stands: find it with
--   VEHICLE::GET_CLOSEST_VEHICLE at that point with the same model (the model is
--   kept requested for CONFIG.keep_model_s after "arrived" so that call is safe).
--
-- Every native is pcall'd; every phase change is logged with "storm_delivery: "
-- so a crash can be located in vise.log.

local GameUI = require("game_ui")
local Lang = require("storm_lang") -- the mod's language setting: the map marker's name
Lang.init()

local TAG = "storm_delivery: "
local N = vise.native.call

local CONFIG = {
    use_driver = true,          -- false: always use the parked (no driver) delivery
    -- Ped models to try for the driver ("0x..." 64-bit hashes). Empty = copy the
    -- model of a civilian near you (a model the game has loaded and uses right now).
    driver_models = {} :: { string },

    far_min_m = 110,            -- the vehicle starts this far down the road...
    far_max_m = 280,            -- ...and no farther
    far_dists = { 180, 220, 150, 250, 125 }, -- search rings (m) for the start point
    near_min_m = 22,            -- parked fallback: at the curb this far from you...
    near_max_m = 45,            -- ...and no farther
    near_dists = { 30, 38, 25 },
    search_dirs = 12,           -- directions tried per ring
    search_per_tick = 3,        -- road lookups per tick (keeps frames smooth)
    max_dz = 30,                -- road points this far above/below you are skipped
    nearest_road_max_m = 40,    -- "nearest road point" fallback must be this close
    park_side_m = 2.0,          -- parked vehicle sits this far off the road centre, on your side
    curb_m = 2.5,               -- the driver stops this far off the road centre, on your side

    cruise_mps = 20,            -- driving speed while far away (about 45 mph)
    approach_mps = 9,           -- speed for the last stretch
    approach_m = 70,            -- switch to approach speed this close to you
    -- eDrivingFlags (1.0.2.1): stop for cars (0x1) + peds (0x2), go off-road to avoid
    -- (0x100), bit 14 (in the game's default), change lanes (0x100000). No "stop at lights".
    drive_flags = 0x00104103,
    stop_m = 8,                 -- the task's stop range at the target
    stop_near_player_m = 10,    -- also stop when this close to you
    retask_s = 2.0,             -- re-aim the driver this often (if you moved)
    retarget_m = 10,            -- ...when the target moved at least this far
    stuck_check_s = 5,          -- progress is checked this often
    stuck_min_move_m = 3,       -- less than this per check counts as stuck
    stuck_s = 20,               -- stuck this long: fallback (park near you)
    give_up_s = 60,             -- still not there after this long: fallback (hard cap; the
                                -- usual limit is the start distance at half cruise speed + 15 s)
    too_far_m = 450,            -- you're this far from the vehicle: fallback

    model_timeout_s = 8,        -- vehicle model load
    ped_model_timeout_s = 3,    -- driver model load
    spawn_busy_s = 5,           -- _CREATE_VEHICLE queue busy this long: give up on that spot
    find_timeout_s = 5,         -- vehicle made but not found
    ped_create_s = 3,           -- _CREATE_PED not accepted this long: no driver
    ped_find_s = 4,             -- driver made but not found this long: park it instead
    ped_find_r = 3.5,           -- the new driver must stand this close to where it was made
    seat_check_s = 1.5,         -- driver not in the driver's seat after this long: park it instead
    closing_s = 20,             -- not 15 m closer to you in this long: park it instead
    closing_m = 15,
    exit_timeout_s = 5,         -- driver still in the seat after this long: pulled out
    walker_far_m = 50,          -- the walking driver is deleted this far away (and out of view)
    walker_max_s = 90,          -- ...or after this long regardless
    keep_model_s = 10,          -- keep the vehicle model requested this long after "arrived"
    blip_text = "Chase vehicle (on the way)",
    blip_style = 0xD5287ECC,    -- joaat("BLIP_STYLE_PERSONAL_VEHICLE"), as storm_chaser's marker
    blip_sprite = 0x682549AA,   -- joaat("BLIP_CAR")
}

local ZERO = string.rep("\0", 16)
local TWO_PI = math.pi * 2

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

local function exists(h: any): boolean
    if type(h) ~= "string" or #h ~= 16 or h == ZERO or not vise.native.handle_valid(h) then
        return false
    end
    local ok, yes = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and yes == true
end

local function pos_of(h: string): (number?, number, number)
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
        return x, y, z
    end
    return nil, 0, 0
end

local function flat(ax: number, ay: number, bx: number, by: number): number
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

local function finite(v: any): boolean
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function wrap(h: number): number
    h = h % TWO_PI
    if h > math.pi then
        h -= TWO_PI
    end
    return h
end

local function speed_of(h: string): number
    local ok, s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
    return if ok and type(s) == "number" then s else 0
end

local function forward_of(h: string): (number, number)
    local ok, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
    if ok and type(fx) == "number" and type(fy) == "number" then
        return fx, fy
    end
    return 0, 1
end

local function player(): (string?, number, number, number)
    local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not exists(me) then
        return nil, 0, 0, 0
    end
    local x, y, z = pos_of(me)
    if x == nil then
        return nil, 0, 0, 0
    end
    return me, x, y, z
end

-- The player's ped (as of this tick). Nothing in this script may ever task, warp,
-- flag, clear or delete it: a ped that is, or might be, the player is left alone.
-- (Handles of the same ped can compare unequal, e.g. after a character swap, so the
-- game is asked as well; if it can't answer, the ped counts as the player.)
local cur_me: string? = nil
local function is_player(h: any): boolean
    if type(h) ~= "string" then
        return false
    end
    if cur_me ~= nil and h == cur_me then
        return true
    end
    local okm, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if okm and h == me then
        return true
    end
    local okp, isp = pcall(N, "PED::IS_PED_A_PLAYER", "h->b", h)
    return not okp or isp ~= false
end

-- A ped of ours we may give orders to: exists and is not the player.
local function ours(h: any): boolean
    if not exists(h) then
        return false
    end
    if is_player(h) then
        warn_once("player_guard", "refused to touch the player's ped (it was taken for the driver)")
        return false
    end
    return true
end

-- On screen = inside the camera's view (walls are not considered).
local scr_x, scr_y = buffer.create(16), buffer.create(16)
local function on_screen(x: number, y: number, z: number): boolean
    local ok, on = pcall(N, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, scr_x, scr_y)
    if not ok or on ~= true then
        return false
    end
    local fx, fy = buffer.readf32(scr_x, 0), buffer.readf32(scr_y, 0)
    return fx >= -0.05 and fx <= 1.05 and fy >= -0.05 and fy <= 1.05
end

-- Closest road (vehicle) node to a point: x, y, z and the road's heading
-- (radians, 0 = +y). nil when there is none.
local node_pos, node_head, node_lanes = buffer.create(16), buffer.create(16), buffer.create(16)
local function road_node(x: number, y: number, z: number): (number?, number, number, number)
    for _, flags in ipairs({ 0, 1 }) do
        buffer.fill(node_pos, 0, 0)
        buffer.fill(node_head, 0, 0)
        local ok, found = call("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, node_pos, node_head, flags)
        if ok and found == true then
            local nx, ny, nz = buffer.readf32(node_pos, 0), buffer.readf32(node_pos, 4), buffer.readf32(node_pos, 8)
            local nh = buffer.readf32(node_head, 0)
            if finite(nx) and finite(ny) and finite(nz) and not (nx == 0 and ny == 0) then
                return nx, ny, nz, if finite(nh) then nh else 0
            end
        end
    end
    -- Second way: node id, then its position.
    buffer.fill(node_head, 0, 0)
    local okn, id = call("PATH::GET_NTH_CLOSEST_VEHICLE_NODE_ID_WITH_HEADING", "v3,i32,buf,buf,i32->i32", x, y, z, 1, node_head, node_lanes, 0)
    if okn and type(id) == "number" and id ~= 0 and id ~= -1 and (id % 65536) ~= 65535 then
        buffer.fill(node_pos, 0, 0)
        local okp = call("PATH::GET_VEHICLE_NODE_POSITION", "i32,buf->", id, node_pos)
        if okp then
            local nx, ny, nz = buffer.readf32(node_pos, 0), buffer.readf32(node_pos, 4), buffer.readf32(node_pos, 8)
            local nh = buffer.readf32(node_head, 0)
            if finite(nx) and finite(ny) and finite(nz) and not (nx == 0 and ny == 0) then
                return nx, ny, nz, if finite(nh) then nh else 0
            end
        end
    end
    return nil, 0, 0, 0
end

-- Unit vectors for a heading (radians, 0 = +y): forward and right.
local function axes(h: number): (number, number, number, number)
    return -math.sin(h), math.cos(h), math.cos(h), math.sin(h)
end

-- owned: storm_chaser's CONFIG.truck_owned_flag, sent with each order (false =
-- don't mark the vehicle as yours, so the game puts no vehicle icon/card on it).
local legal = { owned = false }
local function make_legal(v: string)
    if legal.owned then
        pcall(N, "VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER", "h,b->", v, true)
    else
        pcall(N, "VEHICLE::SET_VEHICLE_INFLUENCES_WANTED_LEVEL", "h,b->", v, false)
    end
    pcall(N, "VEHICLE::SET_VEHICLE_IS_STOLEN", "h,b->", v, false)
    pcall(N, "VEHICLE::SET_VEHICLE_IS_WANTED", "h,b->", v, false)
    pcall(N, "VEHICLE::SET_VEHICLE_NEEDS_TO_BE_HOTWIRED", "h,b->", v, false)
end

local function model_loaded(m: string): boolean
    local ok, yes = call("STREAMING::HAS_MODEL_LOADED", "u64->b", m)
    return ok and yes == true
end

local function release_model(m: string?)
    if m ~= nil then
        call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", m)
    end
end

-- Takes a ped out of any vehicle at once and deletes it.
local function delete_ped(h: string?)
    if not ours(h) then
        return
    end
    local p = h :: string
    pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false)
    pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", p, true, true)
    local ok = call("PED::DELETE_PED", "buf->", buffer.fromstring(p))
    if not ok then
        call("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(p))
    end
end

-- Only for a vehicle this script made, after its driver is gone.
local function delete_vehicle(h: string?)
    if not exists(h) then
        return
    end
    local v = h :: string
    pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
    call("VEHICLE::DELETE_VEHICLE", "buf->", buffer.fromstring(v))
end

-- Who sits in a vehicle's driver's seat (nil = nobody).
local function driver_of(v: string?): string?
    if not exists(v) then
        return nil
    end
    local ok, d = pcall(N, "VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, -1)
    if ok and exists(d) then
        return d
    end
    return nil
end

-- Peds made by VISE::_CREATE_PED can arrive hidden (see VISE npc_director).
local function show_ped(p: string)
    if not ours(p) then
        return
    end
    pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", p, true)
    pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p, 255, false)
end

-- Gets our driver (and only ours: never the player, never a stranger of another
-- model) out of the vehicle's driver's seat for good, so nobody is left in it,
-- visible or not, when the vehicle is moved or handed over. Delete first; a ped the
-- game won't delete is put on the pavement beside the vehicle and walks off.
-- Returns true when the seat is free (or holds the player).
local walkers: { { ped: string, t: number } } = {}
local function clear_driver_seat(j: any, why: string): boolean
    local v = j.veh
    local list: { string } = {}
    if ours(j.ped) then
        table.insert(list, j.ped)
    end
    j.ped = nil
    local d = driver_of(v)
    if d ~= nil and d ~= list[1] and ours(d) and j.ped_model ~= nil then
        local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", d)
        if okm and type(m) == "string" and string.upper(m) == string.upper(j.ped_model) then
            table.insert(list, d)
        end
    end
    for _, p in ipairs(list) do
        delete_ped(p)
    end
    local seat = driver_of(v)
    if seat == nil or is_player(seat) then
        return true
    end
    -- still someone in the seat: one of ours (delete refused or deferred) gets put out
    for _, p in ipairs(list) do
        if exists(p) and exists(v) then
            local vx, vy, vz = pos_of(v)
            if vx ~= nil then
                local fx, fy = forward_of(v)
                -- left of the vehicle (driver's side), 3 m out
                call("ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b,f32->", p, (vx :: number) - fy * 3.0, vy + fx * 3.0, vz, false, false, false, false, 0.0)
            end
            show_ped(p)
            table.insert(walkers, { ped = p, t = 0 })
        end
    end
    seat = driver_of(v)
    local free = seat == nil or is_player(seat)
    vise.log(string.format(TAG .. "[%d] driver's seat %s after clearing it (%s)", j.id, if free then "free" else "STILL TAKEN", why))
    return free
end

-- The game's own nearby lists (same reading as storm_danger.luau): a managed
-- array, u32 count at +0x08, 16-byte handles from +0x28.
local function nearby(native: string, ped: string): { string }
    local out: { string } = {}
    local cell = buffer.create(64)
    local ok = if native == "PED::GET_PED_NEARBY_PEDS"
        then pcall(N, native, "h,buf,i32->", ped, cell, -1)
        else pcall(N, native, "h,buf->", ped, cell)
    if not ok then
        warn_once(native, native .. " failed")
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
    local count = buffer.readu32(head, 0x08)
    if count > 128 then
        count = buffer.readu32(head, 0x10)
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

-- Relationship groups whose models we don't borrow for the driver (police etc.).
local law_groups: { [number]: boolean }? = nil
local function is_law(h: string): boolean
    if law_groups == nil then
        local g: { [number]: boolean } = {}
        for _, name in ipairs({ "COP", "SECURITY_GUARD", "ARMY", "SWAT", "MEDIC", "FIREMAN" }) do
            local ok, v = pcall(vise.joaat, name)
            if ok and type(v) == "number" then
                g[v % 4294967296] = true
            end
        end
        law_groups = g
    end
    local ok, grp = pcall(N, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->i32", h)
    if ok and type(grp) == "number" then
        return (law_groups :: { [number]: boolean })[grp % 4294967296] == true
    end
    return false
end

local function usable_civilian(h: string, me: string): string?
    if h == me or not exists(h) then
        return nil
    end
    local okp, isp = pcall(N, "PED::IS_PED_A_PLAYER", "h->b", h)
    if not okp or isp == true then
        return nil
    end
    local okh, hum = pcall(N, "PED::IS_PED_HUMAN", "h->b", h)
    if not okh or hum ~= true then
        return nil
    end
    local okd, dead = pcall(N, "PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
    if okd and dead == true then
        return nil
    end
    if is_law(h) then
        return nil
    end
    local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    if not okm or type(m) ~= "string" or not string.match(m, "^0x%x+$") or tonumber(string.sub(m, 3), 16) == 0 then
        return nil
    end
    return m
end

local function is_ped_model(m: string): boolean
    local ok, yes = call("STREAMING::IS_MODEL_A_PED", "u64->b", m)
    return ok and yes == true
end

-- A ped model for the driver: one from CONFIG, else a civilian driver's near you,
-- else a civilian on foot near you.
local function pick_driver_model(me: string): (string?, string)
    for _, m in ipairs(CONFIG.driver_models) do
        if type(m) == "string" and string.match(m, "^0x%x+$") and is_ped_model(m) then
            return m, "CONFIG.driver_models"
        end
    end
    local found: { string } = {}
    -- never your own model: the driver must not be taken for you, or you for it
    local okpm, pm = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", me)
    local mine = if okpm and type(pm) == "string" then string.upper(pm) else ""
    local function fits(m: string?): boolean
        return m ~= nil and string.upper(m) ~= mine and is_ped_model(m)
    end
    local vehicles = nearby("PED::GET_PED_NEARBY_VEHICLES", me)
    for i, v in ipairs(vehicles) do
        if i > 16 or #found >= 4 then
            break
        end
        if exists(v) then
            local ok, d = pcall(N, "VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, -1)
            if ok and type(d) == "string" and #d == 16 then
                local m = usable_civilian(d, me)
                if fits(m) then
                    table.insert(found, m :: string)
                end
            end
        end
    end
    if #found > 0 then
        return found[math.random(1, #found)], "a driver near you"
    end
    for i, p in ipairs(nearby("PED::GET_PED_NEARBY_PEDS", me)) do
        if i > 24 or #found >= 4 then
            break
        end
        local m = usable_civilian(p, me)
        if fits(m) then
            table.insert(found, m :: string)
        end
    end
    if #found > 0 then
        return found[math.random(1, #found)], "a pedestrian near you"
    end
    return nil, "no civilian near you to copy"
end

-- Closest vehicle of the job's model at a point. Only ever called with the
-- job's model while it is loaded (any other use crashed the game).
local function closest_of_model(model: string, x: number, y: number, z: number, r: number, skip: string?): string?
    if not model_loaded(model) then
        return nil
    end
    for _, flags in ipairs({ 70, 0, 127 }) do
        local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", x, y, z, r, model, flags)
        if ok and exists(v) and v ~= skip then
            return v
        end
    end
    return nil
end

local ped_out = buffer.create(16)
local function closest_ped(x: number, y: number, z: number, r: number): string?
    buffer.fill(ped_out, 0, 0)
    local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, r, true, true, ped_out, false, false, false, false)
    if not ok or found ~= true then
        return nil
    end
    local h = buffer.readstring(ped_out, 0, 16)
    if exists(h) and not is_player(h) then
        return h
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- The delivery job
-- ---------------------------------------------------------------------------

local job: any = nil
local pending: any = nil           -- order from the event, taken in the next tick
local pending_cancel = false
local next_id = 1

local function set_phase(j: any, p: string, why: string?)
    if j.phase == p then
        return
    end
    vise.log(string.format(TAG .. "[%d] %s -> %s%s", j.id, j.phase, p, if why ~= nil then " (" .. why .. ")" else ""))
    j.phase = p
    j.t = 0
    j.entered = false
end

local function status(j: any, state: string, extra: { [string]: any }?)
    local x, y, z = j.sx, j.sy, j.sz
    if exists(j.veh) then
        local vx, vy, vz = pos_of(j.veh)
        if vx ~= nil then
            x, y, z = vx, vy, vz
        end
    end
    local p: { [string]: any } = { state = state, x = x, y = y, z = z, name = j.name, idx = j.idx, mode = j.mode }
    if extra ~= nil then
        for k, v in pairs(extra) do
            p[k] = v
        end
    end
    pcall(vise.events.emit, "storm_delivery:status", p)
    if state ~= "arriving" then
        vise.log(string.format(TAG .. "[%d] status %s%s%s", j.id, state,
            if p.reason ~= nil then ": " .. tostring(p.reason) else "",
            if x ~= nil then string.format(" at %.1f, %.1f, %.1f", x, y, z) else ""))
    end
end

local function remove_job_blip(j: any)
    if j.blip ~= nil then
        pcall(GameUI.remove_blip, j.blip)
        j.blip = nil
    end
end

local function release_job_models(j: any)
    if j.requested then
        release_model(j.model)
        j.requested = false
    end
    if j.ped_requested then
        release_model(j.ped_model)
        j.ped_requested = false
    end
end

-- Ends the job without a vehicle for the player: driver and (not yet delivered)
-- vehicle are deleted.
local function drop_job(j: any, why: string)
    vise.log(string.format(TAG .. "[%d] dropped in %s: %s", j.id, j.phase, why))
    delete_ped(j.ped)
    j.ped = nil
    if not j.arrived then
        delete_vehicle(j.veh)
        j.veh = nil
    end
    remove_job_blip(j)
    release_job_models(j)
    if job == j then
        job = nil
    end
end

local function fail(j: any, reason: string)
    status(j, "failed", { reason = reason })
    drop_job(j, reason)
end

-- A delivered job being replaced: its walking driver is handed over for cleanup.
local function retire(j: any, why: string)
    if j.arrived then
        if j.phase == "exit" then
            delete_ped(j.ped) -- may still be in the driver's seat
        elseif exists(j.ped) then
            table.insert(walkers, { ped = j.ped, t = 0 })
        end
        j.ped = nil
        remove_job_blip(j)
        release_job_models(j)
        vise.log(string.format(TAG .. "[%d] retired: %s", j.id, why))
        if job == j then
            job = nil
        end
    else
        drop_job(j, why)
    end
end

-- Looks for a road spot ("far": the start down the road, "near": the parked
-- fallback at the curb near the player).
local function start_search(j: any, kind: string, why: string, me: string, px: number, py: number, pz: number)
    local fx, fy = forward_of(me)
    local list = {}
    local dists = if kind == "far" then CONFIG.far_dists else CONFIG.near_dists
    for i = 0, CONFIG.search_dirs - 1 do
        local a = i * TWO_PI / CONFIG.search_dirs
        local dx, dy = math.cos(a), math.sin(a)
        local behind = -(dx * fx + dy * fy) -- 1 = straight behind the player
        for k, d in ipairs(dists) do
            table.insert(list, { x = px + dx * d, y = py + dy * d, z = pz, score = behind - k * 0.05 })
        end
    end
    table.sort(list, function(a, b)
        return a.score > b.score
    end)
    j.search = { kind = kind, list = list, i = 0, best = nil, px = px, py = py, pz = pz, fx = fx, fy = fy }
    if kind == "near" then
        j.mode = "near"
        j.fallback = true
        j.reason = why
        -- the driver can't stay in a vehicle that gets moved (and nobody may be left
        -- in the seat when you walk up and get in)
        clear_driver_seat(j, why)
    end
    set_phase(j, "search", kind .. ": " .. why)
end

-- Puts an existing vehicle at a spot (parked fallback).
local function move_vehicle(v: string, x: number, y: number, z: number, h: number)
    pcall(N, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, z)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", v, x, y, z + 0.5, false, false, false, 0.0)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", v, h)
    pcall(N, "VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", v, true, 0, true)
end

-- Tells the main script the vehicle is ready (once the driver is out of it).
local function announce_arrived(j: any)
    if j.announced then
        return
    end
    j.announced = true
    local v = j.veh
    local _, px, py = player()
    local d: number? = nil
    if exists(v) then
        pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, true, true, false)
        call("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 1)
        make_legal(v)
        local vx, vy = pos_of(v)
        if vx ~= nil then
            d = flat(vx, vy, px, py)
        end
        local seat = driver_of(v)
        vise.log(string.format(TAG .. "[%d] handed over: driver's seat %s, doors unlocked", j.id,
            if seat == nil then "free" elseif is_player(seat) then "yours" else "TAKEN by a ped"))
    end
    status(j, "arrived", { reason = j.arrive_reason, fallback = j.fallback == true, dist = d, eta_s = 0 })
end

-- The vehicle is at its spot: the driver (if any) gets out first, then "arrived".
local function finish_arrived(j: any, reason: string)
    j.arrived = true
    j.arrive_reason = reason
    remove_job_blip(j)
    if exists(j.ped) then
        set_phase(j, "exit", reason)
    else
        announce_arrived(j)
        set_phase(j, "linger", reason)
    end
end

-- The search found a spot (or gave up on a road and settled for one).
local function search_done(j: any, x: number, y: number, z: number, h: number, how: string, curb: boolean)
    local s = j.search
    local fx, fy, rx, ry = axes(h)
    if curb then
        -- on a road: face the player along it, and sit on the player's side
        if fx * (s.px - x) + fy * (s.py - y) < 0 then
            h = wrap(h + math.pi)
        end
        local side = if rx * (s.px - x) + ry * (s.py - y) >= 0 then 1 else -1
        local off = if s.kind == "far" then 0 else CONFIG.park_side_m
        x += rx * side * off
        y += ry * side * off
    end
    j.sx, j.sy, j.sz, j.sh = x, y, z, h
    j.search = nil
    if s.kind == "near" and exists(j.veh) then
        move_vehicle(j.veh, x, y, z, h)
        vise.log(string.format(TAG .. "[%d] vehicle moved to %.1f, %.1f, %.1f (%s)", j.id, x, y, z, how))
        finish_arrived(j, "fallback: " .. tostring(j.reason) .. "; parked " .. how)
        return
    end
    j.pre_done = false
    set_phase(j, "spawn", how)
end

local PH: { [string]: (j: any, dt: number, me: string, px: number, py: number, pz: number) -> () } = {}

function PH.load(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not j.requested then
        call("STREAMING::REQUEST_MODEL", "u64->", j.model)
        j.requested = true
    end
    if model_loaded(j.model) then
        if CONFIG.use_driver then
            start_search(j, "far", "model loaded", me, px, py, pz)
        else
            start_search(j, "near", "driver delivery switched off", me, px, py, pz)
        end
        return
    end
    if j.t > CONFIG.model_timeout_s then
        fail(j, "the vehicle model did not load")
    end
end

function PH.search(j: any, dt: number, me: string, px: number, py: number, pz: number)
    local s = j.search
    local far = s.kind == "far"
    local lo = if far then CONFIG.far_min_m else CONFIG.near_min_m
    local hi = if far then CONFIG.far_max_m else CONFIG.near_max_m
    for _ = 1, CONFIG.search_per_tick do
        s.i += 1
        local c = s.list[s.i]
        if c == nil then
            break
        end
        local nx, ny, nz, nh = road_node(c.x, c.y, c.z)
        if nx ~= nil then
            local d = flat(nx, ny, s.px, s.py)
            if d >= lo and d <= hi and math.abs(nz - s.pz) < CONFIG.max_dz then
                if not on_screen(nx, ny, nz + 1.0) then
                    search_done(j, nx, ny, nz, nh, string.format("road %d m away, out of view", math.floor(d)), true)
                    return
                end
                if s.best == nil then
                    s.best = { x = nx, y = ny, z = nz, h = nh, d = d }
                end
            end
        end
    end
    if s.i < #s.list then
        return
    end
    if s.best ~= nil then
        local b = s.best
        search_done(j, b.x, b.y, b.z, b.h, string.format("road %d m away, in view (nothing hidden found)", math.floor(b.d)), true)
        return
    end
    if far then
        start_search(j, "near", "no road found 120-250 m away", me, px, py, pz)
        return
    end
    local nx, ny, nz, nh = road_node(s.px, s.py, s.pz)
    if nx ~= nil and flat(nx, ny, s.px, s.py) <= CONFIG.nearest_road_max_m and math.abs(nz - s.pz) < CONFIG.max_dz then
        search_done(j, nx, ny, nz, nh, "at the nearest road point", true)
        return
    end
    -- last resort: 8 m in front of the player, facing their way
    local fx, fy = s.fx, s.fy
    search_done(j, s.px + fx * 8, s.py + fy * 8, s.pz, math.atan2(-fx, fy), "8 m in front of you (no road near)", false)
end

function PH.spawn(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not model_loaded(j.model) then
        call("STREAMING::REQUEST_MODEL", "u64->", j.model)
        if j.t > CONFIG.model_timeout_s then
            fail(j, "the vehicle model was unloaded")
        end
        return
    end
    if not j.pre_done then
        -- a vehicle of this model already standing there must not be taken for ours
        j.pre = closest_of_model(j.model, j.sx, j.sy, j.sz, 8.0, nil)
        pcall(N, "STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", j.sx, j.sy, j.sz)
        j.pre_done = true
        vise.log(string.format(TAG .. "[%d] creating vehicle at %.1f, %.1f, %.1f heading %.2f", j.id, j.sx, j.sy, j.sz, j.sh))
    end
    local ok, taken = pcall(N, "VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", j.model, j.sx, j.sy, j.sz + 0.5, j.sh)
    if ok and taken == 1 then
        set_phase(j, "find", "create queued")
        return
    end
    if ok and taken == 0 and j.t <= CONFIG.spawn_busy_s then
        return -- queue busy: again next tick
    end
    local why = if not ok then tostring(taken) elseif taken == 0 then "create queue stayed busy" else "the game refused the vehicle"
    if j.mode == "driver" then
        start_search(j, "near", "spawn down the road failed: " .. why, me, px, py, pz)
    else
        fail(j, why)
    end
end

function PH.find(j: any, dt: number, me: string, px: number, py: number, pz: number)
    local v = closest_of_model(j.model, j.sx, j.sy, j.sz, 8.0, j.pre)
    if v ~= nil then
        j.veh = v
        pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
        make_legal(v)
        call("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 1)
        -- In-transit marker: the same personal-vehicle car icon storm_chaser puts on the
        -- vehicle once it's yours (removed at hand-over, see finish_arrived). A coordinate
        -- blip moved with the vehicle (on_tick): BLIP_ADD_FOR_ENTITY makes no blip on 1.0.2.1.
        local bx, by, bz = pos_of(v)
        local okb, id, berr = false, nil :: any, "vehicle position unknown" :: any
        if bx ~= nil then
            okb, id, berr = pcall(GameUI.blip, { coords = { bx, by, bz }, style = CONFIG.blip_style,
                sprite = CONFIG.blip_sprite, text = Lang.t(CONFIG.blip_text) })
        end
        if okb and type(id) == "number" then
            j.blip, j.blip_t = id, 0
        else
            warn_once("blip", "map marker unavailable: " .. tostring(if okb then berr else id))
        end
        local d = flat(j.sx, j.sy, px, py)
        status(j, "dispatched", { dist = d, eta_s = if j.mode == "driver" then math.floor(d / 12 + 5) else 0 })
        if j.mode == "driver" then
            set_phase(j, "driver_model", "vehicle found")
        else
            finish_arrived(j, "fallback: " .. tostring(j.reason))
        end
        return
    end
    if j.t > CONFIG.find_timeout_s then
        if j.mode == "driver" then
            start_search(j, "near", "vehicle made down the road but not found", me, px, py, pz)
        else
            fail(j, "the vehicle was made but not found")
        end
    end
end

function PH.driver_model(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if vise.native.resolve("VISE::_CREATE_PED") == nil then
        start_search(j, "near", "this VISE can't create peds", me, px, py, pz)
        return
    end
    local m, from = pick_driver_model(me)
    if m == nil then
        start_search(j, "near", "no driver: " .. from, me, px, py, pz)
        return
    end
    j.ped_model = m
    call("STREAMING::REQUEST_MODEL", "u64->", m)
    j.ped_requested = true
    set_phase(j, "driver_load", "driver model " .. m .. " from " .. from)
end

function PH.driver_load(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not model_loaded(j.ped_model) and j.t <= CONFIG.ped_model_timeout_s then
        return
    end
    if not exists(j.veh) then
        j.veh = nil
        start_search(j, "near", "the vehicle vanished before the driver came", me, px, py, pz)
        return
    end
    if not j.entered then
        j.entered = true
        -- the driver appears on the vehicle's right, away from the player's view
        local vx, vy, vz = pos_of(j.veh)
        if vx == nil then
            vx, vy, vz = j.sx, j.sy, j.sz
        end
        local _, _, rx, ry = axes(j.sh)
        j.px_spawn, j.py_spawn, j.pz_spawn = (vx :: number) + rx * 3.5, vy + ry * 3.5, vz + 1.0
        vise.log(string.format(TAG .. "[%d] looking for peds at the driver spot (GET_CLOSEST_PED)", j.id))
        j.ped_pre = closest_ped(j.px_spawn, j.py_spawn, j.pz_spawn, 4.0)
    end
    -- one request every half second at most (each accepted call makes a ped)
    j.poll = (j.poll or 0) - dt
    if j.poll > 0 then
        return
    end
    j.poll = 0.5
    local ok, taken = pcall(N, "VISE::_CREATE_PED", "u64,v3,f32->i32", j.ped_model, j.px_spawn, j.py_spawn, j.pz_spawn, j.sh)
    vise.log(string.format(TAG .. "[%d] VISE::_CREATE_PED -> %s", j.id, tostring(taken)))
    if ok and taken == 1 then
        j.poll = 0
        set_phase(j, "driver_find", "ped create accepted")
        return
    end
    if j.t > CONFIG.ped_model_timeout_s + CONFIG.ped_create_s then
        start_search(j, "near", "the game would not create the driver (" .. tostring(taken) .. ")", me, px, py, pz)
    end
end

function PH.driver_find(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not exists(j.veh) then
        j.veh = nil
        start_search(j, "near", "the vehicle vanished before the driver got in", me, px, py, pz)
        return
    end
    j.poll = (j.poll or 0) - dt
    if j.poll > 0 then
        return
    end
    j.poll = 0.25
    -- The create call hands back no handle: the new ped is the one of the asked-for
    -- model standing where it was made, not in a vehicle, not there before, and
    -- never the player.
    local p = closest_ped(j.px_spawn, j.py_spawn, j.pz_spawn, 4.0)
    local why_not: string? = nil
    if p == nil then
        why_not = "nobody there"
    elseif p == j.ped_pre then
        why_not = "only the ped that was there before"
    elseif is_player(p) then
        why_not = "that is you"
    else
        local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", p)
        local qx, qy, qz = pos_of(p)
        local oki, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false)
        if not okm or type(m) ~= "string" or string.upper(m) ~= string.upper(j.ped_model) then
            why_not = "a ped of another model"
        elseif qx == nil or flat(qx :: number, qy, j.px_spawn, j.py_spawn) > CONFIG.ped_find_r or math.abs(qz - j.pz_spawn) > 4 then
            why_not = "a ped too far from the spot"
        elseif not oki or inside ~= false then
            why_not = "a ped already in a vehicle"
        end
    end
    if why_not == nil and p ~= nil then
        j.ped = p
        show_ped(p)
        pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", p, true, true)
        call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
        call("PED::SET_PED_KEEP_TASK", "h,b->", p, true)
        call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", p, j.veh, -1)
        pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", j.veh, true, true, false)
        release_model(j.ped_model)
        j.ped_requested = false
        j.drive_t = 0
        -- how long the drive may take: the start distance at half cruise speed + 15 s
        local vx, vy = pos_of(j.veh)
        local d0 = if vx ~= nil then flat(vx :: number, vy, px, py) else CONFIG.far_max_m
        j.give_up = math.min(CONFIG.give_up_s, d0 / (CONFIG.cruise_mps * 0.5) + 15)
        j.mark_d, j.mark_t = d0, 0
        set_phase(j, "drive", string.format("driver found and put in the seat; %.0f m from you, %.0f s allowed", d0, j.give_up))
        return
    end
    j.why_not = why_not
    if j.t > CONFIG.ped_find_s then
        start_search(j, "near", "the driver was made but not found (" .. tostring(j.why_not) .. ")", me, px, py, pz)
    end
end

-- Where the driver should stop: the roadside next to the player, or the player.
local function target_near(px: number, py: number, pz: number): (number, number, number)
    local nx, ny, nz, nh = road_node(px, py, pz)
    if nx ~= nil and flat(nx, ny, px, py) <= 35 and math.abs(nz - pz) < CONFIG.max_dz then
        local _, _, rx, ry = axes(nh)
        local side = if rx * (px - nx) + ry * (py - ny) >= 0 then 1 else -1
        return nx + rx * side * CONFIG.curb_m, ny + ry * side * CONFIG.curb_m, nz
    end
    return px, py, pz
end

local function drive_task(j: any, speed: number)
    if not ours(j.ped) then
        return
    end
    call("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->",
        j.ped, j.veh, j.tx, j.ty, j.tz, speed, 0, 0, CONFIG.drive_flags, CONFIG.stop_m, 5.0)
    j.task_speed = speed
    if not j.said_task then
        j.said_task = true
        vise.log(string.format(TAG .. "[%d] driving to %.1f, %.1f, %.1f at %.0f m/s", j.id, j.tx, j.ty, j.tz, speed))
    end
end

function PH.drive(j: any, dt: number, me: string, px: number, py: number, pz: number)
    j.drive_t += dt
    if not exists(j.veh) then
        j.veh = nil
        delete_ped(j.ped)
        j.ped = nil
        start_search(j, "near", "the vehicle was destroyed or vanished on the way", me, px, py, pz)
        return
    end
    local okv, using = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    if okv and using == j.veh then
        finish_arrived(j, "you got in on the way")
        return
    end
    if not ours(j.ped) then
        start_search(j, "near", "the driver vanished (or was the wrong ped)", me, px, py, pz)
        return
    end
    local okd, dead = pcall(N, "PED::IS_PED_DEAD_OR_DYING", "h,b->b", j.ped, true)
    if okd and dead == true then
        start_search(j, "near", "the driver was killed", me, px, py, pz)
        return
    end
    if not j.shown and j.t > 0.5 then
        -- once more after the warp into the seat, and say what the game reported
        j.shown = true
        local okvis, vis = pcall(N, "ENTITY::IS_ENTITY_VISIBLE", "h->b", j.ped)
        show_ped(j.ped)
        vise.log(string.format(TAG .. "[%d] driver visible before the fix-up: %s", j.id, if okvis then tostring(vis) else "unknown"))
    end
    if j.t > CONFIG.seat_check_s then
        local seat = driver_of(j.veh)
        if seat ~= j.ped then
            start_search(j, "near", if seat == nil then "the driver is not in the driver's seat" else "someone else is in the driver's seat", me, px, py, pz)
            return
        end
    elseif j.t < 0.5 then
        return -- let the warp into the seat settle before the first drive order
    end
    local vx, vy, vz = pos_of(j.veh)
    if vx == nil then
        return
    end
    local dplayer = flat(vx, vy, px, py)
    local speed = if dplayer > CONFIG.approach_m then CONFIG.cruise_mps else CONFIG.approach_mps

    j.retask = (j.retask or 0) - dt
    if j.tx == nil or j.retask <= 0 then
        j.retask = CONFIG.retask_s
        local tx, ty, tz = target_near(px, py, pz)
        if j.tx == nil or flat(tx, ty, j.tx, j.ty) >= CONFIG.retarget_m or j.task_speed ~= speed or j.force_task then
            j.tx, j.ty, j.tz = tx, ty, tz
            j.force_task = false
            drive_task(j, speed)
        end
    end

    local dtarget = flat(vx, vy, j.tx, j.ty)
    if dtarget <= CONFIG.stop_m + 2 or dplayer <= CONFIG.stop_near_player_m then
        set_phase(j, "stop", string.format("%.0f m from the stop point, %.0f m from you", dtarget, dplayer))
        return
    end

    -- progress / stuck
    j.check = (j.check or CONFIG.stuck_check_s) - dt
    if j.check <= 0 then
        j.check = CONFIG.stuck_check_s
        local moved = if j.lx ~= nil then flat(vx, vy, j.lx, j.ly) else 99
        j.lx, j.ly = vx, vy
        local okl, at_light = pcall(N, "VEHICLE::IS_VEHICLE_STOPPED_AT_TRAFFIC_LIGHTS", "h->b", j.veh)
        if moved < CONFIG.stuck_min_move_m and not (okl and at_light == true) then
            j.stuck = (j.stuck or 0) + CONFIG.stuck_check_s
            vise.log(string.format(TAG .. "[%d] no progress for %d s", j.id, j.stuck))
            if j.stuck >= 10 then
                j.force_task = true
                j.retask = 0
            end
        else
            j.stuck = 0
        end
    end
    if (j.stuck or 0) >= CONFIG.stuck_s then
        start_search(j, "near", "the driver got stuck", me, px, py, pz)
        return
    end
    -- getting closer to you? (if not, re-order once, then park it near you instead)
    if dplayer <= (j.mark_d or math.huge) - CONFIG.closing_m then
        j.mark_d, j.mark_t, j.re_closing = dplayer, j.drive_t, false
    elseif j.drive_t - (j.mark_t or 0) > CONFIG.closing_s * 0.5 and not j.re_closing then
        j.re_closing = true
        j.force_task = true
        j.retask = 0
        vise.log(string.format(TAG .. "[%d] not getting closer (%.0f m); driving order given again", j.id, dplayer))
    end
    if j.drive_t - (j.mark_t or 0) > CONFIG.closing_s then
        start_search(j, "near", string.format("the driver was not getting closer (%.0f m from you)", dplayer), me, px, py, pz)
        return
    end
    if j.drive_t > (j.give_up or CONFIG.give_up_s) then
        start_search(j, "near", "the driver took too long", me, px, py, pz)
        return
    end
    if dplayer > CONFIG.too_far_m then
        start_search(j, "near", "you are too far from the driver", me, px, py, pz)
        return
    end

    j.say = (j.say or 0) - dt
    if j.say <= 0 then
        j.say = 1.0
        local sp = speed_of(j.veh)
        status(j, "arriving", { dist = math.floor(dplayer), eta_s = math.floor(dplayer / math.max(sp, 8) + 0.5) })
    end
end

function PH.stop(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not exists(j.veh) or not ours(j.ped) then
        start_search(j, "near", "lost the vehicle or driver while stopping", me, px, py, pz)
        return
    end
    if not j.entered then
        j.entered = true
        call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", j.ped, j.veh, 27, 3000)
    end
    if speed_of(j.veh) < 0.7 or j.t > 3.5 then
        finish_arrived(j, "delivered by the driver")
    end
end

function PH.exit(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not ours(j.ped) then
        j.ped = nil
        announce_arrived(j)
        set_phase(j, "linger", "driver gone")
        return
    end
    if not j.entered then
        j.entered = true
        if exists(j.veh) then
            call("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", j.ped, j.veh, 0, ZERO, 0, 0)
        end
    end
    local oki, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", j.ped, false, false, false)
    local out = oki and inside == false
    if not out and j.t < CONFIG.exit_timeout_s then
        return
    end
    if not out then
        vise.log(string.format(TAG .. "[%d] driver did not get out; pulled out", j.id))
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", j.ped, false, false)
        local oki2, inside2 = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", j.ped, false, false, false)
        if not oki2 or inside2 ~= false then
            -- still sitting there: removed, so the seat is free for you
            clear_driver_seat(j, "the driver would not get out")
            if exists(j.veh) then
                pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", j.veh, true, true, false)
                call("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", j.veh, 1)
            end
            announce_arrived(j)
            set_phase(j, "linger", "driver removed")
            return
        end
    end
    if exists(j.veh) then
        pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", j.veh, true, true, false)
        call("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", j.veh, 1)
    end
    call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", j.ped, 10.0, 10)
    call("PED::SET_PED_KEEP_TASK", "h,b->", j.ped, true)
    table.insert(walkers, { ped = j.ped, t = 0 })
    j.ped = nil
    announce_arrived(j)
    set_phase(j, "linger", "driver walking away")
end

-- Delivered: the engine is kept running once more after the driver's exit, and the
-- vehicle model stays requested a little longer so the main script can find it.
function PH.linger(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not j.entered then
        j.entered = true
        j.engine_t = 1.5
        j.seat_t = 1.0
    end
    -- nobody but you may be left in the driver's seat (an unseen driver there
    -- would block you getting in)
    if j.seat_t ~= nil then
        j.seat_t -= dt
        if j.seat_t <= 0 then
            j.seat_t = nil
            local d = driver_of(j.veh)
            if d ~= nil and not is_player(d) then
                vise.log(string.format(TAG .. "[%d] someone is still in the delivered vehicle's driver's seat", j.id))
                if not clear_driver_seat(j, "after delivery") then
                    j.seat_t = 2.0 -- try once more a little later
                    j.seat_tries = (j.seat_tries or 0) + 1
                    if j.seat_tries >= 2 then
                        j.seat_t = nil
                    end
                end
            end
        end
    end
    if j.engine_t ~= nil then
        j.engine_t -= dt
        if j.engine_t <= 0 then
            j.engine_t = nil
            local okv, using = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
            if exists(j.veh) and not (okv and using == j.veh) then
                pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", j.veh, true, true, false)
            end
        end
    end
    if j.t >= CONFIG.keep_model_s then
        release_job_models(j)
        vise.log(string.format(TAG .. "[%d] done", j.id))
        if job == j then
            job = nil
        end
    end
end

local function walkers_tick(dt: number, px: number, py: number)
    for i = #walkers, 1, -1 do
        local w = walkers[i]
        w.t += dt
        if not exists(w.ped) then
            table.remove(walkers, i)
        else
            local x, y, z = pos_of(w.ped)
            local far = x ~= nil and flat(x :: number, y, px, py) > CONFIG.walker_far_m
            local hidden = x == nil or not on_screen(x :: number, y, z + 1.0)
            if (far and hidden) or w.t > CONFIG.walker_max_s or (w.t > 45 and hidden) then
                delete_ped(w.ped)
                vise.log(TAG .. "walking driver cleaned up")
                table.remove(walkers, i)
            end
        end
    end
end

local function start_job(p: any)
    local model = p.model
    if type(model) ~= "string" or not string.match(model, "^0[xX]%x+$") then
        vise.log(TAG .. "deliver: bad model " .. tostring(model))
        return
    end
    local j: any = {
        id = next_id, model = model, name = tostring(p.name or "Chase vehicle"),
        idx = tonumber(p.idx) or 0, phase = "new", t = 0, total = 0, mode = "driver",
        requested = false, ped_requested = false, arrived = false, fallback = false,
    }
    next_id += 1
    job = j
    vise.log(string.format(TAG .. "[%d] order: %s (%s)", j.id, j.name, model))
    if vise.native.resolve("VISE::_CREATE_VEHICLE") == nil then
        fail(j, "this VISE can't spawn vehicles")
        return
    end
    set_phase(j, "load", "order taken")
    status(j, "ordered") -- tells storm_chaser right away that the order was taken
end

vise.events.on("storm_chaser:deliver", function(payload: any)
    if type(payload) ~= "table" then
        vise.log(TAG .. "deliver: payload is not a table")
        return
    end
    pending = payload
    pending_cancel = false
    legal.owned = payload.owned == true
end)

vise.events.on("storm_chaser:deliver_cancel", function(_payload: any)
    pending = nil
    pending_cancel = true
end)

local tick_walk = 0.0
vise.on_tick(function(dt: number)
    pcall(GameUI.update)
    if not vise.native.available() then
        return
    end
    if pending_cancel then
        pending_cancel = false
        if job ~= nil then
            retire(job, "cancelled")
        end
    end
    local me, px, py, pz = player()
    cur_me = me
    if me == nil then
        return
    end
    if pending ~= nil then
        local p = pending
        pending = nil
        if job ~= nil then
            retire(job, "replaced by a new order")
        end
        start_job(p)
    end
    tick_walk -= dt
    if tick_walk <= 0 and #walkers > 0 then
        tick_walk = 0.5
        walkers_tick(0.5, px, py)
    end
    local j = job
    if j == nil then
        return
    end
    j.t += dt
    j.total += dt
    -- Move the in-transit marker with the vehicle (5 times a second).
    if j.blip ~= nil then
        j.blip_t = (j.blip_t or 0) - dt
        if j.blip_t <= 0 then
            j.blip_t = 0.2
            local bx, by, bz = nil :: number?, 0, 0
            if exists(j.veh) then
                bx, by, bz = pos_of(j.veh)
            end
            if bx ~= nil then
                pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->b", j.blip, bx, by, bz)
            end
        end
    end
    local f = PH[j.phase]
    if f == nil then
        return
    end
    local ok, err = pcall(f, j, dt, me :: string, px, py, pz)
    if not ok then
        vise.log(string.format(TAG .. "[%d] error in %s: %s", j.id, j.phase, tostring(err)))
        if job ~= j then
            return
        end
        if j.arrived then
            retire(j, "error after delivery")
        elseif exists(j.veh) and not j.err_fallback and j.phase ~= "search" then
            j.err_fallback = true
            start_search(j, "near", "script error: " .. tostring(err), me :: string, px, py, pz)
        else
            fail(j, "script error: " .. tostring(err))
        end
    end
end)

vise.on_unload(function(reason: string)
    local j = job
    if j ~= nil then
        if not j.arrived then
            pcall(vise.events.emit, "storm_delivery:status", { state = "failed", reason = "delivery script unloaded" })
        end
        drop_job(j, "script unloaded (" .. tostring(reason) .. ")")
    end
    for _, w in ipairs(walkers) do
        delete_ped(w.ped)
    end
    table.clear(walkers)
end)

vise.log(TAG .. "ready (waiting for storm_chaser:deliver)")
