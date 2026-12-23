--!strict
-- STORM AFTERMATH for the Storm Chaser mod (GTA VI 1.0.2.1, VISE)
--
-- Odd jobs between storms. While a storm is out, its path is sampled from
-- "storm_chaser:state". When it ends, 2-4 aftermath jobs are put near points on
-- that path, within driving distance of you:
--   Stranded  someone waits at the roadside. Pull up in any vehicle with a free
--             seat; they get in. Drive them to the nearest shelter; they get out
--             and you're paid.
--   Supplies  drive your chase vehicle to the marked spot and stay stopped there
--             for 10 s to hand out supplies; you're paid.
-- Jobs end when the next storm starts or after CONFIG.job_life_s. While you're live
-- on Snapmatic, a finished job gives a goodwill bump in viewers.
--
-- Events (JSON payloads; no entity handles):
--   listens  "storm_chaser:state"      (storm path, live, in_chase_vehicle)
--   listens  "storm_aftermath:cmd"     { cmd = "waypoint", id = n }  (the phone app)
--   emits    "storm_aftermath:jobs"    { jobs = { { id, kind, dist, pay, phase, left } } } ~1 Hz
--   emits    "storm_chaser:cmd"        { cmd = "goodwill", viewers = n } when a job is done while live
--
-- Safety: every native is pcall'd and runs in the tick. The player's ped is never
-- tasked, moved or deleted (see ours()). Peds are made only from a model this script
-- requested and saw loaded, and the model is released afterwards. Every ped and blip
-- of ours is removed when its job ends, when a storm starts and on unload.

local GameUI = require("game_ui")
local Lang = require("storm_lang")
local okH, Helpers = pcall(require, "vise_helpers") -- VISE's lib: model_hash64 for the fallback models
Lang.init()
local t = Lang.t

local TAG = "storm_aftermath: "
local N = vise.native.call
local WALLET = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY (as storm_chaser.luau)

local CONFIG = {
    min_jobs = 2,
    max_jobs = 4,
    job_life_s = 10 * 60,     -- a job not started by then runs out
    sample_s = 3.0,           -- storm path sampled this often...
    sample_min_m = 120,       -- ...when it moved at least this far
    stranded_max_m = 2500,    -- stranded people only on the storm's path, at most this far from you
    track_max = 200,
    reach_min_m = 250,        -- jobs this far from you...
    reach_max_m = 1600,       -- ...and no farther (far path points are pulled closer)
    spread_m = 250,           -- jobs at least this far apart
    snap_m = 450,             -- a job spot is moved onto the road once you're this close
    spawn_m = 160,            -- the stranded person appears when you're this close
    spawn_force_m = 110,      -- ...even if the spot is on screen
    despawn_m = 320,          -- and is put away again if you go this far before picking them up
    model_timeout_s = 6,
    create_s = 4,
    find_s = 4,
    retry_s = 10,
    board_m = 18,             -- pull up this close (and slow) and they get in
    board_speed = 4.0,
    board_timeout_s = 16,     -- not in by then: seated directly if you're right there
    left_behind_m = 300,
    arrive_m = 30,            -- drop-off: this close to the shelter...
    arrive_speed = 2.5,       -- ...and this slow
    exit_timeout_s = 6,
    supply_r = 14,            -- supplies: stay within this of the spot...
    supply_speed = 1.5,       -- ...this slow...
    supply_s = 10,            -- ...this long
    walker_far_m = 60,
    walker_max_s = 90,
    pay_stranded = 500, pay_stranded_per_m = 0.5, pay_stranded_max = 5000,
    pay_supplies = 350, pay_supplies_per_m = 0.3, pay_supplies_max = 2500,
    goodwill_stranded = 300,
    goodwill_supplies = 150,
    color_stranded = 0x41DD2EAF, -- COLOR_WHITE
    color_supplies = 0x96085F9C, -- COLOR_YELLOW
    color_shelter = 0x41DD2EAF,
}

-- Drop-off points: ground-level Leonida landmarks from VISE's leonida_tour example
-- (docs/re-deep/scarlett-1.0.2.1-assets.json). No hospital list exists for 1.0.2.1;
-- the drop-off is moved onto the nearest road when you get close.
local SHELTERS = {
    { x = -1102.2, y = 789.8, z = 5.5 },    -- Vice City Central Coast
    { x = -488.0, y = 1252.0, z = 6.5 },    -- Vice City Eastern Metro
    { x = 123.0, y = -1631.7, z = 15.0 },   -- Vice Beach South / East Bay
    { x = -2275.6, y = -5709.0, z = 4.3 },  -- Vice Keys Waterfront
    { x = -998.3, y = -5725.0, z = 4.0 },   -- Vice Keys East Waterfront
    { x = -3066.6, y = -3686.3, z = 2.3 },  -- South Coast Beach
    { x = -4495.0, y = -3739.0, z = 6.5 },  -- Grassrivers Edge
    { x = -6373.7, y = 3844.0, z = 17.5 },  -- Port Gellhorn Facility
}

local ZERO = string.rep("\0", 16)

-- ---------------------------------------------------------------------------
-- Helpers (same patterns as storm_delivery.luau)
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

local function speed_of(h: string): number
    local ok, s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
    return if ok and type(s) == "number" then s else 0
end

local cur_me: string? = nil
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

-- A ped that is, or might be, the player is never touched.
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

local function ours(h: any): boolean
    if not exists(h) then
        return false
    end
    if is_player(h) then
        warn_once("player_guard", "refused to touch the player's ped")
        return false
    end
    return true
end

local function dead(h: string): boolean
    local ok, d = pcall(N, "PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
    return ok and d == true
end

local function in_any_vehicle(h: string): boolean
    local ok, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
    return ok and inside == true
end

local function vehicle_of(h: string): string?
    if not in_any_vehicle(h) then
        return nil
    end
    local ok, v = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false)
    if ok and exists(v) then
        return v
    end
    return nil
end

local scr_x, scr_y = buffer.create(16), buffer.create(16)
local function on_screen(x: number, y: number, z: number): boolean
    local ok, on = pcall(N, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, scr_x, scr_y)
    if not ok or on ~= true then
        return false
    end
    local fx, fy = buffer.readf32(scr_x, 0), buffer.readf32(scr_y, 0)
    return fx >= -0.05 and fx <= 1.05 and fy >= -0.05 and fy <= 1.05
end

-- Where jobs may not go: prisons, airports, military sites and refineries (boxes around
-- VISE's own place coordinates, plugins/vise-menu/src/world_poi_catalog.hpp, padded by
-- `pad` m; GTA VI 1.0.2.1 has no ZONE:: natives), and water (the game's water height test).
local NO_GO = {
    { name = "Leonida State Prison", x0 = -5346, x1 = -5002, y0 = 1446, y1 = 1866, pad = 200 },
    { name = "Dept. Of Corrections", x0 = -2775, x1 = -2775, y0 = -2902, y1 = -2902, pad = 650 },
    { name = "VCIA", x0 = -2707, x1 = -1685, y0 = -872, y1 = 150, pad = 150 },
    { name = "H J Edwards Airport", x0 = -5919, x1 = -5894, y0 = -2456, y1 = -2384, pad = 450 },
    { name = "Maroon Key Air Force Station", x0 = -4473, x1 = -4473, y0 = -6928, y1 = -6928, pad = 600 },
    { name = "M. Station Radar Base", x0 = -4932, x1 = -4932, y0 = -2544, y1 = -2544, pad = 300 },
    { name = "A. C. Refinery", x0 = -2995, x1 = -2995, y0 = 3408, y1 = 3408, pad = 350 },
    { name = "Xero Draper Refinery", x0 = -7502, x1 = -7502, y0 = 5390, y1 = 5390, pad = 350 },
}
local water_buf = buffer.create(4)
local water_works = true
local function in_water(x: number, y: number): boolean
    if not water_works then
        return false
    end
    local ok, r = pcall(N, "WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, 150.0, water_buf)
    if not ok then
        water_works = false
        vise.log(TAG .. "water test unavailable: jobs may land in water")
        return false
    end
    return r == true
end
-- Why a spot can't hold a job ("water" or the place's name), or nil if it's fine.
local function no_go(x: number, y: number): string?
    for _, z in NO_GO do
        if x >= z.x0 - z.pad and x <= z.x1 + z.pad and y >= z.y0 - z.pad and y <= z.y1 + z.pad then
            return z.name
        end
    end
    return if in_water(x, y) then "water" else nil
end

-- Closest road node to a point: x, y, z, heading (radians, 0 = +y). nil if none.
local node_pos, node_head = buffer.create(16), buffer.create(16)
local function road_node(x: number, y: number, z: number, main_only: boolean?): (number?, number, number, number)
    for _, flags in ipairs(if main_only then { 0 } else { 0, 1 }) do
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
    return nil, 0, 0, 0
end

-- A spot a person can stand on near (x, y, z): pavement first, never indoors or in water
-- (GET_SAFE_COORD_FOR_PED flags: 1 pavement only, 4 not interior, 8 not water). nil if none.
local safe_out = buffer.create(16)
local function safe_spot(x: number, y: number, z: number): (number?, number, number)
    for _, fl in ipairs({ 1 + 4 + 8, 4 + 8 }) do
        buffer.fill(safe_out, 0, 0)
        local ok, found = pcall(N, "PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", x, y, z + 1.0, true, safe_out, fl)
        if ok and found == true then
            local sx, sy, sz = buffer.readf32(safe_out, 0), buffer.readf32(safe_out, 4), buffer.readf32(safe_out, 8)
            if finite(sx) and finite(sy) and finite(sz) and not (sx == 0 and sy == 0)
                and math.abs(sx - x) + math.abs(sy - y) < 120 and no_go(sx, sy) == nil then
                return sx, sy, sz
            end
        end
    end
    return nil, 0, 0
end

local function indoors(x: number, y: number, z: number): boolean
    local ok, id = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z + 1.0)
    return ok and type(id) == "number" and id ~= 0
end

-- Where a stranded person can wait so you can drive right up: the edge of a main road
-- (never a car park, alley or a building's inner road), outdoors, not in water or a no-go
-- place. Searches the given point, then rings round it out to `reach` m. nil if nothing.
local function road_spot(x: number, y: number, z: number, reach: number): (number?, number, number)
    local tries = { { 0, 0 } }
    for _, r in ipairs({ reach * 0.4, reach }) do
        for k = 0, 7 do
            local a = k * math.pi / 4
            table.insert(tries, { math.cos(a) * r, math.sin(a) * r })
        end
    end
    for _, o in tries do
        local nx, ny, nz, nh = road_node(x + o[1], y + o[2], z, true)
        if nx ~= nil and flat(nx :: number, ny, x, y) <= reach + 60 and no_go(nx :: number, ny) == nil
            and not indoors(nx :: number, ny, nz) then
            -- the road's edge, 3.5 m right of the centre line (heading may come in degrees)
            local h = if math.abs(nh) > math.pi * 2 + 0.1 then math.rad(nh) else nh
            local ex, ey = (nx :: number) + math.cos(h) * 3.5, ny + math.sin(h) * 3.5
            if not indoors(ex, ey, nz) and not in_water(ex, ey) then
                return ex, ey, nz
            end
            return nx, ny, nz
        end
    end
    return nil, 0, 0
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

local function is_ped_model(m: string): boolean
    local ok, yes = call("STREAMING::IS_MODEL_A_PED", "u64->b", m)
    return ok and yes == true
end

-- Takes one of our peds out of any vehicle at once and deletes it.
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

-- The game's nearby-ped list (same reading as storm_delivery.luau).
local function nearby_peds(ped: string): { string }
    local out: { string } = {}
    local cell = buffer.create(64)
    if not pcall(N, "PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", ped, cell, -1) then
        warn_once("nearby", "PED::GET_PED_NEARBY_PEDS failed")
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

-- Civilian models seen near you (kept between storms: right after a storm the streets are
-- often empty), newest last, at most 8. Fallbacks: the civilian models VISE's examples use.
local seen_models: { string } = {}
local FALLBACK_NAMES = { "a_m_y_beach_01", "a_f_y_beach_01", "a_m_m_business_01", "a_m_y_skater_01" }
local fallback_models: { string }? = nil
local function remember_model(m: string)
    local up = string.upper(m)
    for i, x in seen_models do
        if x == up then
            table.remove(seen_models, i)
            break
        end
    end
    table.insert(seen_models, up)
    if #seen_models > 8 then
        table.remove(seen_models, 1)
    end
end

-- An ambient-looking model: a civilian's near you (never your own model).
local function pick_model(me: string): string?
    local okpm, pm = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", me)
    local mine = if okpm and type(pm) == "string" then string.upper(pm) else ""
    local found: { string } = {}
    for i, p in ipairs(nearby_peds(me)) do
        if i > 24 or #found >= 4 then
            break
        end
        if p ~= me and exists(p) and not is_player(p) then
            local okh, hum = pcall(N, "PED::IS_PED_HUMAN", "h->b", p)
            if okh and hum == true and not dead(p) and not is_law(p) then
                local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", p)
                if okm and type(m) == "string" and string.match(m, "^0x%x+$") and tonumber(string.sub(m, 3), 16) ~= 0
                    and string.upper(m) ~= mine and is_ped_model(m) then
                    table.insert(found, m)
                end
            end
        end
    end
    for _, m in found do
        remember_model(m)
    end
    if #found > 0 then
        return found[math.random(1, #found)]
    end
    -- nobody around: a civilian model seen earlier, then VISE's example civilians
    local pool: { string } = {}
    for _, m in seen_models do
        if m ~= mine then
            table.insert(pool, m)
        end
    end
    if #pool == 0 then
        if fallback_models == nil then
            local list: { string } = {}
            if okH and type(Helpers) == "table" and type((Helpers :: any).model_hash64) == "function" then
                for _, name in FALLBACK_NAMES do
                    local okh, h = pcall((Helpers :: any).model_hash64, name)
                    if okh and type(h) == "string" and is_ped_model(h) then
                        table.insert(list, h)
                    end
                end
            end
            fallback_models = list
            vise.log(TAG .. string.format("fallback civilian models usable: %d of %d", #list, #FALLBACK_NAMES))
        end
        pool = fallback_models :: { string }
    end
    if #pool == 0 then
        return nil
    end
    return pool[math.random(1, #pool)]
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

local function free_seat(v: string): number?
    local ok, n = call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS", "h->i32", v)
    if not ok or type(n) ~= "number" then
        return nil
    end
    for s = 0, math.min(n, 8) - 1 do
        local okf, free = call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", v, s)
        if okf and free == true then
            return s
        end
    end
    return nil
end

local function note(body: string, seconds: number?)
    pcall(GameUI.hint, t("AFTERMATH"), body, seconds or 3.5) -- short: it covers the screen
end

local function money(n: number): string
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then
        out = out:sub(2)
    end
    return "$" .. out
end

-- Custom map icons for the two jobs (vise.gameui.map, as storm_chaser.luau's storm icon).
-- The pictures are opaque (colour baked in): the map draws transparency as white.
-- a waving person on orange for stranded people, a supply crate on green for supply drops.
-- Until they're ready (or if this VISE has no custom icons) the markers are plain colours.
local ICONS: { [string]: any } = {
    stranded = { image = "storm_aftermath_stranded.png", ground = 0xFF8F00, style = nil },
    supplies = { image = "storm_aftermath_supplies.png", ground = 0x2E7D32, style = nil },
}
local icon_state = { done = false, tries = 0, wait = 1.0 }
local function icons_tick(dt: number)
    if icon_state.done then
        return
    end
    icon_state.wait -= dt
    if icon_state.wait > 0 then
        return
    end
    icon_state.wait = 1.0
    icon_state.tries += 1
    local g = (vise :: any).gameui
    local m = if type(g) == "table" then g.map else nil
    if type(m) ~= "table" or type(m.sprite_add) ~= "function" or type(m.style_add) ~= "function" then
        icon_state.done = true
        vise.log(TAG .. "this VISE has no custom map icons; jobs use coloured markers")
        return
    end
    local all = true
    for kind, ic in ICONS do
        if ic.style == nil then
            local _, sp = pcall(m.sprite_add, "storm_aftermath_" .. kind .. "_v2", { image = ic.image, shape = "circle", fit = "cover", ground = ic.ground })
            local st2: any = nil
            if type(sp) == "number" and sp ~= 0 then
                _, st2 = pcall(m.style_add, "storm_aftermath_" .. kind .. "_style_v2",
                    { parent = vise.joaat("blip_style_objective"), sprite = sp, sprite_color = 0xFFFFFF })
            end
            if type(st2) == "number" and st2 ~= 0 then
                ic.style = st2
            else
                all = false
            end
        end
    end
    if all then
        icon_state.done = true
        vise.log(TAG .. "job map icons ready")
    elseif icon_state.tries >= 15 then
        icon_state.done = true
        vise.log(TAG .. "job map icons refused; jobs use coloured markers")
    end
end

local function add_blip(x: number, y: number, z: number, color: number, text: string, kind: string?): number?
    local opts: any = { coords = { x, y, z }, color = color, text = text }
    local ic = if kind ~= nil then ICONS[kind] else nil
    if ic ~= nil and ic.style ~= nil then
        opts.style = ic.style
        opts.color = nil
    end
    local ok, id, err = pcall(GameUI.blip, opts)
    if ok and type(id) == "number" then
        return id
    end
    warn_once("blip", "map marker unavailable: " .. tostring(if ok then err else id))
    return nil
end

local function remove_blip(id: number?)
    if id ~= nil then
        pcall(GameUI.remove_blip, id)
    end
end

local function move_blip(id: number?, x: number, y: number, z: number)
    if id ~= nil then
        pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->b", id, x, y, z)
    end
end

-- ---------------------------------------------------------------------------
-- Storm path and state (event handlers only record; the tick acts)
-- ---------------------------------------------------------------------------

local st = { active = false, live = false, in_chase = false, mult = 1.0 }
local track: { { x: number, y: number, z: number } } = {}
local flags = { ended = false, started = false, waypoint = nil :: number?, ended_track = {} :: { any } }
local sample_at = 0.0

local CAT_MULT: { [string]: number } = { TS = 0.8, ["1"] = 0.9, ["2"] = 1.0, ["3"] = 1.15, ["4"] = 1.3, ["5"] = 1.5, EF2 = 1.25, EF4 = 1.5 }

vise.events.on("storm_chaser:state", function(p: any)
    if type(p) ~= "table" then
        return
    end
    local active = p.active == true
    st.live = p.live == true
    st.in_chase = p.in_chase_vehicle == true
    if active and not st.active then
        flags.started = true
        table.clear(track)
        sample_at = 0
    elseif st.active and not active then
        flags.ended = true
        flags.ended_track = table.clone(track)
        table.clear(track)
    end
    st.active = active
    if active then
        st.mult = CAT_MULT[tostring(p.category)] or 1.0
        local now = vise.time.clock()
        if now >= sample_at and finite(p.x) and finite(p.y) then
            sample_at = now + CONFIG.sample_s
            local last = track[#track]
            if last == nil or flat(last.x, last.y, p.x, p.y) >= CONFIG.sample_min_m then
                table.insert(track, { x = p.x, y = p.y, z = if finite(p.z) then p.z else 0 })
                if #track > CONFIG.track_max then
                    table.remove(track, 1)
                end
            end
        end
    end
end)

vise.events.on("storm_aftermath:cmd", function(p: any)
    if type(p) == "table" and p.cmd == "waypoint" and type(p.id) == "number" then
        flags.waypoint = p.id
    end
end)

-- ---------------------------------------------------------------------------
-- Jobs
-- ---------------------------------------------------------------------------

local jobs: { any } = {}
local walkers: { { ped: string, t: number } } = {}
local next_id = 1
local wp: { x: number, y: number }? = nil -- the waypoint we set, if any

local function nearest_shelter(x: number, y: number): (any, number)
    local best, bd = SHELTERS[1], math.huge
    for _, s in ipairs(SHELTERS) do
        local d = flat(s.x, s.y, x, y)
        if d < bd then
            best, bd = s, d
        end
    end
    return best, bd
end

local function round10(n: number): number
    return math.floor(n / 10 + 0.5) * 10
end

local function set_phase(j: any, p: string, why: string?)
    if j.phase ~= p then
        vise.log(string.format(TAG .. "[%d] %s: %s -> %s%s", j.id, j.kind, j.phase, p, if why then " (" .. why .. ")" else ""))
        j.phase = p
        j.t = 0
        j.entered = false
    end
end

local function release_job_model(j: any)
    if j.model_req then
        release_model(j.model)
        j.model_req = false
    end
end

-- A ped we're done with walks off and is deleted later (or at once if it can't walk).
local function let_go(ped: string?)
    if not ours(ped) then
        return
    end
    local p = ped :: string
    local v = vehicle_of(p)
    if v ~= nil then
        call("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", p, v, 0, ZERO, 0, 0)
    else
        call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", p, 10.0, 10)
    end
    table.insert(walkers, { ped = p, t = 0 })
end

-- Ends a job: blips off, model released, ped let go (or deleted with hard = true).
local function end_job(j: any, why: string, hard: boolean?)
    vise.log(string.format(TAG .. "[%d] %s ended in %s: %s", j.id, j.kind, j.phase, why))
    if hard then
        delete_ped(j.ped)
    elseif j.ped ~= nil then
        if j.phase == "wait" or j.phase == "board" then
            delete_ped(j.ped) -- never picked up: nobody to see them go
        else
            let_go(j.ped)
        end
    end
    j.ped = nil
    remove_blip(j.blip)
    j.blip = nil
    remove_blip(j.shelter_blip)
    j.shelter_blip = nil
    release_job_model(j)
    j.done = true
end

local function clear_our_waypoint()
    if wp == nil then
        return
    end
    local w = wp :: { x: number, y: number }
    wp = nil
    local oka, active = pcall(N, "MAP::IS_WAYPOINT_ACTIVE", "->b")
    if not oka or active ~= true then
        return
    end
    local okc, x, y = pcall(N, "MAP::_GET_WAYPOINT_COORDS", "->v3")
    if okc and type(x) == "number" and type(y) == "number" and flat(x, y, w.x, w.y) < 10 then
        call("MAP::SET_WAYPOINT_OFF", "->")
    end
end

local function set_waypoint(x: number, y: number, z: number)
    local ok = call("HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", x, y, z, 0)
    if ok then
        wp = { x = x, y = y }
    end
end

local function end_all(why: string, hard: boolean?)
    for _, j in ipairs(jobs) do
        if not j.done then
            end_job(j, why, hard)
        end
    end
    table.clear(jobs)
    clear_our_waypoint()
end

local function pay(j: any)
    local ok, bal = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, j.pay)
    if not ok or type(bal) ~= "number" or bal < 0 then
        warn_once("pay", "VISE::_ADD_CASH failed: " .. tostring(bal))
    end
    vise.log(string.format(TAG .. "[%d] paid %d", j.id, j.pay))
    if st.live then
        local base = if j.kind == "stranded" then CONFIG.goodwill_stranded else CONFIG.goodwill_supplies
        pcall(vise.events.emit, "storm_chaser:cmd", { cmd = "goodwill", viewers = base + math.random(0, base) })
    end
end

local function create_jobs(path: { any }, px: number, py: number, pz: number)
    local cands: { any } = {}
    for _, p in ipairs(path) do
        local x, y = p.x, p.y
        local d = flat(x, y, px, py)
        if d > CONFIG.reach_max_m then
            -- pulled toward you, somewhere between the near and far limits
            local want = CONFIG.reach_min_m + math.random() * (CONFIG.reach_max_m - CONFIG.reach_min_m)
            local k = want / d
            x, y = px + (x - px) * k, py + (y - py) * k
            d = want
        end
        x += (math.random() - 0.5) * 200
        y += (math.random() - 0.5) * 200
        d = flat(x, y, px, py)
        if d >= CONFIG.reach_min_m and no_go(x, y) == nil then
            table.insert(cands, { x = x, y = y, z = if p.z ~= 0 then p.z else pz })
        end
    end
    -- a few spare points around you, used if the path gives too few
    for _ = 1, 6 do
        local a = math.random() * math.pi * 2
        local d = CONFIG.reach_min_m + math.random() * (CONFIG.reach_max_m * 0.6 - CONFIG.reach_min_m)
        local sx, sy = px + math.cos(a) * d, py + math.sin(a) * d
        if no_go(sx, sy) == nil then
            table.insert(cands, { x = sx, y = sy, z = pz, spare = true })
        end
    end
    for i = #cands, 2, -1 do
        local k = math.random(1, i)
        cands[i], cands[k] = cands[k], cands[i]
    end
    table.sort(cands, function(a, b)
        return (a.spare and 1 or 0) < (b.spare and 1 or 0)
    end)
    -- Stranded people only where the storm actually went: its path points (a little jitter),
    -- not pulled toward you. Supply drops use the wider list below.
    local on_path: { any } = {}
    for _, p in ipairs(path) do
        local x, y = p.x + (math.random() - 0.5) * 80, p.y + (math.random() - 0.5) * 80
        local d = flat(x, y, px, py)
        if d >= CONFIG.reach_min_m and d <= CONFIG.stranded_max_m and no_go(x, y) == nil then
            table.insert(on_path, { x = x, y = y, z = if p.z ~= 0 then p.z else pz, path = true })
        end
    end
    for i = #on_path, 2, -1 do
        local k = math.random(1, i)
        on_path[i], on_path[k] = on_path[k], on_path[i]
    end
    local want = math.random(CONFIG.min_jobs, CONFIG.max_jobs)
    local picked: { any } = {}
    local stranded_left = math.min(2, want - 1)
    for _, c in ipairs(on_path) do
        if stranded_left <= 0 then
            break
        end
        local ok = true
        for _, q in ipairs(picked) do
            if flat(q.x, q.y, c.x, c.y) < CONFIG.spread_m then
                ok = false
                break
            end
        end
        if ok then
            table.insert(picked, c)
            stranded_left -= 1
        end
    end
    for _, c in ipairs(cands) do
        if #picked >= want then
            break
        end
        local ok = true
        for _, q in ipairs(picked) do
            if flat(q.x, q.y, c.x, c.y) < CONFIG.spread_m then
                ok = false
                break
            end
        end
        if ok then
            table.insert(picked, c)
        end
    end
    for i, c in ipairs(picked) do
        local kind = if c.path then "stranded" else "supplies"
        local j: any = { id = next_id, kind = kind, x = c.x, y = c.y, z = c.z, phase = "open", t = 0, age = 0,
            snapped = false, retry = 0 }
        next_id += 1
        if kind == "stranded" then
            local _, sd = nearest_shelter(c.x, c.y)
            j.pay = round10(math.min(CONFIG.pay_stranded_max, (CONFIG.pay_stranded + sd * CONFIG.pay_stranded_per_m) * st.mult))
            j.blip = add_blip(c.x, c.y, c.z, CONFIG.color_stranded, t("Stranded person"), "stranded")
        else
            j.pay = round10(math.min(CONFIG.pay_supplies_max,
                (CONFIG.pay_supplies + flat(c.x, c.y, px, py) * CONFIG.pay_supplies_per_m) * st.mult))
            j.blip = add_blip(c.x, c.y, c.z, CONFIG.color_supplies, t("Supply drop"), "supplies")
        end
        table.insert(jobs, j)
        vise.log(string.format(TAG .. "[%d] %s at %.0f, %.0f (%.0f m from you), pay %d", j.id, kind, c.x, c.y, flat(c.x, c.y, px, py), j.pay))
    end
    if #jobs > 0 then
        note(t("%d aftermath jobs near the storm's path - see Chaser HQ on your phone", #jobs), 5)
    end
end

-- Moves a job's spot onto the road once you're close enough for road data to exist.
local function snap(j: any, px: number, py: number)
    if j.snapped or flat(j.x, j.y, px, py) > CONFIG.snap_m then
        return
    end
    j.snapped = true
    if j.kind == "stranded" then
        -- on the storm's path, at a main road's edge you can drive up to
        local ex, ey, ez = road_spot(j.x, j.y, j.z, 150)
        if ex == nil then
            vise.log(string.format(TAG .. "[%d] no main road near the storm's path at %.0f, %.0f: job dropped", j.id, j.x, j.y))
            note(t("An aftermath job couldn't be reached - dropped"))
            end_job(j, "no road on the path")
            return
        end
        j.x, j.y, j.z = ex :: number, ey, ez
        move_blip(j.blip, j.x, j.y, j.z)
        vise.log(string.format(TAG .. "[%d] stranded spot at a road's edge: %.0f, %.0f", j.id, j.x, j.y))
        return
    end
    -- the nearest road, unless it's in a no-go place (a prison's inner roads, a runway...):
    -- then try roads around the spot, and give the job up if none will do
    local nx, ny, nz, nh = road_node(j.x, j.y, j.z)
    if nx ~= nil and no_go(nx :: number, ny) ~= nil then
        nx = nil
        for k = 0, 7 do
            local a = k * math.pi / 4
            local cx, cy, cz, ch = road_node(j.x + math.cos(a) * 250, j.y + math.sin(a) * 250, j.z)
            if cx ~= nil and no_go(cx :: number, cy) == nil then
                nx, ny, nz, nh = cx, cy, cz, ch
                break
            end
        end
    end
    if nx == nil then
        local why = no_go(j.x, j.y)
        if why ~= nil then
            vise.log(string.format(TAG .. "[%d] spot is in %s and no road nearby is clear: job dropped", j.id, why))
            note(t("An aftermath job couldn't be reached - dropped"))
            end_job(j, "unreachable spot (" .. why .. ")")
        end
        return
    end
    if j.kind == "stranded" then
        -- on the roadside, 4.5 m right of the road centre
        nx, ny = (nx :: number) + math.cos(nh) * 4.5, ny + math.sin(nh) * 4.5
    end
    j.x, j.y, j.z = nx :: number, ny, nz
    move_blip(j.blip, j.x, j.y, j.z)
end

local function snap_shelter(j: any, px: number, py: number)
    if j.shelter_snapped or flat(j.sx, j.sy, px, py) > CONFIG.snap_m then
        return
    end
    j.shelter_snapped = true
    local nx, ny, nz = road_node(j.sx, j.sy, j.sz)
    if nx ~= nil and flat(nx, ny, j.sx, j.sy) < 200 then
        j.sx, j.sy, j.sz = nx, ny, nz
        move_blip(j.shelter_blip, j.sx, j.sy, j.sz)
        if wp ~= nil then
            set_waypoint(j.sx, j.sy, j.sz)
        end
    end
end

local PH: { [string]: (any, number, string, number, number, number) -> () } = {}

-- Stranded: not spawned yet.
function PH.open(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if j.kind == "supplies" then
        local d = flat(j.x, j.y, px, py)
        local v = vehicle_of(me)
        if d > CONFIG.supply_r or v == nil then
            if j.progress and j.progress > 0 then
                j.progress = 0
            end
            if d <= CONFIG.supply_r and v == nil and not j.said_veh then
                j.said_veh = true
                note(t("Bring your chase vehicle - it carries the supplies"))
            end
            return
        end
        if not st.in_chase then
            if not j.said_veh then
                j.said_veh = true
                note(t("Bring your chase vehicle - it carries the supplies"))
            end
            return
        end
        if speed_of(v :: string) > CONFIG.supply_speed then
            j.progress = 0
            return
        end
        if (j.progress or 0) == 0 then
            note(t("Handing out supplies - stay stopped for %d s", CONFIG.supply_s), CONFIG.supply_s)
        end
        j.progress = (j.progress or 0) + dt
        if j.progress >= CONFIG.supply_s then
            pay(j)
            note(t("Supplies handed out: %s", money(j.pay)))
            end_job(j, "supplies handed out")
        end
        return
    end
    j.retry -= dt
    if j.retry > 0 then
        return
    end
    if vise.native.resolve("VISE::_CREATE_PED") == nil then
        if not j.said_no_create then
            j.said_no_create = true
            vise.log(TAG .. "VISE::_CREATE_PED isn't available in this VISE: stranded people can't appear")
        end
        return
    end
    local d = flat(j.x, j.y, px, py)
    if d > CONFIG.spawn_m then
        return
    end
    if not j.refined then
        -- last check before spawning, with the ground loaded: never indoors
        j.refined = true
        if indoors(j.x, j.y, j.z) then
            local ex, ey, ez = road_spot(j.x, j.y, j.z, 150)
            if ex ~= nil then
                j.x, j.y, j.z = ex :: number, ey, ez
                move_blip(j.blip, j.x, j.y, j.z)
            end
        end
    end
    if d > CONFIG.spawn_force_m and on_screen(j.x, j.y, j.z + 1) then
        return
    end
    local m = pick_model(me)
    if m == nil then
        if not j.said_no_model then
            j.said_no_model = true
            vise.log(string.format(TAG .. "[%d] stranded: no civilian model to use yet (nobody near you, no fallback)", j.id))
        end
        j.retry = 3
        return
    end
    j.model = m
    call("STREAMING::REQUEST_MODEL", "u64->", m)
    j.model_req = true
    set_phase(j, "load", "model " .. m)
end

function PH.load(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not model_loaded(j.model) then
        if j.t > CONFIG.model_timeout_s then
            release_job_model(j)
            j.retry = CONFIG.retry_s
            set_phase(j, "open", "model did not load")
        end
        return
    end
    if not j.entered then
        j.entered = true
        j.pre = closest_ped(j.x, j.y, j.z + 1, 4.0)
        j.poll = 0
        j.create_t = 0
    end
    j.poll -= dt
    j.create_t += dt
    if j.poll > 0 then
        return
    end
    j.poll = 0.5
    local h = math.random() * math.pi * 2
    local ok, taken = pcall(N, "VISE::_CREATE_PED", "u64,v3,f32->i32", j.model, j.x, j.y, j.z + 1.0, h)
    if ok and taken == 1 then
        set_phase(j, "find", "create accepted")
    elseif j.create_t > CONFIG.create_s then
        release_job_model(j)
        j.retry = CONFIG.retry_s
        set_phase(j, "open", "create refused (" .. tostring(taken) .. ")")
    end
end

function PH.find(j: any, dt: number, me: string, px: number, py: number, pz: number)
    local p = closest_ped(j.x, j.y, j.z + 1, 4.0)
    if p ~= nil and p ~= j.pre and not in_any_vehicle(p) then
        local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", p)
        if okm and type(m) == "string" and string.upper(m) == string.upper(j.model) and ours(p) then
            j.ped = p
            pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", p, true)
            pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p, 255, false)
            pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", p, true, true)
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
            call("PED::SET_PED_KEEP_TASK", "h,b->", p, true)
            call("TASK::TASK_STAND_STILL", "h,i32->", p, -1)
            release_job_model(j)
            set_phase(j, "wait", "ped found")
            return
        end
    end
    if j.t > CONFIG.find_s then
        release_job_model(j)
        j.retry = CONFIG.retry_s
        set_phase(j, "open", "ped made but not found")
    end
end

-- Spawned, waiting for you to pull up.
function PH.wait(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not ours(j.ped) or dead(j.ped) then
        note(t("The stranded person is gone - job over"))
        end_job(j, "ped gone or dead")
        return
    end
    local x, y = pos_of(j.ped)
    if x == nil then
        return
    end
    local d = flat(x :: number, y, px, py)
    if d > CONFIG.despawn_m then
        delete_ped(j.ped)
        j.ped = nil
        set_phase(j, "open", "you went away")
        return
    end
    local v = vehicle_of(me)
    if v == nil then
        if d < 25 and not j.said_foot then
            j.said_foot = true
            note(t("Pull up next to them in a vehicle - they'll get in"))
        end
        return
    end
    if d > CONFIG.board_m or speed_of(v :: string) > CONFIG.board_speed then
        return
    end
    local seat = free_seat(v :: string)
    if seat == nil then
        if not j.said_seat then
            j.said_seat = true
            note(t("No free seat in your vehicle"))
        end
        return
    end
    j.veh, j.seat = v, seat
    -- Walk up to the vehicle, then get seated directly (PH.board): asking the game to enter a
    -- seat let them pull the driver out when they reached the driver's door first.
    call("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32,f32,i32->", j.ped, v, -1, 2.5, 2.0, 0.0, 0)
    set_phase(j, "board", "seat " .. seat)
end

function PH.board(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not ours(j.ped) or dead(j.ped) then
        note(t("The stranded person is gone - job over"))
        end_job(j, "ped gone or dead")
        return
    end
    if vehicle_of(j.ped) == j.veh and exists(j.veh) then
        local s, sd = nearest_shelter(j.x, j.y)
        j.sx, j.sy, j.sz = s.x, s.y, s.z
        j.shelter_blip = add_blip(s.x, s.y, s.z, CONFIG.color_shelter, t("Shelter"))
        remove_blip(j.blip)
        j.blip = nil
        set_waypoint(s.x, s.y, s.z)
        note(t("Drive them to the shelter (%.1f km)", sd / 1000))
        set_phase(j, "ride", "in the vehicle")
        return
    end
    local x, y = pos_of(j.ped)
    local far = x == nil or not exists(j.veh) or flat(x :: number, y, px, py) > 30 or vehicle_of(me) ~= j.veh
    if not far and x ~= nil then
        -- at the vehicle and it's stopped: straight into the free seat (never the driver's)
        local vx, vy = pos_of(j.veh)
        if vx ~= nil and flat(x :: number, y, vx :: number, vy) < 3.5 and speed_of(j.veh) < 1.0 and (j.seated_try or 0) < vise.time.clock() then
            j.seated_try = vise.time.clock() + 1.0
            local okf, free = call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", j.veh, j.seat)
            if okf and free == true and j.seat >= 0 then
                call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", j.ped, j.veh, j.seat)
            end
            return
        end
    end
    if far then
        call("TASK::TASK_STAND_STILL", "h,i32->", j.ped, -1)
        set_phase(j, "wait", "you drove off")
        return
    end
    if j.t > CONFIG.board_timeout_s then
        local okf, free = call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", j.veh, j.seat)
        if okf and free == true and speed_of(j.veh) < 1.0 then
            call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", j.ped, j.veh, j.seat)
            j.t = CONFIG.board_timeout_s - 2 -- checked again in 2 s
        else
            call("TASK::TASK_STAND_STILL", "h,i32->", j.ped, -1)
            set_phase(j, "wait", "could not get in")
        end
    end
end

function PH.ride(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if not ours(j.ped) or dead(j.ped) then
        note(t("The stranded person is gone - job over"))
        end_job(j, "ped gone or dead")
        return
    end
    snap_shelter(j, px, py)
    local v = vehicle_of(j.ped)
    local x, y, z = pos_of(j.ped)
    if v == nil then
        if x == nil then
            return
        end
        if flat(x :: number, y, px, py) > CONFIG.left_behind_m then
            note(t("You left them behind - job over"))
            end_job(j, "left behind")
            return
        end
        -- out of the vehicle (you got out, or it was wrecked): they wait where they are
        j.x, j.y, j.z = x :: number, y, z
        remove_blip(j.shelter_blip)
        j.shelter_blip = nil
        j.blip = add_blip(j.x, j.y, j.z, CONFIG.color_stranded, t("Stranded person"), "stranded")
        call("TASK::TASK_STAND_STILL", "h,i32->", j.ped, -1)
        set_phase(j, "wait", "out of the vehicle")
        return
    end
    local vx, vy = pos_of(v :: string)
    if vx ~= nil and flat(vx :: number, vy, j.sx, j.sy) <= CONFIG.arrive_m and speed_of(v :: string) <= CONFIG.arrive_speed then
        call("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", j.ped, v, 0, ZERO, 0, 0)
        set_phase(j, "drop", "at the shelter")
    end
end

function PH.drop(j: any, dt: number, me: string, px: number, py: number, pz: number)
    if ours(j.ped) and in_any_vehicle(j.ped) and j.t < CONFIG.exit_timeout_s then
        return
    end
    pay(j)
    note(t("Dropped off at the shelter: %s", money(j.pay)))
    if ours(j.ped) then
        if in_any_vehicle(j.ped) then
            delete_ped(j.ped) -- would not get out
        else
            call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", j.ped, 10.0, 10)
            table.insert(walkers, { ped = j.ped, t = 0 })
        end
    end
    j.ped = nil
    clear_our_waypoint()
    end_job(j, "dropped off")
end

local function walkers_tick(dt: number, px: number, py: number)
    for i = #walkers, 1, -1 do
        local w = walkers[i]
        w.t += dt
        if not exists(w.ped) then
            table.remove(walkers, i)
        else
            if w.t > 1 and w.t < 1.6 and not in_any_vehicle(w.ped) and ours(w.ped) then
                call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", w.ped, 10.0, 10)
            end
            local x, y, z = pos_of(w.ped)
            local far = x ~= nil and flat(x :: number, y, px, py) > CONFIG.walker_far_m
            local hidden = x == nil or not on_screen(x :: number, y, z + 1.0)
            if (far and hidden) or w.t > CONFIG.walker_max_s then
                delete_ped(w.ped)
                table.remove(walkers, i)
            end
        end
    end
end

local function target_of(j: any): (number, number, number)
    if j.phase == "ride" or j.phase == "drop" then
        return j.sx, j.sy, j.sz
    end
    return j.x, j.y, j.z
end

local function publish(px: number, py: number)
    local list = {}
    for _, j in ipairs(jobs) do
        local x, y = target_of(j)
        table.insert(list, { id = j.id, kind = j.kind, dist = math.floor(flat(x, y, px, py)), pay = j.pay,
            phase = j.phase, left = math.max(0, math.floor(CONFIG.job_life_s - j.age)) })
    end
    pcall(vise.events.emit, "storm_aftermath:jobs", { jobs = list })
end

-- ---------------------------------------------------------------------------
-- The tick
-- ---------------------------------------------------------------------------

local pub_t, walk_t, seen_t = 0.0, 0.0, 2.0
vise.on_tick(function(dt: number)
    pcall(GameUI.update)
    if not vise.native.available() then
        return
    end
    pcall(icons_tick, dt)
    local me, px, py, pz = player()
    cur_me = me
    if flags.started then
        flags.started = false
        if #jobs > 0 then
            note(t("A new storm is forming - aftermath jobs called off"))
        end
        end_all("a new storm started")
    end
    if me == nil then
        return
    end
    -- every 5 s, note the civilian models around you (for stranded people after a storm)
    seen_t -= dt
    if seen_t <= 0 then
        seen_t = 5
        pcall(pick_model, me)
    end
    if flags.ended then
        flags.ended = false
        end_all("replaced")
        local ok, err = pcall(create_jobs, flags.ended_track, px, py, pz)
        if not ok then
            vise.log(TAG .. "making jobs failed: " .. tostring(err))
        end
        flags.ended_track = {}
    end
    if flags.waypoint ~= nil then
        local id = flags.waypoint
        flags.waypoint = nil
        for _, j in ipairs(jobs) do
            if j.id == id and not j.done then
                local x, y, z = target_of(j)
                set_waypoint(x, y, z)
                note(t("Waypoint set"), 3)
            end
        end
    end
    for _, j in ipairs(jobs) do
        if not j.done then
            j.age += dt
            j.t += dt
            local busy = j.phase == "ride" or j.phase == "drop" or (j.progress or 0) > 0
            if j.age > CONFIG.job_life_s and not busy then
                note(t("An aftermath job ran out of time"))
                end_job(j, "ran out of time")
            else
                snap(j, px, py)
                local f = if j.done then nil else PH[j.phase] -- snap() may have dropped it
                if f ~= nil then
                    local ok, err = pcall(f, j, dt, me :: string, px, py, pz)
                    if not ok then
                        vise.log(string.format(TAG .. "[%d] error in %s: %s", j.id, j.phase, tostring(err)))
                        end_job(j, "script error")
                    end
                end
            end
        end
    end
    for i = #jobs, 1, -1 do
        if jobs[i].done then
            table.remove(jobs, i)
        end
    end
    walk_t -= dt
    if walk_t <= 0 and #walkers > 0 then
        walk_t = 0.5
        walkers_tick(0.5, px, py)
    end
    pub_t -= dt
    if pub_t <= 0 then
        pub_t = 1.0
        publish(px, py)
    end
end)

vise.on_unload(function(reason: string)
    end_all("script unloaded (" .. tostring(reason) .. ")", true)
    for _, w in ipairs(walkers) do
        delete_ped(w.ped)
    end
    table.clear(walkers)
    pcall(vise.events.emit, "storm_aftermath:jobs", { jobs = {} })
end)

vise.log(TAG .. "ready (jobs appear when a storm ends)")
