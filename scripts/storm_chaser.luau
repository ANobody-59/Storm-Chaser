--!strict
-- STORM CHASER for GTA VI 1.0.2.1 (VISE)
--
-- A storm cell forms somewhere near you and drifts across Leonida. Its centre is
-- marked on the map. The weather follows your distance from it: clouds at the edge,
-- rain closer in, thunder and lightning near the core, hurricane conditions in the
-- eye. Pull out your phone camera to film. The closer and wilder it gets, the more
-- your footage is worth, and a lightning strike caught on camera is the money shot.
-- When the storm dies out (or you call it off), the news station buys your footage.
--
-- Controls:
--   F9            start a storm now / call off the current one (footage is sold)
--   F8            call your chase vehicle
--   F6            Chaser HQ (the phone tile is storm_phone.luau): go live / end your stream,
--                 sell footage clips, buy and pick chase vehicles
--   VISE menu     Insert or F4 -> "Storm Chaser" window (start, end, settings)
--
-- Earnings: paid into your wallet as real game cash (VISE::_ADD_CASH). If this
-- VISE can't pay cash, they go into the mod's own Storm Chaser account instead.
--
-- The truck: strong body, tyres that don't burst, parts that stay on, a car
-- marker on the map like your own cars (hidden while you drive it), and a roof dashcam that records the storm at half rate while
-- you drive it (your phone camera on foot still pays the most).

local GameUI = require("game_ui")

local TAG = "storm_chaser: "
local N = vise.native.call
-- Frame-time logging, off unless switched on in lib/storm_perf.luau.
-- (One table: this file is close to Luau's 200-local limit.)
local Perf = { lib = require("storm_perf"), prof = nil :: any, tick = nil :: any }
Perf.prof = Perf.lib.new(TAG)

-- ---------------------------------------------------------------------------
-- Tuning
-- ---------------------------------------------------------------------------

local CONFIG = {
    spawn_min_m = 1600,       -- how far from you a new storm forms
    spawn_max_m = 2200,
    drift_mps = 4.0,          -- how fast the cell moves across the map
    lifetime_s = 8 * 60,      -- how long a storm lasts (real seconds)
    auto_every_s = 6 * 60,    -- a new storm forms this long after the last one (if auto is on)
    blip_update_s = 5.0,
    blend_rate = 0.35,        -- how fast the weather catches up with your distance (per second)
    strike_min_m = 60,        -- lightning strikes land this far from you at least
    strike_max_m = 260,
    money_shot_m = 350,       -- a strike this close while filming is a money shot
    money_shot_bonus = 500,
    on_foot_bonus = 1.5,      -- footage on foot pays this much more than from a car
    dashcam_rate = 0.5,       -- the truck's dashcam earns this share of the zone's rate
    -- The chase vehicle's map marker: the game's own personal-vehicle look, the one
    -- Jason's and Lucia's cars get (style + sprite pair read off a live personal-vehicle
    -- blip: VISE scripts/lib/game_ui_icons.luau). Colour: the style's own (nil = keep it).
    -- If no car shows on the map in game, set the style to 0x1857A152
    -- (BLIP_STYLE_OBJECTIVE, the style VISE has seen draw) and keep the car sprite.
    truck_blip_style = 0xD5287ECC,  -- joaat("BLIP_STYLE_PERSONAL_VEHICLE")
    truck_blip_sprite = 0x682549AA, -- joaat("BLIP_CAR")
    truck_blip_color = nil :: number?, -- e.g. 0x96085F9C (COLOR_YELLOW) to override
    -- The game also puts its own vehicle marker (the sell value / registration card)
    -- on the chase vehicle, so the map showed two cars. On: the mod looks up the blip
    -- the game attached to the chase vehicle (only that vehicle) and removes it,
    -- re-checking every few seconds. Off: leave the game's marker alone. Off by
    -- default: in game the lookup found no blip on the vehicle (the game's icon comes
    -- from the vehicle being marked as yours, see truck_owned_flag).
    hide_game_truck_blip = false,
    -- false (default): the chase vehicle is NOT marked as owned by you, so the game
    -- doesn't treat it as one of your vehicles (its own map icon + sell value /
    -- registration card next to our "Chase vehicle" marker). Bystanders are kept from
    -- reporting it as stolen another way: stolen/wanted/hotwire flags cleared, it
    -- doesn't influence your wanted level, doors unlocked, alarm off. A vehicle that was
    -- marked as owned earlier (before a reload) has the mark cleared once.
    -- true: the old behaviour (marked as owned, plus stolen/wanted/hotwire cleared).
    truck_owned_flag = true,
}

-- Chase vehicles you can pick in the Storm Chaser menu (64-bit model hashes from
-- VISE's 1.0.2.1 vehicle catalog). The Sandking's hash is binary-verified; if a
-- van's model won't load, the mod says so and you can pick another.
local VEHICLES = {
    -- price 0 = the starter you own. dashcam: share of the zone's rate the roof
    -- cam earns while you drive it. wind: how much of the storm's push it takes.
    { name = "Declasse Burrito (van)", hash = "0x6D2E53BDC0867BE1", price = 0, dashcam = 0.50, wind = 1.00 }, -- vise-validate: model-hash
    { name = "Vapid Rumpo (van)", hash = "0xF1F7FF01F23FE089", price = 15000, dashcam = 0.55, wind = 0.95 }, -- vise-validate: model-hash
    { name = "Vapid Speedo (van)", hash = "0xFBE64412FD712CE6", price = 25000, dashcam = 0.60, wind = 0.90 }, -- vise-validate: model-hash
    { name = "Bravado Youga XL (van)", hash = "0x96E180FBD7265F71", price = 45000, dashcam = 0.65, wind = 0.85 }, -- vise-validate: model-hash
    { name = "Osprey Journey (camper)", hash = "0x21D5061307A28EDC", price = 90000, dashcam = 0.80, wind = 0.75 }, -- vise-validate: model-hash
    { name = "Vapid Sandking XL (4x4)", hash = "0x5414B212485DF7C9", price = 150000, dashcam = 0.85, wind = 0.60 }, -- vise-validate: model-hash
    { name = "Brute Riot (armored)", hash = "0x0BB9FDEFC4BDE3DB", price = 300000, dashcam = 1.00, wind = 0.35 }, -- vise-validate: model-hash
}
local WALLET = 0x96F2DE61                 -- PATHSET_PLAYER_CURRENCY
local BANK = 0x545AA73A                   -- PATHSET_PLAYER_CURRENCY_BANK

-- Zones by distance from the storm's centre, inside out.
type Zone = {
    name: string,
    radius: number,
    weather: string,
    beaufort: number,
    wind: number,
    puddles: number,
    strike_every_s: number,   -- 0 = no strikes
    pay_per_s: number,        -- footage value per second filmed
}

local ZONES: { Zone } = {
    { name = "EYE WALL", radius = 250, weather = "hurricane", beaufort = 12, wind = 30, puddles = 1.0, strike_every_s = 3.5, pay_per_s = 120 },
    { name = "CORE", radius = 750, weather = "thunder", beaufort = 9, wind = 18, puddles = 0.9, strike_every_s = 6.0, pay_per_s = 45 },
    { name = "RAIN BANDS", radius = 1400, weather = "thunder", beaufort = 7, wind = 13, puddles = 0.75, strike_every_s = 0, pay_per_s = 12 },
    { name = "OUTER BANDS", radius = 2000, weather = "rain", beaufort = 5, wind = 9, puddles = 0.5, strike_every_s = 0, pay_per_s = 4 },
    { name = "STORM EDGE", radius = 2600, weather = "clouds", beaufort = 3, wind = 5.5, puddles = 0.15, strike_every_s = 0, pay_per_s = 0 },
}
local CLEAR: Zone = { name = "CLEAR", radius = math.huge, weather = "sunny", beaufort = 1, wind = 2, puddles = 0, strike_every_s = 0, pay_per_s = 0 }

-- Storm types. Each storm rolls one (rarer = bigger, longer, slower, wilder,
-- more viewers, better pay) and gets a name. Zone radii, wind and lightning
-- scale per storm; pay and viewers are multiplied where they're earned.
type StormType = {
    cat: string, label: string, weight: number, size: number, life: number,
    drift: number, wind: number, strikes: number, pay: number, viewers: number,
    eye_weather: string,
    -- Tornadoes: per-zone size (instead of one size) and their own zone names.
    tornado: boolean?, sizes: { number }?, zone_names: { string }?,
    game_wind: number?, -- the game's own wind (leaves, smoke, trees) if not the same as wind
}
local STORM_TYPES: { StormType } = {
    { cat = "TS", label = "Tropical Storm", weight = 30, size = 0.70, life = 6 * 60, drift = 5.0, wind = 0.65, strikes = 1.4, pay = 0.6, viewers = 0.5, eye_weather = "thunder" },
    { cat = "1", label = "Category 1 Hurricane", weight = 26, size = 0.85, life = 7 * 60, drift = 4.5, wind = 0.80, strikes = 1.2, pay = 0.8, viewers = 0.75, eye_weather = "hurricane" },
    { cat = "2", label = "Category 2 Hurricane", weight = 20, size = 1.00, life = 8 * 60, drift = 4.0, wind = 1.00, strikes = 1.0, pay = 1.0, viewers = 1.0, eye_weather = "hurricane" },
    { cat = "3", label = "Category 3 Hurricane", weight = 13, size = 1.15, life = 9 * 60, drift = 3.5, wind = 1.15, strikes = 0.85, pay = 1.35, viewers = 1.5, eye_weather = "hurricane" },
    { cat = "4", label = "Category 4 Hurricane", weight = 8, size = 1.30, life = 10 * 60, drift = 3.0, wind = 1.30, strikes = 0.7, pay = 1.8, viewers = 2.2, eye_weather = "hurricane" },
    { cat = "5", label = "Category 5 Hurricane", weight = 3, size = 1.50, life = 12 * 60, drift = 2.5, wind = 1.50, strikes = 0.55, pay = 2.6, viewers = 3.5, eye_weather = "hurricane" },
    -- Tornadoes: a tight funnel (45-65 m) inside a small storm cell, fast and short-lived.
    { cat = "EF2", label = "EF2 Tornado [EXPERIMENTAL]", weight = 9, size = 1, life = 4 * 60 + 30, drift = 11, wind = 1.25, strikes = 0.8, pay = 2.0, viewers = 2.6, eye_weather = "thunder", game_wind = 0.22,
        tornado = true, sizes = { 0.18, 0.6, 0.7, 0.8, 0.9 }, zone_names = { "FUNNEL", "INFLOW", "WALL CLOUD", "RAIN CURTAIN", "STORM EDGE" } },
    { cat = "EF4", label = "EF4 Tornado [EXPERIMENTAL]", weight = 4, size = 1, life = 5 * 60, drift = 13, wind = 1.6, strikes = 0.7, pay = 3.2, viewers = 4.2, eye_weather = "thunder", game_wind = 0.28,
        tornado = true, sizes = { 0.26, 0.7, 0.8, 0.9, 1.0 }, zone_names = { "FUNNEL", "INFLOW", "WALL CLOUD", "RAIN CURTAIN", "STORM EDGE" } },
}
local STORM_NAMES = {
    "Alba", "Bram", "Celia", "Dorian", "Elena", "Felix", "Gina", "Hector", "Inez", "Jasper",
    "Kira", "Leon", "Marisol", "Nico", "Odessa", "Paulo", "Quinn", "Rosa", "Silas", "Tamsin",
    "Ulises", "Vera", "Wade", "Ximena", "Yusuf", "Zelda", "Amaya", "Bodhi", "Catalina", "Dante",
    "Esme", "Fausto", "Greer", "Hollis", "Ivy", "Joaquin", "Lark", "Mateo", "Noemi", "Orion",
}
local BASE_ZONES: { Zone } = {}
for i, z in ipairs(ZONES) do
    BASE_ZONES[i] = table.clone(z)
end
local storm_type: StormType = STORM_TYPES[3]
local storm_name = ""

-- Scales the zones (in place, so everything reading ZONES follows) for a type.
local function apply_type(t: StormType)
    storm_type = t
    for i, base in ipairs(BASE_ZONES) do
        local z = ZONES[i]
        z.radius = base.radius * (if t.sizes ~= nil then t.sizes[i] else t.size)
        z.name = if t.zone_names ~= nil then t.zone_names[i] else base.name
        -- Tornadoes keep the town's wind low (their danger is the funnel itself): strong
        -- game wind fills the air with leaves and smears the funnel's smoke sideways.
        local gw = t.game_wind or t.wind
        z.wind = base.wind * gw
        z.beaufort = math.min(12, math.floor(base.beaufort * (0.6 + 0.4 * gw) + 0.5))
        z.strike_every_s = base.strike_every_s * t.strikes
    end
    ZONES[1].weather = t.eye_weather
    CONFIG.lifetime_s = t.life
    CONFIG.drift_mps = t.drift
end

local function storm_title(): string
    if storm_type.tornado then
        return "Tornado " .. storm_name
    end
    if storm_type.cat == "TS" then
        return "Tropical Storm " .. storm_name
    end
    return "Hurricane " .. storm_name
end

-- ---------------------------------------------------------------------------
-- Saved settings and earnings
-- ---------------------------------------------------------------------------

-- Every vise.storage.set rewrites this script's whole save file on disk (a new file,
-- flushed, then swapped in) on the game's frame: several milliseconds each. save()
-- used to make 9 of them in one frame (ending a storm, selling footage: 40-120 ms
-- hitches in vise.log). Now values are only written when they changed, and at most
-- one key per frame (persist.step from the tick); persist.flush writes the rest at once
-- (unload / shutdown).
local persist = { last = {} :: { [string]: any }, pending = {} :: { [string]: any } }
function persist.put(key: string, value: any)
    if persist.last[key] == value then
        persist.pending[key] = nil
    else
        persist.pending[key] = value
    end
end
function persist.step()
    local key, value = next(persist.pending)
    if key ~= nil then
        persist.pending[key] = nil
        if vise.storage.set(key, value) then
            persist.last[key] = value
        end
    end
end
function persist.flush()
    while next(persist.pending) ~= nil do
        persist.step()
    end
end

local function load(key: string, fallback: any): any
    local v = vise.storage.get(key)
    persist.last[key] = v
    if v == nil then
        return fallback
    end
    return v
end

local auto_storms: boolean = load("auto_storms", true)
-- Storm settings (Chaser HQ > SETTINGS): how long between automatic storms, and how
-- often a storm is a tornado. Grouped in one table to stay under the 200-local limit.
local storm_opts = {
    GAPS = { { name = "5 MIN", min = 5 }, { name = "15 MIN", min = 15 }, { name = "30 MIN", min = 30 }, { name = "45 MIN", min = 45 },
        { name = "1 HOUR", min = 60 }, { name = "2 HOURS", min = 120 }, { name = "5 HOURS", min = 300 }, { name = "10 HOURS", min = 600 } },
    TORNADO = { { name = "OFF", mult = 0 }, { name = "SOMETIMES", mult = 1 }, { name = "OFTEN", mult = 3 }, { name = "ONLY", mult = -1 } },
    gap = load("storm_gap", 2) :: number,
    -- Photo tools (VISE Menu page): a "still" storm forms close by and doesn't move or age.
    frozen = false,
    photo = false, -- the next start_storm is a photo spawn (close, frozen)
    tornado = load("tornado_mode", 2) :: number,
    -- Language (Chaser HQ > SETTINGS, VISE Menu page): lib/storm_lang.luau. Kept in this
    -- table, not a local of its own (this file is at Luau's 200-local limit).
    lang = require("storm_lang"),
    -- Viewer bonus from the chaser rank (storm_contracts.luau, "contract_bonus"): 0 .. 0.5.
    viewer_bonus = 0.0,
    -- Career mode: contracts and the chaser rank count (storm_contracts.luau), and storms only
    -- come on their own: no starting, photo-spawning, freezing or picking the next storm's type.
    career = load("career_mode", false) :: boolean,
    CAREER_BLOCK = { start_storm = true, start_tornado = true, photo_storm = true, photo_tornado = true, toggle_freeze = true },
}
storm_opts.lang.init({ owner = true })
if storm_opts.GAPS[storm_opts.gap] == nil then
    storm_opts.gap = 2
end
if storm_opts.TORNADO[storm_opts.tornado] == nil then
    storm_opts.tornado = 2
end
local show_hud: boolean = load("show_hud", true)
local hud_right: boolean = load("hud_right2", false) -- left by default; right keeps clear of other mods' cards
-- Twitch chat (filled in by the Twitch section) and storm sirens, toggled in Chaser HQ > SETTINGS.
-- filter: chat filter for real Twitch chat ("strict" | "slurs" | "off"), see lib/storm_filter.luau.
local twitch_ui = { enabled = load("twitch_chat", true) :: boolean, connected = false, channel = "",
    filter = load("chat_filter", "strict") :: string }
if twitch_ui.filter ~= "off" and twitch_ui.filter ~= "slurs" then
    twitch_ui.filter = "strict"
end
local sirens_on: boolean = load("sirens", true)
local owned: { [number]: boolean } = { [1] = true }
do
    local raw = vise.storage.get("owned_vehicles")
    persist.last.owned_vehicles = raw
    if type(raw) == "string" then
        for n in string.gmatch(raw, "%d+") do
            local i = tonumber(n)
            if i ~= nil and VEHICLES[i] ~= nil then
                owned[i] = true
            end
        end
    end
end
local vehicle_pick: number = load("vehicle_pick2", 1)
if type(vehicle_pick) ~= "number" or VEHICLES[vehicle_pick] == nil or not owned[vehicle_pick] then
    vehicle_pick = 1
end
local account: number = load("account", 0)
local earned: number = load("earned", 0)
local best_storm: number = load("best_storm", 0)
local storms_chased: number = load("storms_chased", 0)

local function save()
    persist.put("auto_storms", auto_storms)
    persist.put("storm_gap", storm_opts.gap)
    persist.put("tornado_mode", storm_opts.tornado)
    persist.put("career_mode", storm_opts.career)
    persist.put("show_hud", show_hud)
    persist.put("hud_right2", hud_right)
    persist.put("vehicle_pick2", vehicle_pick)
    local ids: { number } = {}
    for i in pairs(owned) do
        table.insert(ids, i)
    end
    table.sort(ids) -- (pairs order varies; sorted, an unchanged list is never rewritten)
    local list: { string } = {}
    for _, v in ipairs(ids) do
        table.insert(list, tostring(v))
    end
    persist.put("owned_vehicles", table.concat(list, ","))
    persist.put("account", account)
    persist.put("earned", earned)
    persist.put("best_storm", best_storm)
    persist.put("storms_chased", storms_chased)
end

-- ---------------------------------------------------------------------------
-- Small helpers
-- ---------------------------------------------------------------------------

local seed = 0x2F6E2B1
local function rand(): number
    return math.random()
end

local function clamp(v: number, lo: number, hi: number): number
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function lerp(a: number, b: number, t: number): number
    return a + (b - a) * t
end

local function money(n: number): string
    local s = tostring(math.floor(n + 0.5))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then out = out:sub(2) end
    return "$" .. out
end

local warned: { [string]: boolean } = {}
local function warn_once(key: string, msg: string)
    if not warned[key] then
        warned[key] = true
        vise.log(TAG .. msg)
    end
end

-- Small banner on the mod's own HUD instead of the game's big hint card.
type Toast = { title: string, body: string, left: number, total: number }
local toasts: { Toast } = {}
local function hint(title: string, body: string, seconds: number?)
    local t = seconds or 5
    table.insert(toasts, { title = title, body = body, left = t, total = t })
    if #toasts > 3 then
        table.remove(toasts, 1)
    end
end

local function player_ped(): string?
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and vise.native.handle_valid(ped) then
        return ped
    end
    return nil
end

local function ped_pos(ped: string): (boolean, number, number, number)
    local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok or type(x) ~= "number" then
        return false, 0, 0, 0
    end
    return true, x, y, z
end

local function on_foot(ped: string): boolean
    local ok, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
    return ok and foot == true
end

-- Filming = your phone is out (camera up). The probe below logs every phone and
-- camera signal the game gives, each time one changes, so the exact camera
-- check can be pinned down from vise.log.
local function try(name: string, sig: string, ...): any
    local ok, v = pcall(N, name, sig, ...)
    if ok then
        return v
    end
    return nil
end

local probe_last = ""
local CAMERA_STATE = 13
-- Phone states logged once each (to learn selfie mode's state); kept in a table, no new local.
local phone_seen: { [number]: boolean } = {}
local function is_filming(ped: string): boolean
    -- Phone states seen in game: 9 = home screen, 13 = camera open, 5 = putting it away.
    local state = try("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
    -- 13 = camera, 14 = selfie camera (seen in game).
    if state == CAMERA_STATE or state == 14 then
        return true
    end
    if type(state) == "number" and state >= 0 and not phone_seen[state] then
        phone_seen[state] = true
        vise.log(TAG .. "phone state " .. tostring(state) .. " seen")
    end
    -- Selfie mode (and any other camera view) may use another phone state:
    -- ask the game whether the phone camera is active.
    if type(state) == "number" and state >= 0 then
        local okc, on = pcall(N, "MOBILE::_IS_CELL_CAM_ACTIVE_FOR_PED", "h->b", ped)
        if okc and on == true then
            return true
        end
    end
    return false
end


-- ---------------------------------------------------------------------------
-- Weather
-- ---------------------------------------------------------------------------

local cur_beaufort = -1
local weather_dirty = false

local function apply_weather(from: Zone, to: Zone, t: number)
    weather_dirty = true
    pcall(N, "MISC::SET_CURR_WEATHER_STATE", "u32,u32,f32,b->", vise.joaat(from.weather), vise.joaat(to.weather), clamp(t, 0, 1), true)
    local b = math.floor(lerp(from.beaufort, to.beaufort, t) + 0.5)
    if b ~= cur_beaufort then
        cur_beaufort = b
        pcall(N, "WATER::_OVERRIDE_OCEAN_BEAUFORT_SCALE", "i32,b->", b, true)
    end
    pcall(N, "MISC::_SET_PUDDLE_LEVEL_OVERRIDE", "f32->", lerp(from.puddles, to.puddles, t))
    pcall(N, "MISC::SET_WIND_SPEED", "f32->", lerp(from.wind, to.wind, t))
end

local function restore_weather()
    if not weather_dirty then
        return
    end
    weather_dirty = false
    cur_beaufort = -1
    pcall(N, "MISC::CLEAR_OVERRIDE_WEATHER", "->")
    pcall(N, "MISC::CLEAR_WEATHER_TYPE_PERSIST", "->")
    pcall(N, "MISC::_SET_WEATHER_TYPE_FROZEN", "b->", false)
    pcall(N, "WATER::_OVERRIDE_OCEAN_BEAUFORT_SCALE", "i32,b->", -1, false)
    pcall(N, "MISC::_CLEAR_PUDDLE_LEVEL_OVERRIDE", "->")
    pcall(N, "MISC::SET_WIND_SPEED", "f32->", -1.0)
end

-- The way the camera faces, as a unit vector on the ground (nil if the game won't say).
local function cam_forward(): (number?, number?)
    local ok, _rx, _ry, rz = pcall(N, "CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
    if not ok or type(rz) ~= "number" then
        warn_once("camrot", "camera direction unavailable: " .. tostring(_rx))
        return nil, nil
    end
    local yaw = rz
    if math.abs(yaw) > 7 then
        yaw = math.rad(yaw) -- degrees, not radians
    end
    return -math.sin(yaw), math.cos(yaw)
end

-- Is a lightning bolt at (x, y) on screen? Asks the game first; falls back to
-- "within 30 degrees of where the camera points".
local function strike_on_screen(x: number, y: number, z: number, px: number, py: number): boolean
    -- The game's sphere-visible check says "yes" far too often, so the strike
    -- must also be within 30 degrees of where the camera points.
    local ok, vis = pcall(N, "CAMERA::IS_SPHERE_VISIBLE", "v3,f32->b", x, y, z + 40, 25.0)
    if ok and vis == false then
        return false
    end
    local fx, fy = cam_forward()
    if fx == nil then
        return ok and vis == true
    end
    local dx, dy = x - px, y - py
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 1 then
        return true
    end
    return (dx * fx + dy * (fy :: number)) / len >= math.cos(math.rad(30))
end

-- Drops a bolt near the player. While filming, most bolts land in front of the
-- camera so a money shot is possible. Returns the strike's place and distance.
local function strike_near(px: number, py: number, pz: number, aim: boolean): (number, number, number)
    local dist = lerp(CONFIG.strike_min_m, CONFIG.strike_max_m, rand())
    local dx, dy
    local fx, fy = nil, nil
    if aim and rand() < 0.65 then
        fx, fy = cam_forward()
    end
    if fx ~= nil then
        local spread = (rand() - 0.5) * math.rad(40)
        local c, sn = math.cos(spread), math.sin(spread)
        dx, dy = fx * c - (fy :: number) * sn, fx * sn + (fy :: number) * c
    else
        local ang = rand() * math.pi * 2
        dx, dy = math.cos(ang), math.sin(ang)
    end
    local x, y = px + dx * dist, py + dy * dist
    local ok = pcall(N, "MISC::_FORCE_LIGHTNING_STRIKE_AT_COORDS", "v3->", x, y, pz)
    if not ok then
        warn_once("strike", "lightning at coordinates unavailable; using flashes")
        pcall(N, "MISC::FORCE_LIGHTNING_FLASH", "->")
    end
    return x, y, dist
end

-- ---------------------------------------------------------------------------
-- Storm state
-- ---------------------------------------------------------------------------

local storm_on = false
local sx, sy, sz = 0.0, 0.0, 0.0     -- storm centre
local vx, vy = 0.0, 0.0              -- drift
local storm_age = 0.0
local idle_timer = 0.0
local blip_id: number? = nil
local blip_timer = 0.0

local zone: Zone = CLEAR
local shown: Zone = CLEAR            -- what the weather is blended to now
local blend_from: Zone = CLEAR
local blend_t = 1.0
local strike_timer = 0.0
local next_strike = 0.0      -- this strike's interval, rolled once
local storm_fade = 1.0       -- 1 until the storm's last minute, then down to 0
local weather_settled = false
local weather_refresh = 0.0

local filming = false
local dashcam = false
local footage_value = 0.0
local filmed_s = 0.0
local money_shots = 0
local dist_m = 0.0
local status = "Waiting for a storm"

local pending_start = false
local pending_end = false

-- The storm's own map icon (storm_chaser_icon.png beside this script), set up
-- once the game's map is ready. Until then, or if it is refused, the marker is
-- a plain red waypoint.
local ICON = { done = false, tries = 0, wait = 0.0, style = nil :: number? }
local function make_icon(dt: number): boolean
    if ICON.done then
        return false
    end
    ICON.wait -= dt
    if ICON.wait > 0 then
        return false
    end
    ICON.wait = 1.0
    ICON.tries += 1
    local g = (vise :: any).gameui
    local m = if type(g) == "table" then g.map else nil
    if type(m) ~= "table" or type(m.sprite_add) ~= "function" or type(m.style_add) ~= "function" then
        ICON.done = true
        vise.log(TAG .. "this VISE has no custom map icons; the storm uses a red marker")
        return false
    end
    local row: number? = nil
    if type(m.row_add) == "function" then
        local _, r = pcall(m.row_add, "storm_chaser_row", { label = "Storm Chaser" })
        if type(r) == "number" and r ~= 0 then
            row = r
        end
    end
    local _, sp, why = pcall(m.sprite_add, "storm_chaser_icon", { image = "storm_chaser_icon.png", shape = "circle", fit = "cover", ground = 0x5E35B1 })
    if type(sp) ~= "number" or sp == 0 then
        _, sp, why = pcall(m.sprite_add, "storm_chaser_icon", { image = "storm_chaser_icon.png" })
    end
    if type(sp) ~= "number" or sp == 0 then
        if ICON.tries >= 15 then
            ICON.done = true
            vise.log(TAG .. "storm icon refused: " .. tostring(why or sp))
        end
        return false
    end
    local _, st, why2 = pcall(m.style_add, "storm_chaser_style",
        { parent = vise.joaat("blip_style_objective"), category = row, sprite = sp, sprite_color = 0xFFFFFF })
    if type(st) ~= "number" or st == 0 then
        if ICON.tries >= 15 then
            ICON.done = true
            vise.log(TAG .. "storm marker style refused: " .. tostring(why2 or st))
        end
        return false
    end
    ICON.style = st
    ICON.done = true
    vise.log(TAG .. "storm icon ready")
    return true
end

local function remove_blip()
    if blip_id ~= nil then
        pcall(GameUI.remove_blip, blip_id)
        blip_id = nil
    end
end

local function place_blip()
    if blip_id ~= nil then
        local ok, moved = pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->b", blip_id, sx, sy, sz)
        if ok and moved == true then
            return
        end
        remove_blip()
    end
    local opts: any = { coords = { sx, sy, sz }, scale = 1.3, text = storm_opts.lang.t("Storm cell") }
    if ICON.style ~= nil then
        opts.style = ICON.style
    else
        opts.color = vise.joaat("COLOR_RED")
    end
    local id, err = GameUI.blip(opts)
    if type(id) == "number" then
        blip_id = id
    else
        warn_once("blip", "map marker unavailable: " .. tostring(err))
    end
end

local function zone_for(d: number): Zone
    for _, z in ipairs(ZONES) do
        if d <= z.radius then
            return z
        end
    end
    return CLEAR
end

local forced_cat: number? = nil -- menu can force a category for the next storm
-- Career mode on or off (Chaser HQ > SETTINGS, the phone, the VISE Menu page).
storm_opts.set_career = function(on: boolean)
    storm_opts.career = on
    if on then
        storm_opts.frozen = false
        storm_opts.photo = false
        forced_cat = nil
        hint(storm_opts.lang.t("CAREER MODE ON"), storm_opts.lang.t("Storms come on their own. Weazel News contracts count."), 6)
    else
        hint(storm_opts.lang.t("CAREER MODE OFF"), storm_opts.lang.t("Free play: start storms any time. Contracts are paused."), 6)
    end
    save()
end
storm_opts.career_says_no = function()
    hint(storm_opts.lang.t("CAREER MODE"), storm_opts.lang.t("Storms come on their own. Turn career mode off to start one."), 5)
end
local name_i = 0

local function roll_type(): StormType
    if forced_cat ~= nil then
        local t = STORM_TYPES[forced_cat :: number]
        forced_cat = nil
        if not storm_opts.career then -- career mode: the next storm's type isn't picked
            return t
        end
    end
    -- Tornado setting: OFF = never, SOMETIMES = normal odds, OFTEN = 3x, ONLY = tornadoes only.
    local mult = storm_opts.TORNADO[storm_opts.tornado].mult
    local function w(t: StormType): number
        if t.tornado == true then
            return if mult < 0 then t.weight else t.weight * mult
        end
        return if mult < 0 then 0 else t.weight
    end
    local total = 0
    for _, t in ipairs(STORM_TYPES) do
        total += w(t)
    end
    if total <= 0 then
        return STORM_TYPES[1]
    end
    local r = rand() * total
    for _, t in ipairs(STORM_TYPES) do
        r -= w(t)
        if w(t) > 0 and r <= 0 then
            return t
        end
    end
    return STORM_TYPES[1]
end

-- Keeping storms over land: the game's water height test says whether a spot is sea
-- (or a lake). Storms form over land and steer away from water ahead of them.
-- They also keep off the airports (user request): GTA VI 1.0.2.1 has no ZONE::
-- natives (VISE docs/re-deep/zones-pathfind-scripts-1.0.2.1.md section 1.1), so the
-- airports are boxes around VISE's own POI coordinates
-- (plugins/vise-menu/src/world_poi_catalog.hpp), padded by `pad` metres.
-- (One table: this file is close to Luau's 200-local limit.)
local land = { buf = buffer.create(4), said = false, said_air = false, steer_t = 0.0, heading = nil :: number?, works = true,
    airports = {
        -- Vice City International: VCIA terminals/hangars, Autograph Aviation, Hangar
        -- Services Vice, "Airport Run" and "Vice City Airport Central" POIs span
        -- x -2707.4..-1685.3, y -871.8..149.9.
        { name = "VCIA", x0 = -2707.4, x1 = -1685.3, y0 = -871.8, y1 = 149.9, pad = 300 },
        -- H J Edwards Airport: two POIs at (-5918.5, -2384.3) and (-5894.4, -2456.2).
        { name = "H J Edwards", x0 = -5918.5, x1 = -5894.4, y0 = -2456.2, y1 = -2384.3, pad = 500 },
    } }
function land.water(x: number, y: number): boolean
    if not land.works then
        return false
    end
    local ok, r = pcall(N, "WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, 150.0, land.buf)
    if not ok then
        land.works = false
        vise.log(TAG .. "water test unavailable (" .. tostring(r) .. "); storms can go over water")
        return false
    end
    return r == true
end
-- Name of the airport a spot is on (inside its padded box), or nil.
function land.airport(x: number, y: number): string?
    for _, a in ipairs(land.airports) do
        if x >= a.x0 - a.pad and x <= a.x1 + a.pad and y >= a.y0 - a.pad and y <= a.y1 + a.pad then
            return a.name
        end
    end
    return nil
end
-- What keeps a storm off a spot: "airport", "water" or nil (cheap box test first).
function land.avoid(x: number, y: number): string?
    if land.airport(x, y) ~= nil then
        return "airport"
    end
    return if land.water(x, y) then "water" else nil
end
-- How many of five spots (centre + four around at radius r) are water or airport.
function land.wet(x: number, y: number, r: number): number
    local n = if land.avoid(x, y) ~= nil then 1 else 0
    for i = 0, 3 do
        local a = i * math.pi / 2
        if land.avoid(x + math.cos(a) * r, y + math.sin(a) * r) ~= nil then
            n += 1
        end
    end
    return n
end
-- Turns the storm away from water or an airport it's heading into (checked every 2 s).
function land.steer(dt: number)
    land.steer_t -= dt
    if land.steer_t <= 0 then
        land.steer_t = 2
        local sp = math.max(0.1, math.sqrt(vx * vx + vy * vy))
        local look = math.max(350, ZONES[1].radius * 1.5, sp * 40)
        local base = math.atan2(vy, vx)
        local function ahead(a: number): string?
            return land.avoid(sx + math.cos(a) * look, sy + math.sin(a) * look)
        end
        land.heading = nil
        local why = ahead(base) or land.avoid(sx, sy)
        if why ~= nil then
            for _, deg in ipairs({ 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 }) do
                local a = base + math.rad(deg)
                if ahead(a) == nil then
                    land.heading = a
                    break
                end
            end
            if why == "airport" then
                if not land.said_air then
                    land.said_air = true
                    vise.log(TAG .. "storm heading for the airport; turning away" .. (if land.heading ~= nil then "" else " (no clear heading found)"))
                end
            elseif not land.said then
                land.said = true
                vise.log(TAG .. "storm heading for water; turning " .. (if land.heading ~= nil then "inland" else "(no land found ahead)"))
            end
        end
    end
    local target = land.heading
    if target ~= nil then
        -- Turn toward the inland heading, at most 0.35 rad (20 degrees) a second.
        local cur = math.atan2(vy, vx)
        local diff = (target - cur + math.pi) % (2 * math.pi) - math.pi
        local step = clamp(diff, -0.35 * dt, 0.35 * dt)
        local c, sn = math.cos(step), math.sin(step)
        vx, vy = vx * c - vy * sn, vx * sn + vy * c
    end
end

local function start_storm(px: number, py: number, pz: number)
    apply_type(roll_type())
    name_i = (name_i + 1 + math.floor(rand() * 3)) % #STORM_NAMES
    storm_name = STORM_NAMES[name_i + 1]
    -- Pick a spot over land and off the airports: up to 32 tries, else the clearest one.
    local ang, d = 0.0, 0.0
    local best = 99
    for _ = 1, 32 do
        local a = rand() * math.pi * 2
        local dd = if storm_opts.photo then (if storm_type.tornado then lerp(350, 450, rand()) else lerp(700, 900, rand()))
            else lerp(CONFIG.spawn_min_m, CONFIG.spawn_max_m, rand())
        local w = land.wet(px + math.cos(a) * dd, py + math.sin(a) * dd, ZONES[1].radius)
        if w < best then
            best, ang, d = w, a, dd
        end
        if w == 0 then
            break
        end
    end
    if best > 0 then
        vise.log(TAG .. "no clear spot found; using one with " .. best .. "/5 water/airport")
    end
    land.heading, land.steer_t, land.said, land.said_air = nil, 0, false, false
    sx, sy, sz = px + math.cos(ang) * d, py + math.sin(ang) * d, pz
    -- Drift roughly across the player's area, not straight away from it.
    local drift_ang = ang + math.pi + (rand() - 0.5) * 1.6
    vx, vy = math.cos(drift_ang) * CONFIG.drift_mps, math.sin(drift_ang) * CONFIG.drift_mps
    storm_on = true
    storm_age = 0
    storm_opts.frozen = storm_opts.photo
    if storm_opts.photo then
        storm_opts.photo = false
        vx, vy = 0, 0
        vise.log(TAG .. "photo storm: frozen in place")
    end
    footage_value, filmed_s, money_shots = 0, 0, 0
    blip_timer = 0
    place_blip()
    status = "Storm forming"
    local L = storm_opts.lang
    hint(L.t(if storm_type.tornado then "TORNADO WARNING  [EXPERIMENTAL]" else "SEVERE WEATHER ALERT"), L.t("%s (%s) forming %.1f km away", L.title(storm_title()),
        if storm_type.tornado or storm_type.cat == "TS" then storm_type.cat else L.t("CAT %s", storm_type.cat), d / 1000), 7)
    vise.log(string.format(TAG .. "%s (cat %s) formed at %.0f %.0f, %.0f m away", storm_title(), storm_type.cat, sx, sy, d))
end

-- ---------------------------------------------------------------------------
-- Footage library and the wallet
-- ---------------------------------------------------------------------------
-- Each storm's footage is kept as a clip and sold from Chaser HQ. Fresh
-- footage sells best: a clip loses value as play time passes (to 30% after
-- three in-game days, about 2.4 hours of play). At most 10 clips are kept; an
-- 11th sells the oldest.

type Clip = { title: string, base: number, age: number, secs: number, shots: number }
local clips: { Clip } = {}
local CLIP_LIFE = 3 * 48 * 60 -- three in-game days in real seconds
local MAX_CLIPS = 10

do
    local raw = vise.storage.get("clips")
    persist.last.clips = raw
    if type(raw) == "string" then
        for entry in string.gmatch(raw, "[^;]+") do
            local t, b, a, sc, sh = string.match(entry, "^(.-)|(%d+)|(%d+)|(%d+)|(%d+)$")
            if t ~= nil then
                table.insert(clips, { title = t, base = tonumber(b) :: number, age = tonumber(a) :: number, secs = tonumber(sc) :: number, shots = tonumber(sh) :: number })
            end
        end
    end
end

local function save_clips()
    local parts = {}
    for _, c in ipairs(clips) do
        table.insert(parts, string.format("%s|%d|%d|%d|%d", (string.gsub(c.title, "[|;]", " ")), math.floor(c.base), math.floor(c.age), math.floor(c.secs), c.shots))
    end
    persist.put("clips", table.concat(parts, ";"))
end

local function clip_value(c: Clip): number
    return math.floor(c.base * math.max(0.3, 1 - (c.age / CLIP_LIFE) * 0.7) + 0.5)
end

local function clip_age_label(c: Clip): string
    if c.age < 48 * 60 then return "fresh" end
    if c.age < 2 * 48 * 60 then return "1 day old" end
    if c.age < CLIP_LIFE then return "2 days old" end
    return "old news"
end

local function wallet_balance(): number?
    local ok, bal = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, 0)
    if ok and type(bal) == "number" and bal >= 0 then
        return bal
    end
    return nil
end

local function pay_out(amount: number): boolean
    local ok, bal = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, amount)
    if ok and type(bal) == "number" and bal >= 0 then
        earned += amount
        return true
    end
    account += amount
    return false
end

local function bank_balance(): number?
    local ok, bal = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", BANK, 0)
    if ok and type(bal) == "number" and bal >= 0 then
        return bal
    end
    return nil
end

-- Pays from your wallet first, then the bank for the rest.
local function spend(price: number): (boolean, string)
    local cash = wallet_balance()
    local bank = bank_balance()
    if cash == nil and bank == nil then
        return false, storm_opts.lang.t("Can't read your wallet or bank right now")
    end
    cash, bank = cash or 0, bank or 0
    if cash + bank < price then
        return false, storm_opts.lang.t("You need %s more (wallet + bank)", money(price - cash - bank))
    end
    local from_cash = math.min(cash, price)
    local from_bank = price - from_cash
    if from_cash > 0 then
        local ok, after = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, -from_cash)
        if not (ok and type(after) == "number" and after >= 0) then
            return false, storm_opts.lang.t("The payment didn't go through")
        end
    end
    if from_bank > 0 then
        local ok, after = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", BANK, -from_bank)
        if not (ok and type(after) == "number" and after >= 0) then
            if from_cash > 0 then
                pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, from_cash) -- refund the wallet part
            end
            return false, storm_opts.lang.t("The bank payment didn't go through")
        end
        vise.log(TAG .. "paid " .. money(from_cash) .. " cash + " .. money(from_bank) .. " from the bank")
    end
    return true, ""
end

local function sell_clip(i: number): number
    local c = clips[i]
    if c == nil then
        return 0
    end
    local v = clip_value(c)
    table.remove(clips, i)
    pay_out(v)
    save_clips()
    save()
    return v
end

-- Pure storage: safe at shutdown too.
local function add_clip(title: string, value: number, secs: number, shots: number)
    if value <= 0 then
        return
    end
    if #clips >= MAX_CLIPS then
        local v = clip_value(clips[1])
        table.remove(clips, 1)
        pay_out(v)
        hint(storm_opts.lang.t("OLDEST CLIP SOLD  %s", money(v)), storm_opts.lang.t("Library full (10 clips)"), 5)
    end
    table.insert(clips, { title = title, base = math.floor(value + 0.5), age = 0, secs = math.floor(secs), shots = shots })
    save_clips()
end

local pay_tips: () -> () -- defined with the Snapmatic stream below

local function end_storm(reason: string)
    if not storm_on then
        return
    end
    storm_on = false
    storm_opts.frozen = false
    zone, dist_m, storm_fade = CLEAR, 0, 1
    remove_blip()
    pay_tips()
    local pay = math.floor(footage_value + 0.5)
    storms_chased += 1
    if pay > 0 then
        if pay > best_storm then
            best_storm = pay
        end
        add_clip(storm_title() .. (if storm_type.cat == "TS" then "" elseif storm_type.tornado then " (" .. storm_type.cat .. ")" else " (Cat " .. storm_type.cat .. ")"), pay, filmed_s, money_shots)
        local L = storm_opts.lang
        local extra = if money_shots == 1 then L.t(", 1 money shot") elseif money_shots > 1 then L.t(", %d money shots", money_shots) else ""
        hint(L.t("FOOTAGE SAVED  %s", money(pay)), L.t("%d s%s - sell it in Chaser HQ (F6)", math.floor(filmed_s), extra), 7)
    else
        hint(storm_opts.lang.t("STORM OVER"), storm_opts.lang.t("No usable footage this time"), 5)
    end
    save()
    idle_timer = 0
    status = "Waiting for a storm"
    vise.log(string.format(TAG .. "storm ended (%s), footage clip %d", reason, pay))
end

-- ---------------------------------------------------------------------------
-- The storm chaser truck
-- ---------------------------------------------------------------------------

local truck: string? = nil
local hq_showing = false -- Chaser HQ open (told to the radar so it hides)
-- The chase vehicle's map marker (pv.tick below). A coordinate blip moved to the
-- vehicle: BLIP_ADD_FOR_ENTITY makes no blip on 1.0.2.1 (storm_delivery's log), so
-- it follows the vehicle the way VISE's compat mapMarkerAddForEntity does.
local pv = { id = nil :: number?, veh = nil :: string?, t = 0.0, check = 0.0, x = 0.0, y = 0.0, z = 0.0,
    gt = 0.0, gtries = 0, goff = false, gseen = false, unowned = nil :: string? }
local in_truck = false
type Order = { phase: string, waited: number, x: number, y: number, z: number, h: number, pre: string?, pre_done: boolean?, name: string, idx: number }
local order: Order? = nil
local pending_truck = false
local truck_model: string = VEHICLES[vehicle_pick].hash
local truck_index = vehicle_pick -- which VEHICLES entry the current truck is
local moved_account = false
local account_retry = 0

local function exists(e: string?): boolean
    if e == nil or not vise.native.handle_valid(e) then
        return false
    end
    local ok, yes = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", e)
    return ok and yes == true
end

function pv.drop()
    if pv.id ~= nil then
        pcall(GameUI.remove_blip, pv.id)
        pv.id = nil
    end
    pv.veh = nil
end

-- The blip the game itself attached to the chase vehicle (its vehicle card marker),
-- or nil. MAP::GET_BLIP_FROM_ENTITY(entity, i32) -> i32 (docs/natives-verified-1.0.2.1.md;
-- the second argument's meaning is open, 0 and 1 are tried). Only a blip that sits on
-- the vehicle (within 25 m) counts, never our own marker, never any other car's.
function pv.game_blip(v: string, x: number, y: number, z: number): number?
    for _, filter in { 0, 1 } do
        local ok, g = pcall(N, "MAP::GET_BLIP_FROM_ENTITY", "h,i32->i32", v, filter)
        if not ok then
            pv.goff = true
            warn_once("gblip_err", "game's chase vehicle marker: lookup failed (" .. tostring(g) .. "), left alone")
            return nil
        end
        if type(g) == "number" and g ~= 0 and g ~= pv.id then
            local okc, bx, by, bz = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", g)
            if okc and type(bx) == "number" and type(by) == "number" and type(bz) == "number"
                and (bx - x) ^ 2 + (by - y) ^ 2 + (bz - z) ^ 2 <= 625 then
                return g
            end
            warn_once("gblip_far", string.format("game's chase vehicle marker: blip %d is not on the vehicle, left alone", g))
        end
    end
    return nil
end

-- Removes the game's own marker from the chase vehicle so only "Chase vehicle" shows.
-- MAP::REMOVE_BLIP acts only for the game script that made the blip and leaves
-- others' alone (VISE game_ui.luau), and ticks run under several scripts, so a refusal
-- is retried on later checks. Every few seconds, since the game may put it back.
function pv.hide_game(v: string, x: number, y: number, z: number)
    if not CONFIG.hide_game_truck_blip or pv.goff then
        return
    end
    local g = pv.game_blip(v, x, y, z)
    if g == nil then
        if not pv.gseen then
            warn_once("gblip_none", "game's chase vehicle marker: none found on the vehicle")
        end
        return
    end
    pv.gseen = true
    local b = buffer.create(4)
    buffer.writei32(b, 0, g)
    local ok, err = pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
    if not ok then
        pv.goff = true
        warn_once("gblip_rm_err", "game's chase vehicle marker: remove failed (" .. tostring(err) .. "), left alone")
        return
    end
    if buffer.readi32(b, 0) == 0 and pv.game_blip(v, x, y, z) ~= g then
        warn_once("gblip_gone", string.format("game's chase vehicle marker hidden (blip %d removed)", g))
        pv.gtries = 0
        return
    end
    pv.gtries += 1
    if pv.gtries == 10 then
        warn_once("gblip_kept", string.format("game's chase vehicle marker: the game keeps blip %d (remove refused 10 times)", g))
    end
end

-- Keeps one marker on the chase vehicle while it exists and you're not in it:
-- made for the current vehicle (a new delivery or re-adopt makes a new one),
-- moved with it, gone while you drive it or once the vehicle is gone.
function pv.tick(dt: number)
    if in_truck then
        pv.drop()
        return
    end
    pv.t -= dt
    if pv.t > 0 then
        return
    end
    pv.t = 0.2
    local v = truck
    if v == nil or not exists(v) then
        pv.drop()
        return
    end
    local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true)
    if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
        return
    end
    if pv.id ~= nil and pv.veh ~= v then
        pv.drop()
    end
    if pv.id ~= nil then
        -- Still on the map? (GET_BLIP_COORDS answers 0,0,0 for a blip the game dropped.)
        pv.check -= 0.2
        if pv.check <= 0 then
            pv.check = 3
            local okb, bx, by, bz = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", pv.id)
            if okb and bx == 0 and by == 0 and bz == 0 then
                pv.id = nil
            end
        end
    end
    if pv.id ~= nil then
        if (x - pv.x) ^ 2 + (y - pv.y) ^ 2 + (z - pv.z) ^ 2 >= 0.25 then
            local okm = pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->b", pv.id, x, y, z)
            if okm then
                pv.x, pv.y, pv.z = x, y, z
            else
                pv.drop()
            end
        end
        pv.gt -= 0.2
        if pv.gt <= 0 then
            pv.gt = 3
            pcall(pv.hide_game, v, x, y, z)
        end
        return
    end
    local opts: any = { coords = { x, y, z }, style = CONFIG.truck_blip_style,
        sprite = CONFIG.truck_blip_sprite, color = CONFIG.truck_blip_color, text = storm_opts.lang.t("Chase vehicle") }
    local okc, id, err = pcall(GameUI.blip, opts)
    if not (okc and type(id) == "number") then
        opts.text = nil -- no free-text labels here: the style's own name, unnamed
        okc, id, err = pcall(GameUI.blip, opts)
    end
    if okc and type(id) == "number" then
        pv.id, pv.veh, pv.check = id, v, 3
        pv.x, pv.y, pv.z = x, y, z
        warn_once("truck_blip_ok", string.format("chase vehicle marker on the map (style 0x%08X, sprite 0x%08X)",
            CONFIG.truck_blip_style, CONFIG.truck_blip_sprite))
    else
        pv.t = 5 -- don't ask the game every 0.2 s while it refuses
        warn_once("truck_blip", "chase vehicle marker unavailable: " .. tostring(if okc then err else id))
    end
end

local function release_model()
    pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", truck_model)
end

-- Keeps bystanders from reporting the chase vehicle as stolen (repeated every 3 s
-- while you drive it). All natives h,b-> unless noted (VISE docs/re-shards
-- sweep-veh-obj-systems / vehicles-customization 1.0.2.1; DOORS_LOCKED h,i32-> in
-- docs/natives-verified-1.0.2.1.md). CONFIG.truck_owned_flag: see CONFIG.
local function make_legal(v: string)
    if CONFIG.truck_owned_flag then
        -- Old behaviour: mark the chase vehicle as yours.
        pcall(N, "VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER", "h,b->", v, true)
        pcall(N, "VEHICLE::SET_VEHICLE_IS_STOLEN", "h,b->", v, false)
        pcall(N, "VEHICLE::SET_VEHICLE_IS_WANTED", "h,b->", v, false)
        pcall(N, "VEHICLE::SET_VEHICLE_NEEDS_TO_BE_HOTWIRED", "h,b->", v, false)
        warn_once("truck_legal", "truck: marked as owned (CONFIG.truck_owned_flag = true); anti-stolen: stolen/wanted/hotwire cleared")
        return
    end
    if pv.unowned ~= v then
        -- Once per vehicle: clear an owned mark set earlier (re-adopt after a reload,
        -- or a delivery made by an older storm_delivery), unlock, alarm off.
        pv.unowned = v
        local okc = pcall(N, "VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER", "h,b->", v, false)
        pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 1)
        pcall(N, "VEHICLE::SET_VEHICLE_ALARM", "h,b->", v, false)
        if not okc then
            warn_once("truck_unown_err", "truck: clearing the owned mark failed")
        end
    end
    pcall(N, "VEHICLE::SET_VEHICLE_IS_STOLEN", "h,b->", v, false)
    pcall(N, "VEHICLE::SET_VEHICLE_IS_WANTED", "h,b->", v, false)
    pcall(N, "VEHICLE::SET_VEHICLE_NEEDS_TO_BE_HOTWIRED", "h,b->", v, false)
    pcall(N, "VEHICLE::SET_VEHICLE_INFLUENCES_WANTED_LEVEL", "h,b->", v, false)
    warn_once("truck_legal", "truck: not marked as owned (owned mark cleared); anti-stolen: stolen/wanted/hotwire cleared, "
        .. "doesn't influence wanted level, doors unlocked, alarm off")
end

local function harden(veh: string)
    pcall(N, "VEHICLE::SET_VEHICLE_FIXED", "h->", veh)
    pcall(N, "VEHICLE::SET_VEHICLE_STRONG", "h,b->", veh, true)
    pcall(N, "VEHICLE::SET_VEHICLE_TYRES_CAN_BURST", "h,b->", veh, false)
    pcall(N, "VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", veh, false)
    pcall(N, "VEHICLE::SET_VEHICLE_DIRT_LEVEL", "h,f32->", veh, 0.0)
end

local function seat(ped: string, veh: string)
    pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, veh, -1)
end

-- Delivery state (storm_delivery.luau reports through "storm_delivery:status").
local deliv = { busy = false, t = 0.0, idx = 1, name = "", heard = false, failed_once = false,
    arrived = nil :: { x: number, y: number, z: number }?, adopt_t = 0.0 }
vise.events.on("storm_delivery:status", function(p: any)
    if type(p) ~= "table" or not deliv.busy then
        return
    end
    deliv.heard = true
    if p.state == "dispatched" then
        hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("On the way - about %d s out", math.floor(tonumber(p.eta_s) or 30)), 4)
    elseif p.state == "arrived" and type(p.x) == "number" then
        deliv.arrived = { x = p.x, y = p.y, z = p.z }
        deliv.adopt_t = 0
    elseif p.state == "failed" then
        vise.log(TAG .. "delivery failed: " .. tostring(p.reason) .. "; spawning in front instead")
        deliv.busy = false
        deliv.failed_once = true
        pending_truck = true
    end
end)

-- F8: bring the truck. An existing truck you're not in is moved to you;
-- otherwise one is delivered (see storm_delivery.luau).
local function call_truck(ped: string, px: number, py: number, pz: number)
    if order ~= nil then
        return
    end
    local okf, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
    if not okf or type(fx) ~= "number" then
        fx, fy = 0, 1
    end
    local x, y, z = px + fx * 6, py + (fy :: number) * 6, pz + 0.5
    local h = math.atan2(-fx, fy :: number)
    -- A different vehicle was picked: the old one stays where it is, a new one comes.
    if exists(truck) and truck_model ~= VEHICLES[vehicle_pick].hash then
        pv.drop()
        truck = nil
    end
    if exists(truck) then
        if in_truck then
            hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("You're already in it"), 3)
            return
        end
        local okt, tx, ty = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", truck, true)
        local far = not okt or type(tx) ~= "number" or (tx - px) ^ 2 + ((ty :: number) - py) ^ 2 > 120 * 120
        if not far then
            hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("Yours is parked nearby - follow the car on your map"), 4)
            return
        end
        -- Far away: leave it and have a fresh one driven over.
        pv.drop()
        truck = nil
    end
    if vise.native.resolve("VISE::_CREATE_VEHICLE") == nil then
        hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("This VISE can't spawn vehicles"), 4)
        return
    end
    truck_model = VEHICLES[vehicle_pick].hash
    -- Delivered Scooter Brothers style by storm_delivery.luau: a driver brings it from
    -- down the road. If that script isn't running or gives up with nothing, it's
    -- spawned in front of you as before.
    if not deliv.busy and not deliv.failed_once then
        deliv.busy, deliv.t, deliv.idx, deliv.name = true, 0, vehicle_pick, VEHICLES[vehicle_pick].name
        deliv.heard, deliv.arrived, deliv.adopt_t = false, nil, 0
        vise.events.emit("storm_chaser:deliver", { model = truck_model, name = VEHICLES[vehicle_pick].name, idx = vehicle_pick,
            owned = CONFIG.truck_owned_flag })
        hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("Ordered - a driver is bringing your %s", storm_opts.lang.vehicle(VEHICLES[vehicle_pick].name)), 4)
        return
    elseif deliv.busy then
        hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("It's already on the way"), 3)
        return
    end
    deliv.failed_once = false
    pcall(N, "STREAMING::REQUEST_MODEL", "u64->", truck_model)
    -- (the "already there" vehicle is looked up once the model has loaded: looking
    -- up a model that isn't loaded crashes the game)
    order = { phase = "load", waited = 0, x = x, y = y, z = z, h = h,
        pre = nil, pre_done = false, name = VEHICLES[vehicle_pick].name, idx = vehicle_pick }
end

-- Brute Riot paint: two of the game's own looks for it with no police livery.
-- (Kept in one table: Luau allows 200 locals per function and this file is near that.)
local riot = {
    looks = { { name = "Black", preset = 0x09BEFC0F }, { name = "Olive", preset = 0x93F91089 } },
    pick = 1,
}
do
    local saved = vise.storage.get("riot_look")
    if type(saved) == "number" and riot.looks[saved] ~= nil then
        riot.pick = saved
    end
end
local RIOT_INDEX = 7 -- VEHICLES entry for the Brute Riot
function riot.paint(veh: string)
    local l = riot.looks[riot.pick]
    local ok, err = pcall(N, "VEHICLE::_APPLY_VEHICLE_PRESET_BY_HASH", "h,u32->", veh, l.preset)
    if not ok then
        vise.log(TAG .. "Riot paint failed: " .. tostring(err))
    end
end

local readopt_t = 0.0
local legal_t = 0.0
local function truck_tick(dt: number, ped: string)
    local okv, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    -- After a script reload we've forgotten which vehicle is the chase vehicle:
    -- if you're sitting in one of the chase models, adopt it again.
    readopt_t -= dt
    if truck == nil and okv and exists(veh) and readopt_t <= 0 then
        readopt_t = 1.0
        -- Compare the vehicle's own model (a closest-vehicle lookup by model crashes
        -- when that model isn't loaded).
        local okm, vm = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
        if okm and vm ~= nil then
            local vms = if type(vm) == "number" then string.format("0x%016X", vm) else string.upper(tostring(vm))
            for i, v in ipairs(VEHICLES) do
                if owned[i] or i == 1 then
                    if string.upper(v.hash) == vms or tonumber(v.hash) == tonumber(vms) then
                        truck = veh
                        make_legal(veh)
                        truck_index = i
                        if i == RIOT_INDEX then
                            riot.paint(veh)
                        end
                        truck_model = v.hash
                        vise.log(TAG .. "re-adopted chase vehicle " .. v.name)
                        break
                    end
                end
            end
        end
    end
    in_truck = truck ~= nil and okv and veh == truck
    legal_t -= dt
    if in_truck and legal_t <= 0 and truck ~= nil then
        legal_t = 3.0
        make_legal(truck)
    end

    if deliv.busy then
        deliv.t += dt
        if not deliv.heard and deliv.t > 3 then
            -- storm_delivery.luau isn't running: spawn in front as before.
            vise.log(TAG .. "no answer from storm_delivery; spawning in front instead")
            pcall(vise.events.emit, "storm_chaser:deliver_cancel")
            deliv.busy = false
            deliv.failed_once = true
            pending_truck = true
        elseif deliv.t > 150 then
            deliv.busy = false
        end
        local a = deliv.arrived
        if a ~= nil then
            deliv.adopt_t += dt
            local m = VEHICLES[deliv.idx].hash
            local okl, loaded = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", m)
            if okl and loaded == true then
                for _, flags in ipairs({ 70, 0, 127 }) do
                    local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", a.x, a.y, a.z, 6.0, m, flags)
                    if ok and exists(v) then
                        truck, truck_index, truck_model = v, deliv.idx, m
                        harden(v)
                        make_legal(v)
                        if deliv.idx == RIOT_INDEX then
                            riot.paint(v)
                        end
                        hint(storm_opts.lang.t("CHASE VEHICLE IS HERE"), storm_opts.lang.t("%s - hop in", storm_opts.lang.vehicle(deliv.name)), 5)
                        vise.log(TAG .. "delivered " .. deliv.name)
                        deliv.busy, deliv.arrived = false, nil
                        break
                    end
                end
            end
            if deliv.busy and deliv.adopt_t > 8 then
                vise.log(TAG .. "delivered vehicle not found at the drop-off")
                hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("It's parked nearby"), 4)
                deliv.busy, deliv.arrived = false, nil
            end
        end
    end

    local o = order
    if o == nil then
        return
    end
    o.waited += dt
    if o.phase == "load" then
        local okl, loaded = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", truck_model)
        if not (okl and loaded) then
            if o.waited > 6 then
                vise.log(TAG .. "vehicle model did not load: " .. VEHICLES[vehicle_pick].name)
                hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("%s wouldn't load - pick another in the menu", storm_opts.lang.vehicle(VEHICLES[vehicle_pick].name)), 5)
                release_model()
                order = nil
            end
            return
        end
        if not o.pre_done then
            o.pre_done = true
            local okpre, pre = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", o.x, o.y, o.z, 8.0, truck_model, 70)
            o.pre = if okpre and exists(pre) then pre else nil
        end
        local ok, taken = pcall(N, "VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", truck_model, o.x, o.y, o.z, o.h)
        if ok and taken == 0 then
            return -- queue busy: ask again next tick
        end
        if ok and taken == 1 then
            o.phase, o.waited = "find", 0
            return
        end
        vise.log(TAG .. "truck refused: " .. (if ok then "the game refused the request" else tostring(taken)))
        hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("The game refused the truck"), 4)
        release_model()
        order = nil
        return
    end
    -- "find": the vehicle has no handle yet; look for it where it was asked for.
    for _, flags in ipairs({ 70, 0, 127 }) do
        local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", o.x, o.y, o.z, 8.0, truck_model, flags)
        if ok and exists(v) and v ~= o.pre then
            truck = v
            truck_index = o.idx
            harden(v)
            make_legal(v)
            if o.idx == RIOT_INDEX then
                riot.paint(v)
            end
            release_model()
            order = nil
            hint(storm_opts.lang.t("CHASE VEHICLE READY"), storm_opts.lang.t("%s is parked right here - hop in", storm_opts.lang.vehicle(o.name)), 5)
            vise.log(TAG .. "truck spawned (closest-vehicle flags " .. flags .. ")")
            return
        end
    end
    if o.waited > 4 then
        vise.log(TAG .. "truck was made but not found near the spot")
        hint(storm_opts.lang.t("CHASE VEHICLE"), storm_opts.lang.t("It's parked in front of you"), 4)
        release_model()
        order = nil
    end
end

-- ---------------------------------------------------------------------------
-- Storm state for other mods (storm_debris.luau listens to this)
-- ---------------------------------------------------------------------------
-- "storm_chaser:state" ~4 times a second: { active, x, y, z (storm centre),
-- dist (player to centre, m), zone (name), eye_radius, wind (m/s now),
-- intensity (0..1: 1 = eye wall), age, lifetime }

local bc_t = 0.0
-- Filled in by the Snapmatic stream further down (declared here so the broadcast can read it).
local stream_stats = { viewers = 0.0, live = false }
local function radii_list(): { number }
    local out = {}
    for i, z in ipairs(ZONES) do
        out[i] = z.radius
    end
    return out
end

local function broadcast(dt: number, active: boolean)
    bc_t -= dt
    if bc_t > 0 then
        return
    end
    bc_t = 0.25
    local eye = ZONES[1]
    local intensity = 0.0
    if active then
        -- In the storm's last minute the zones shrink; so does what debris/danger see.
        local d = dist_m / math.max(storm_fade, 0.05)
        if d <= eye.radius then
            intensity = 1.0
        else
            intensity = clamp(1 - (d - eye.radius) / (ZONES[2].radius - eye.radius), 0, 1) * 0.6
        end
    end
    pcall(vise.events.emit, "storm_chaser:state", {
        active = active,
        x = sx, y = sy, z = sz,
        vx = vx, vy = vy, -- storm movement (m/s): where it's heading next
        dist = dist_m,
        zone = zone.name,
        eye_radius = eye.radius,
        wind = lerp(blend_from.wind, shown.wind, blend_t),
        intensity = intensity,
        age = storm_age,
        lifetime = CONFIG.lifetime_s,
        name = storm_name,
        category = storm_type.cat,
        tornado = storm_type.tornado == true,
        sirens = sirens_on, -- storm_sirens.luau stays quiet when false
        title = storm_title(),
        radii = radii_list(),
        in_chase_vehicle = in_truck,
        chase_wind = VEHICLES[truck_index].wind,
        hq_open = hq_showing,
        footage = math.floor(footage_value + 0.5),
        viewers = math.floor(stream_stats.viewers),
        live = stream_stats.live,
        filming = filming or dashcam,
        -- Settings, for the VISE Menu page (storm_menu.luau).
        storm_on = storm_on,
        auto = auto_storms,
        hud = show_hud,
        hud_right = hud_right,
        twitch = twitch_ui.enabled,
        gap_name = storm_opts.GAPS[storm_opts.gap].name,
        tornado_name = storm_opts.TORNADO[storm_opts.tornado].name,
        frozen = storm_opts.frozen,
        career = storm_opts.career,
        filter = twitch_ui.filter,
        earned = earned,
        storms_chased = storms_chased,
    })
end

-- ---------------------------------------------------------------------------
-- Snapmatic LIVE: viewers, chat and live tips
-- ---------------------------------------------------------------------------
-- While you film (or the dashcam rolls) you're live on Snapmatic. Viewers follow how
-- wild the shot is, chat reacts, and viewers tip. Tips are paid into your wallet
-- every few seconds; the footage itself is still sold when the storm ends.

local live_t = 0.0 -- seconds the current stream has been live

type ChatLine = { user: string, msg: string, kind: string, age: number, cut: string?, cut_k: number? }
local stream = {
    live = false,
    viewers = 0.0,
    peak = 0,
    spike = 0.0,
    offline_t = 0.0,
    chat_t = 0.0,
    pay_t = 0.0,
    pending = 0,
    session = 0,
    chat = {} :: { ChatLine },
    last_zone = "",
}

-- Chat content lives in scripts\lib\storm_chat.luau (1000+ messages, 300+
-- handcrafted names plus a name generator). A small built-in set is used if it
-- can't be loaded.
local FALLBACK = {
    pools = {
        calm = { "where's the storm at", "skies looking sus", "radar says it's close" },
        rain = { "rain's coming down hard", "wipers on max", "streets flooding already" },
        core = { "LIGHTNING", "bro that thunder", "stay safe out there" },
        eye = { "YOU'RE IN THE EYE", "get out of there", "this is history" },
        shot = { "CLIPPED", "THAT STRIKE", "insane shot" },
        dash = { "eyes on the road", "hold the wheel" },
        foot = { "you're ON FOOT??", "watch your step" },
        debris = { "that bin just flew", "duck!!" },
        join = { "just got here what did I miss", "hi chat" },
        tip = { "stay safe", "for the strike", "" },
        ending = { "it's dying down", "what a ride" },
    },
    places = { "Vice City", "the Leonida Keys", "Port Gellhorn" },
    names = { "vicecitylocal", "gatorbait99", "radar_rita", "keysgirl" },
}
local chat_ok, chat_mod = pcall(require, "storm_chat")
local CM: any = if chat_ok and type(chat_mod) == "table" and type(chat_mod.pools) == "table" then chat_mod else nil
if CM == nil then
    vise.log(TAG .. "chat module storm_chat unavailable (" .. tostring(chat_mod) .. "); using a small built-in set")
end
local POOLS: { [string]: { string } } = if CM ~= nil then CM.pools else FALLBACK.pools
local PLACES: { string } = if CM ~= nil and type(CM.places) == "table" then CM.places else FALLBACK.places
-- Tornado chat (lib/storm_chat_tornado.luau) swaps in while the storm is a tornado.
local chat_sets: any = { hurricane = CM, tornado = nil, on_tornado = false, twitch = nil, twitch_state = "" }
do
    -- Real Twitch chat (plugins\storm_twitch.asi + lib/storm_twitch.luau), when connected.
    local okt, tw = pcall(require, "storm_twitch")
    if okt and type(tw) == "table" then
        chat_sets.twitch = tw
    end
    -- Profanity / slur filter for real Twitch chat (lib/storm_filter.luau).
    local okf, flt = pcall(require, "storm_filter")
    if okf and type(flt) == "table" and type(flt.clean) == "function" then
        chat_sets.filter = flt
        pcall(flt.set_level, twitch_ui.filter)
    else
        vise.log(TAG .. "chat filter storm_filter unavailable (" .. tostring(flt) .. "); Twitch chat is hidden")
    end
    local ok, mod = pcall(require, "storm_chat_tornado")
    if ok and type(mod) == "table" and type(mod.pools) == "table" then
        chat_sets.tornado = mod
    end
end

-- No-repeat memory and the stream's regular chatters.
local recent_msgs: { string } = {}
local recent_users: { string } = {}
local regulars: { string } = {}

-- Viewer chat follows the language setting: lib/storm_chat_<code>.luau and
-- lib/storm_chat_tornado_<code>.luau (English = storm_chat / storm_chat_tornado).
-- Static requires (the validator warns on built names); kept in chat_sets (local limit).
chat_sets.loaders = {
    en = function() return require("storm_chat"), require("storm_chat_tornado") end,
    es = function() return require("storm_chat_es"), require("storm_chat_tornado_es") end,
    ["pt-BR"] = function() return require("storm_chat_pt_br"), require("storm_chat_tornado_pt_br") end,
    fr = function() return require("storm_chat_fr"), require("storm_chat_tornado_fr") end,
    de = function() return require("storm_chat_de"), require("storm_chat_tornado_de") end,
    it = function() return require("storm_chat_it"), require("storm_chat_tornado_it") end,
    pl = function() return require("storm_chat_pl"), require("storm_chat_tornado_pl") end,
    tr = function() return require("storm_chat_tr"), require("storm_chat_tornado_tr") end,
}
chat_sets.apply_lang = function(code: string)
    local loader = chat_sets.loaders[code] or chat_sets.loaders.en
    local ok, h, t = pcall(loader)
    if not ok or type(h) ~= "table" or type(h.pools) ~= "table" then
        vise.log(TAG .. "viewer chat for '" .. tostring(code) .. "' unavailable (" .. tostring(h) .. "); keeping the current chat")
        return
    end
    chat_sets.hurricane = h
    chat_sets.tornado = if type(t) == "table" and type(t.pools) == "table" then t else nil
    local cur = if chat_sets.on_tornado and chat_sets.tornado ~= nil then chat_sets.tornado else h
    CM = cur
    POOLS = cur.pools
    PLACES = if type(cur.places) == "table" then cur.places else FALLBACK.places
    -- New language, new crowd: forget the old regulars and recent lines.
    table.clear(regulars)
    table.clear(recent_users)
    table.clear(recent_msgs)
end
pcall(storm_opts.lang.on_change, chat_sets.apply_lang)
if storm_opts.lang.get() ~= "en" then
    chat_sets.apply_lang(storm_opts.lang.get())
end

local function remember(ring: { string }, item: string, cap: number)
    table.insert(ring, item)
    while #ring > cap do
        table.remove(ring, 1)
    end
end

local function seen_recently(ring: { string }, item: string, last: number): boolean
    for i = math.max(1, #ring - last + 1), #ring do
        if ring[i] == item then
            return true
        end
    end
    return false
end

local TIPS = { 5, 5, 10, 10, 10, 20, 20, 25, 50, 50, 100, 250, 500 }

local function pick(list: { any }): any
    return list[math.floor(rand() * #list) + 1]
end

local function fresh_name(): string
    if CM ~= nil and type(CM.name) == "function" then
        local ok, n = pcall(CM.name, rand)
        if ok and type(n) == "string" and n ~= "" then
            return n
        end
    end
    return pick(FALLBACK.names) .. tostring(math.floor(rand() * 99) + 1)
end

-- About a third of lines come from 10 regulars (not twice within 5 lines);
-- the rest are fresh names not seen in the last 20.
local function user_name(): string
    if #regulars == 0 then
        for _ = 1, 10 do
            table.insert(regulars, fresh_name())
        end
    end
    for _ = 1, 8 do
        local regular = rand() < 0.33
        local n = if regular then pick(regulars) else fresh_name()
        if not seen_recently(recent_users, n, if regular then 5 else 20) then
            remember(recent_users, n, 20)
            return n
        end
    end
    local n = fresh_name()
    remember(recent_users, n, 20)
    return n
end

local function zone_phrase(z: Zone): string
    if z.pay_per_s >= 100 then return "the eye wall" end
    if z.pay_per_s >= 40 then return "the core" end
    if z.pay_per_s >= 10 then return "the rain bands" end
    if z.pay_per_s > 0 then return "the outer bands" end
    if z == CLEAR then return "clear skies" end
    return "the storm edge"
end

local function count_text(v: number): string
    if v >= 1000000 then
        return string.format("%.1fM", v / 1000000)
    elseif v >= 1000 then
        return string.format("%.1fK", v / 1000)
    end
    return tostring(math.floor(v))
end

-- A message from a pool, not one of the last 40 shown, with its placeholders filled.
local function chat_msg(pool_name: string): string
    local pool = POOLS[pool_name] or POOLS.calm
    local m = pick(pool)
    for _ = 1, 8 do
        if not seen_recently(recent_msgs, m, 40) then
            break
        end
        m = pick(pool)
    end
    if m ~= "" then
        remember(recent_msgs, m, 40)
    end
    if CM ~= nil and type(CM.fill) == "function" and string.find(m, "{", 1, true) then
        local other = if #recent_users > 0 then recent_users[math.floor(rand() * #recent_users) + 1] else fresh_name()
        local ctx = {
            dist = if dist_m >= 1000 then string.format("%.1f km", dist_m / 1000) else string.format("%d m", math.floor(dist_m)),
            viewers = count_text(stream.viewers),
            zone = zone_phrase(zone),
            place = pick(PLACES),
            user = other,
        }
        local ok, filled = pcall(CM.fill, m, ctx)
        if ok and type(filled) == "string" then
            m = filled
        end
    end
    return m
end

-- tw: Twitch ids ({ id, login }) so a moderator's delete / timeout / clear can remove the line.
local function say(msg: string, kind: string?, user: string?, tw: any?)
    table.insert(stream.chat, { user = user or user_name(), msg = msg, kind = kind or "chat", age = 0,
        tw_id = if tw then tw.id else nil, tw_login = if tw then tw.login else nil })
    while #stream.chat > 6 do
        table.remove(stream.chat, 1)
    end
end

pay_tips = function()
    if stream.pending <= 0 then
        return
    end
    local ok, bal = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, stream.pending)
    if ok and type(bal) == "number" and bal >= 0 then
        earned += stream.pending
    else
        account += stream.pending
    end
    stream.session += stream.pending
    stream.pending = 0
end

local function zone_target(z: Zone): number
    if z.pay_per_s >= 100 then return 48000 end
    if z.pay_per_s >= 40 then return 14000 end
    if z.pay_per_s >= 10 then return 3200 end
    if z.pay_per_s > 0 then return 600 end
    return 150
end

-- Which pool the next chat line comes from: the zone, plus what's happening.
local function chat_category(foot: boolean): string
    local r = rand()
    if storm_on and CONFIG.lifetime_s - storm_age < 60 and r < 0.5 then
        return "ending"
    end
    if live_t < 25 and r < 0.45 then
        return "join"
    end
    if r < 0.06 then
        return "join"
    end
    local r2 = rand()
    if zone.pay_per_s >= 100 and r2 < 0.25 then
        return "debris"
    end
    if dashcam and r2 < 0.4 then
        return "dash"
    end
    if foot and r2 < 0.25 then
        return "foot"
    end
    if zone.pay_per_s >= 100 then return "eye" end
    if zone.pay_per_s >= 40 then return "core" end
    if zone.pay_per_s >= 4 then return "rain" end
    return "calm"
end

local function stream_money_shot()
    stream.spike = math.min(1.5, stream.spike + 0.6)
    for _ = 1, 3 do
        say(chat_msg("shot"), "hype")
    end
end

local function go_live()
    if stream.live then
        return
    end
    stream.live = true
    stream.viewers = math.max(stream.viewers, 40 + rand() * 60)
    stream.session = 0
    stream.peak = 0
    stream.offline_t = 0
    live_t = 0
    say(storm_opts.lang.t("you're live! storm chase stream started"), "system", "Snapmatic")
    hint(storm_opts.lang.t("YOU'RE LIVE"), storm_opts.lang.t("Film the storm to keep your viewers"), 4)
end

local function end_stream()
    if not stream.live then
        return
    end
    pay_tips()
    stream.live = false
    stream_stats.live = false
    table.clear(stream.chat)
    hint(storm_opts.lang.t("STREAM ENDED"), storm_opts.lang.t("Peak %s viewers, %s in tips", if stream.peak >= 1000 then string.format("%.1fK", stream.peak / 1000) else tostring(stream.peak), money(stream.session)), 6)
end

local function stream_tick(dt: number, on_air: boolean, foot: boolean)
    for _, l in ipairs(stream.chat) do
        l.age += dt
    end
    if stream.live then
        live_t += dt
    end
    -- Live is your choice (Chaser HQ); while live and not filming, the stream is paused.
    if stream.live then
        if on_air then
            stream.offline_t = 0
        else
            stream.offline_t += dt
        end
    end
    on_air = on_air and stream.live

    local target = 0.0
    if on_air then
        target = zone_target(zone) * (if foot then 1.3 elseif dashcam then 0.7 else 1.0) * (1 + stream.spike) * (if storm_on then storm_type.viewers else 1) * (1 + storm_opts.viewer_bonus)
    end
    stream.spike = math.max(0, stream.spike - dt * 0.05)
    stream_stats.live = stream.live
    local rate = if target > stream.viewers then 0.12 else 0.25
    stream.viewers += (target - stream.viewers) * math.min(1, dt * rate)
    stream.viewers = math.max(0, stream.viewers * (1 + (rand() - 0.5) * 0.02))
    stream_stats.viewers = stream.viewers
    if stream.viewers > stream.peak then
        stream.peak = math.floor(stream.viewers)
    end

    -- Twitch: status for the SETTINGS tab, and real chat lines while you're live.
    local TW = chat_sets.twitch
    if TW ~= nil then
        local okst, st, ch = pcall(TW.status)
        if okst then
            twitch_ui.connected = st == "joined"
            twitch_ui.channel = if type(ch) == "string" then ch else ""
            if st ~= chat_sets.twitch_state then
                chat_sets.twitch_state = st
                vise.log(TAG .. "twitch chat: " .. tostring(st) .. (if twitch_ui.channel ~= "" then " #" .. twitch_ui.channel else ""))
            end
        end
        local okm, msgs = pcall(TW.poll, 4)
        local oke, evs = pcall(TW.events_poll)
        -- Moderation on Twitch: take those lines off the overlay too.
        local okc, clr = pcall(TW.clears_poll)
        if okc and type(clr) == "table" then
            for _, c in ipairs(clr) do
                if type(c) == "table" then
                    for i = #stream.chat, 1, -1 do
                        local l = stream.chat[i]
                        if l.tw_login ~= nil and (c.kind == "all" or (c.kind == "message" and l.tw_id == c.id)
                            or (c.kind == "user" and l.tw_login == c.login)) then
                            table.remove(stream.chat, i)
                        end
                    end
                end
            end
        end
        -- Without the filter module, real chat isn't shown at all (never unfiltered),
        -- unless the player turned the filter off.
        local F = chat_sets.filter
        local function clean(s: string): string?
            if twitch_ui.filter == "off" then
                return s
            end
            if F == nil then
                return nil
            end
            local okb, blocked = pcall(F.is_blocked, s)
            if not okb or blocked then
                return nil
            end
            local okc2, out = pcall(F.clean, s)
            if not okc2 or type(out) ~= "string" then
                return nil
            end
            return out
        end
        if stream.live and twitch_ui.enabled then
            if okm and type(msgs) == "table" then
                for _, m in ipairs(msgs) do
                    if type(m) == "table" and type(m.text) == "string" then
                        local bits = tonumber(m.bits) or 0
                        local who = if type(m.user) == "string" and m.user ~= "" then m.user else "viewer"
                        if clean(who) ~= who then
                            who = "viewer" -- offensive names aren't shown either
                        end
                        local text = clean(m.text)
                        if text ~= nil and text ~= "" then
                            say(string.sub(text, 1, 90), if bits > 0 then "hype" else "twitch", who,
                                { id = m.id, login = if type(m.login) == "string" and m.login ~= "" then m.login else string.lower(who) })
                        end
                    end
                end
            end
            if oke and type(evs) == "table" then
                for _, e in ipairs(evs) do
                    if type(e) == "table" then
                        local txt = clean(if type(e.text) == "string" and e.text ~= "" then e.text else tostring(e.kind or "Twitch event"))
                        local who = if type(e.user) == "string" and e.user ~= "" then e.user else "Twitch"
                        if clean(who) ~= who then
                            who = "Twitch"
                        end
                        if txt ~= nil and txt ~= "" then
                            say(string.sub(txt, 1, 90), "system", who)
                        end
                    end
                end
            end
        end
    end

    if on_air then
        -- chat
        stream.chat_t -= dt
        if stream.chat_t <= 0 then
            local per_s = math.min(3, 0.35 + stream.viewers / 12000)
            stream.chat_t = (0.5 + rand()) / per_s
            if zone.name ~= stream.last_zone then
                stream.last_zone = zone.name
            end
            local want_t = storm_on and storm_type.tornado == true and chat_sets.tornado ~= nil
            if want_t ~= chat_sets.on_tornado and chat_sets.hurricane ~= nil then
                chat_sets.on_tornado = want_t
                CM = if want_t then chat_sets.tornado else chat_sets.hurricane
                POOLS = CM.pools
                PLACES = if type(CM.places) == "table" then CM.places else FALLBACK.places
            end
            if want_t and CM ~= nil and type(CM.experimental_notice) == "table" and rand() < 0.02 then
                say(pick(CM.experimental_notice))
            else
                say(chat_msg(chat_category(foot)))
            end
        end
        -- tips
        local tips_per_s = stream.viewers / 40000
        if rand() < tips_per_s * dt then
            local amt = pick(TIPS)
            stream.pending += amt
            local note = chat_msg("tip")
            say(storm_opts.lang.t("tipped %s", money(amt)) .. (if note ~= "" then "  " .. note else ""), "tip")
        end
    end

    stream.pay_t += dt
    if stream.pay_t >= 10 then
        stream.pay_t = 0
        pay_tips()
    end
end

-- ---------------------------------------------------------------------------
-- Chaser HQ: an app drawn over the phone (tile on the home screen, or F6)
-- ---------------------------------------------------------------------------
-- Tabs: LIVE (go live / end stream, storm, chase vehicle), FOOTAGE (sell clips),
-- GARAGE (buy and pick chase vehicles). D-pad / arrows move, left/right switch
-- tabs, A / Cross / Enter selects, B / Circle / Backspace closes. While it's
-- open the phone and other D-pad actions are switched off. It's a panel in the
-- top-right corner; from the phone tile it appears once the phone is put away.

local function library_value(): number
    local t = 0
    for _, c in ipairs(clips) do
        t += clip_value(c)
    end
    return t
end

local function short(n: number): string
    if n >= 1000 then
        return string.format("%.1fK", n / 1000)
    end
    return tostring(math.floor(n))
end

type HqDetail = { title: string?, lines: { string }?, bars: { { any } }? }
type HqRow = { text: string, sub: string?, right: string?, hot: boolean?, dim: boolean?, act: (() -> ())?, tag: string?, detail: HqDetail? }
local hq = { open = false, on_phone = false, told = false, page = 1, sel = 1, scroll = 0, guard = 0.0, opened_t = 0.0, pad_said = false,
    cash = nil :: number?, bank = nil :: number?, money_t = 0.0,
    -- Chaser gear (storm_gear.luau): state from its "storm_gear:state" event.
    gear_seen = false, gear_on = false, gear_busy = false }
pcall(vise.events.on, "storm_gear:state", function(p: any)
    if type(p) ~= "table" then
        return
    end
    hq.gear_seen = true
    hq.gear_on = p.on == true
    hq.gear_busy = p.reason == "busy"
    if p.ok == false and type(p.reason) == "string" and p.reason ~= "busy" and p.reason ~= "loaded" and p.reason ~= "" then
        hint(storm_opts.lang.t("CHASER GEAR"), storm_opts.lang.msg(p.reason), 4)
    end
end)
local function gear_toggle()
    pcall(vise.events.emit, "storm_chaser:gear", { action = "toggle" })
end
pcall(vise.events.emit, "storm_chaser:gear", { action = "status" })
local HQ_TABS = { "LIVE", "FOOTAGE", "GARAGE", "SETTINGS" }

-- While Chaser HQ is open, only the actions VISE's own menu blocks are switched off.
-- (Blocking the phone's or frontend navigation also blinds the GAME_MENU buttons we read.)
local BLOCK_CONTROLS: { string } = {}
local block_hashes: { number } = {}
for i, name in ipairs(BLOCK_CONTROLS) do
    block_hashes[i] = vise.joaat(name)
end
-- The same extra actions VISE's own menu blocks (phone, radar mode, character wheel,
-- online info, HUD special, headlights, wheel menu).
for _, h in ipairs({ 0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473, 0xF1301666, 0xAC4BD4F1 }) do
    table.insert(block_hashes, h)
end

local function hq_open(on_phone: boolean)
    hq.open = true
    hq_showing = true
    hq.on_phone = on_phone
    hq.told = false
    hq.guard = 0.35 -- the press that opened it isn't a pick
    hq.opened_t = 0
    hq.sel = 1
    hq.scroll = 0
end

local function hq_close()
    hq.open = false
    hq_showing = false
end

-- VISE Menu page (storm_menu.luau, F4 > Extensions & Custom Menus) sends
-- "storm_chaser:cmd" { cmd = string }. Same code paths as the Chaser HQ rows; natives
-- stay in the tick through the pending flags. State goes back in "storm_chaser:state".
pcall(vise.events.on, "storm_chaser:cmd", function(p: any)
    local cmd = if type(p) == "table" and type(p.cmd) == "string" then p.cmd else ""
    if storm_opts.career and storm_opts.CAREER_BLOCK[cmd] then
        storm_opts.career_says_no()
    elseif cmd == "toggle_career" then
        storm_opts.set_career(not storm_opts.career)
    elseif cmd == "start_storm" then
        pending_start = true
    elseif cmd == "start_tornado" then
        forced_cat = if rand() < 0.65 then #STORM_TYPES - 1 else #STORM_TYPES
        pending_start = true
    elseif cmd == "end_storm" then
        pending_end = true
    elseif cmd == "photo_storm" or cmd == "photo_tornado" then
        -- Photo spawn: a strong hurricane (Cat 4) or a tornado, close by and frozen.
        -- If a storm is already running it is just frozen where it is.
        if storm_on then
            storm_opts.frozen = true
        else
            forced_cat = if cmd == "photo_storm" then 5 elseif rand() < 0.5 then #STORM_TYPES - 1 else #STORM_TYPES
            storm_opts.photo = true
            pending_start = true
        end
    elseif cmd == "toggle_freeze" then
        if storm_on then
            storm_opts.frozen = not storm_opts.frozen
        end
    elseif cmd == "go_live" then
        go_live()
    elseif cmd == "end_stream" then
        end_stream()
    elseif cmd == "contract_bonus" then
        -- storm_contracts.luau: the chaser rank's viewer bonus, and its notices.
        storm_opts.viewer_bonus = math.clamp(tonumber(p.value) or 0, 0, 0.5)
    elseif cmd == "contract_toast" then
        hint(tostring(p.title or ""), tostring(p.body or ""), 6)
    elseif cmd == "toggle_stream" then
        if stream.live then end_stream() else go_live() end
    elseif cmd == "goodwill" then
        -- storm_aftermath.luau: an aftermath job done while live
        if stream.live then
            stream.viewers += math.clamp(tonumber(p.viewers) or 0, 0, 2000)
            say(storm_opts.lang.t("respect for helping people after the storm"), "hype")
        end
    elseif cmd == "call_vehicle" then
        pending_truck = true
    elseif cmd == "open_hq" then
        if hq.open then hq_close() else hq_open(false) end
    elseif cmd == "open_hq_phone" then
        -- From the handset app: the panel waits until the phone is put away.
        if not hq.open then hq_open(true) end
    elseif cmd == "toggle_auto" then
        auto_storms = not auto_storms
        save()
    elseif cmd == "toggle_hud" then
        show_hud = not show_hud
        save()
    elseif cmd == "toggle_hud_right" then
        hud_right = not hud_right
        save()
    elseif cmd == "toggle_twitch" then
        twitch_ui.enabled = not twitch_ui.enabled
        vise.storage.set("twitch_chat", twitch_ui.enabled)
    elseif cmd == "toggle_sirens" then
        sirens_on = not sirens_on
        vise.storage.set("sirens", sirens_on)
    elseif cmd == "cycle_gap" then
        storm_opts.gap = storm_opts.gap % #storm_opts.GAPS + 1
        save()
    elseif cmd == "cycle_tornado" then
        storm_opts.tornado = storm_opts.tornado % #storm_opts.TORNADO + 1
        save()
    elseif cmd == "cycle_filter" then
        twitch_ui.filter = if twitch_ui.filter == "strict" then "slurs" elseif twitch_ui.filter == "slurs" then "off" else "strict"
        vise.storage.set("chat_filter", twitch_ui.filter)
        if chat_sets.filter ~= nil then
            pcall(chat_sets.filter.set_level, twitch_ui.filter)
        end
    elseif cmd == "status" then
        bc_t = 0 -- next broadcast goes out on the next tick
    end
end)

local function hq_rows(): { HqRow }
    local rows: { HqRow } = {}
    local L = storm_opts.lang
    local t, lines = L.t, L.lines
    if hq.page == 1 then
        if stream.live then
            table.insert(rows, { text = t("End stream"), sub = t("%s watching  -  %s in tips", short(stream.viewers), money(stream.session + stream.pending)), hot = true, act = end_stream,
                detail = { title = t("End the stream"), lines = lines("Tips so far go to your wallet.\nStorm footage keeps saving to %s.", t("FOOTAGE")) } })
        else
            table.insert(rows, { text = t("Go live on Snapmatic"), sub = t("Viewers and tips while you film"), hot = true, act = go_live,
                detail = { title = t("Go live"), lines = lines("Film storms with the phone camera.\nCloser and stronger = more viewers.\nViewers tip; lightning shots pay big.") } })
        end
        if storm_on then
            table.insert(rows, { text = t("Call off the storm"), sub = L.title(storm_title()) .. "  -  " .. string.format("%.1f km", dist_m / 1000), act = function() pending_end = true end,
                detail = { title = t("Call it off"), lines = lines("Ends the storm now.\nIts footage is saved to %s.", t("FOOTAGE")) } })
        else
            table.insert(rows, { text = t("Start a storm"), sub = t("A hurricane or tropical storm forms nearby"), act = function() pending_start = true end,
                detail = { title = t("Start a storm"), lines = lines("Forms 1.6-2.2 km away, over land.\nTropical storm up to Category 5.") } })
            table.insert(rows, { text = t("Start a tornado"), sub = t("An EF2 or EF4 touches down nearby"), tag = t("EXPERIMENTAL"),
                detail = { title = t("Tornado  [EXPERIMENTAL]"), lines = lines("Fast, short-lived, pays 2-3x.\nIts look is limited by what scripts\ncan draw right now.") },
                act = function()
                    forced_cat = if rand() < 0.65 then #STORM_TYPES - 1 else #STORM_TYPES
                    pending_start = true
                end })
        end
        local vname = L.vehicle(VEHICLES[vehicle_pick].name)
        table.insert(rows, { text = t("Call chase vehicle"), sub = t("%s  -  driven to you", vname),
            detail = { title = vname, lines = lines("A driver brings it from down the\nroad and leaves it with you.\nF8 does the same.") },
            act = function() pending_truck = true end })
        table.insert(rows, { text = t("Chaser gear"), sub = if hq.gear_seen then t("Storm-chasing outfit") else t("Needs storm_gear.luau"),
            right = if hq.gear_busy then "..." elseif hq.gear_on then t("ON") else t("OFF"), act = gear_toggle,
            detail = { title = t("Chaser gear"), lines = lines("Puts on a storm-chasing outfit\n(windbreaker, cap, cargos, boots).\nPress again for your own clothes.") } })
    elseif hq.page == 2 then
        if #clips == 0 then
            table.insert(rows, { text = t("No footage yet"), sub = t("Film a storm - clips land here"), dim = true })
        else
            table.insert(rows, { text = t("Sell all"), sub = t("%d clips to Weazel News", #clips), right = money(library_value()), hot = true, act = function()
                -- One payment for the lot (each VISE::_ADD_CASH that changes the wallet
                -- makes VISE search the HUD's script memory for the money display).
                local total = 0
                for _, c in ipairs(clips) do
                    total += clip_value(c)
                end
                table.clear(clips)
                if total > 0 then
                    pay_out(total)
                end
                save_clips()
                save()
                hint(t("FOOTAGE SOLD  %s", money(total)), t("Weazel News bought your whole library"), 5)
            end })
            for i = #clips, 1, -1 do
                local c = clips[i]
                local idx = i
                local ctitle = L.title(c.title)
                local age = t(clip_age_label(c))
                table.insert(rows, { text = ctitle, sub = t("%d s  -  %d money shots  -  %s", c.secs, c.shots, age), right = money(clip_value(c)),
                    detail = { title = ctitle, bars = { { t("Value left"), clip_value(c) / math.max(1, c.base) } },
                        lines = { t("%d s filmed, %d money shots", c.secs, c.shots), t("Filmed %s", age), t("Sells for %s", money(clip_value(c))) } },
                    act = function()
                    local title = L.title(clips[idx].title)
                    local v = sell_clip(idx)
                    hint(t("FOOTAGE SOLD  %s", money(v)), title, 4)
                end })
            end
        end
    elseif hq.page == 4 then
        local function toggle(text: string, sub: string, on: boolean, flip: () -> (), lns: { string })
            table.insert(rows, { text = text, sub = sub, right = if on then t("ON") else t("OFF"), act = flip, detail = { title = text, lines = lns } })
        end
        local function cycle_gap()
            storm_opts.gap = storm_opts.gap % #storm_opts.GAPS + 1
            save()
        end
        local function cycle_tornado()
            storm_opts.tornado = storm_opts.tornado % #storm_opts.TORNADO + 1
            save()
        end
        local function cycle_lang()
            L.set(L.next())
        end
        table.insert(rows, { text = t("Language"), sub = t("Menus, Chaser HQ, overlay and radar"), right = L.upper(L.name()), act = cycle_lang,
            detail = { title = t("Language"), lines = lines("Chaser HQ, the VISE Menu page, the\nLIVE overlay and the van radar.") } })
        local gap_detail = { title = t("Time between storms"), lines = lines("How long after a storm ends the\nnext one forms (auto storms on).\n5, 15, 30 or 45 minutes, or\n1, 2, 5 or 10 hours.") }
        local tornado_detail = { title = t("Tornadoes [EXPERIMENTAL]"), lines = lines("Off: hurricanes only.\nSometimes: normal odds (~1 in 9).\nOften: about 1 in 3.\nOnly: every storm is a tornado.") }
        table.insert(rows, { text = t("Time between storms"), sub = t("When storms form on their own"),
            right = t(storm_opts.GAPS[storm_opts.gap].name),
            act = cycle_gap, detail = gap_detail })
        table.insert(rows, { text = t("Tornadoes"), sub = t("How often a storm is a tornado"),
            right = t(storm_opts.TORNADO[storm_opts.tornado].name), act = cycle_tornado, detail = tornado_detail })
        toggle(t("Career mode"), t("Contracts and rank; storms come on their own"), storm_opts.career, function()
            storm_opts.set_career(not storm_opts.career)
        end, lines("On: Weazel News contracts and your\nchaser rank count. Storms come on\ntheir own: no starting, freezing or\nphoto spawns. Off: free play."))
        toggle(t("Storms form on their own"), t("A new storm every few minutes"), auto_storms, function()
            auto_storms = not auto_storms
            save()
        end, lines("Off: storms only start when you\nstart one (%s tab, F9).", t("LIVE")))
        toggle(t("Snapmatic LIVE overlay"), t("The stream card in the top left"), show_hud, function()
            show_hud = not show_hud
            save()
        end, lines("Viewers, tips, zone and chat."))
        toggle(t("Twitch chat"), if twitch_ui.connected then t("Connected to #%s", twitch_ui.channel) else t("Needs the storm_twitch plugin"), twitch_ui.enabled, function()
            twitch_ui.enabled = not twitch_ui.enabled
            vise.storage.set("twitch_chat", twitch_ui.enabled)
        end, lines("Shows your real Twitch chat in the\nSnapmatic chat. Set the channel in\nstorm_twitch.ini next to the plugin."))
        local FILTER_NAMES = { strict = "STRICT", slurs = "SLURS ONLY", off = "OFF" }
        local function cycle_filter()
            twitch_ui.filter = if twitch_ui.filter == "strict" then "slurs" elseif twitch_ui.filter == "slurs" then "off" else "strict"
            vise.storage.set("chat_filter", twitch_ui.filter)
            if chat_sets.filter ~= nil then
                pcall(chat_sets.filter.set_level, twitch_ui.filter)
            end
        end
        local filter_detail = { title = t("Twitch chat filter"), lines = lines("Strict: swear words starred out,\nmessages with slurs hidden.\nSlurs only: just hides slurs.\nOff: chat shown as typed.") }
        table.insert(rows, { text = t("Twitch chat filter"), sub = t("Stars out swearing, hides slurs"),
            right = t(FILTER_NAMES[twitch_ui.filter] or "STRICT"), act = cycle_filter, detail = filter_detail })
        toggle(t("Storm sirens"), t("Warning sirens around storms"), sirens_on, function()
            sirens_on = not sirens_on
            vise.storage.set("sirens", sirens_on)
        end, lines("Siren towers wail around\nstorms and tornadoes."))
    else
        for i, v in ipairs(VEHICLES) do
            local idx = i
            local vname = L.vehicle(v.name)
            local right = if i == vehicle_pick then t("SELECTED") elseif owned[i] then t("OWNED") else money(v.price)
            local grip = clamp((1.15 - v.wind) / 0.8, 0, 1)
            table.insert(rows, { text = vname, sub = t("Camera %d%%  -  wind grip %d%%", math.floor(v.dashcam * 100), math.floor(grip * 100)), right = right, hot = i == vehicle_pick,
                detail = { title = vname, bars = { { t("Camera quality"), v.dashcam }, { t("Wind grip"), grip } },
                    lines = { if owned[i] then t("You own this one.") else t("Costs %s (wallet, then bank).", money(v.price)) } },
                act = function()
                if owned[idx] then
                    vehicle_pick = idx
                    save()
                    hint(t("CHASE VEHICLE"), t("%s selected - F8 to call it", vname), 4)
                else
                    local ok, why = spend(v.price)
                    if ok then
                        owned[idx] = true
                        vehicle_pick = idx
                        save()
                        hint(t("BOUGHT  %s", vname), t("F8 to call it"), 5)
                        vise.log(TAG .. "bought " .. v.name .. " for " .. v.price)
                    else
                        hint(t("CAN'T BUY"), why, 4)
                    end
                end
            end })
        end
        if owned[RIOT_INDEX] then
            table.insert(rows, { text = t("Brute Riot paint"), sub = t("Applied when you call it (and now, if you're in it)"), right = L.upper(t(riot.looks[riot.pick].name)), act = function()
                riot.pick = riot.pick % #riot.looks + 1
                vise.storage.set("riot_look", riot.pick)
                if truck ~= nil and truck_index == RIOT_INDEX and exists(truck) then
                    riot.paint(truck)
                end
                hint("BRUTE RIOT", t("%s paint", t(riot.looks[riot.pick].name)), 3)
            end })
        end
    end
    return rows
end

-- The game's own menu buttons, read before they're switched off for the phone.
-- Each button is read from the three families the game uses (game menu, script pad,
-- frontend), as VISE's own menu does: which one fires depends on what's on screen.
local GAME_BTN: { [string]: { number } } = {
    up = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71 },
    down = { 0x4403F97F, 0xB1DA5574, 0x05CA7C52 },
    left = { 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 },
    right = { 0x65F9EC5B, 0x82A9B758, 0xDEB34313 },
    accept = { 0x43DBF61F, 0x37933367, 0xC7B5340A },
    cancel = { 0x308588E6, 0x22A3B800, 0x156F7119 },
}
local game_was: { [string]: boolean } = {}
local game_now: { [string]: boolean } = {}
local function read_game_buttons()
    for name, list in pairs(GAME_BTN) do
        local down = false
        for _, h in ipairs(list) do
            local ok, d = pcall(N, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, h)
            if ok and d == true then
                down = true
                break
            end
        end
        game_was[name] = game_now[name] == true
        game_now[name] = down
    end
end
-- In a vehicle the D-pad belongs to driving (phone, shuffle seat, headlights...) and the
-- menu buttons only fire for Circle. Found by testing in the van:
--   left stick up/down  -> move (the stick isn't used while parked)
--   left stick left/right -> switch tabs
--   D-pad right (the game's "context" action) -> select; Circle -> back as usual
-- Headlights and the roof, which D-pad right also triggers, are blocked meanwhile.
local VEH_STICK_UD = { vise.joaat("INPUT_VEH_MOVE_UD"), vise.joaat("INPUT_VEH_SLOWMO_UD"), vise.joaat("INPUT_MOVE_UD") }
local VEH_STICK_LR = { vise.joaat("INPUT_VEH_MOVE_LR"), vise.joaat("INPUT_MOVE_LR") }
local veh_in = { ud = 0.0, lr = 0.0, rep = 0.0, said = false, ctx = false, in_car = false, context = vise.joaat("INPUT_CONTEXT"),
    block = { vise.joaat("INPUT_VEH_HEADLIGHT"), vise.joaat("INPUT_VEH_ROOF"), vise.joaat("INPUT_VEH_GRAPPLING_HOOK"),
        vise.joaat("INPUT_DETONATE"), vise.joaat("INPUT_TALK"), vise.joaat("INPUT_VEH_SHUFFLE") } }
local function stick(list: { number }): number
    local best = 0.0
    for _, h in ipairs(list) do
        local ok, v = pcall(N, "PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, h)
        if ok and type(v) == "number" and math.abs(v) > math.abs(best) then
            best = v
        end
    end
    return best
end
local function vehicle_buttons(dt: number)
    local ud, lr = stick(VEH_STICK_UD), stick(VEH_STICK_LR)
    if not veh_in.said and (math.abs(ud) > 0.5 or math.abs(lr) > 0.5) then
        veh_in.said = true
        vise.log(string.format(TAG .. "HQ vehicle stick works: ud %.2f lr %.2f", ud, lr))
    end
    -- A stick push counts as one press, repeating every 0.3 s while held.
    local function dir(v: number, last: number, neg: string, pos: string)
        local fresh = math.abs(v) > 0.6 and math.abs(last) <= 0.6
        if fresh or (math.abs(v) > 0.6 and veh_in.rep <= 0) then
            game_now[if v < 0 then neg else pos] = true
            game_was[if v < 0 then neg else pos] = false
            veh_in.rep = if fresh then 0.45 else 0.3
        end
    end
    veh_in.rep -= dt
    dir(ud, veh_in.ud, "up", "down") -- stick up reads negative
    dir(lr, veh_in.lr, "left", "right")
    veh_in.ud, veh_in.lr = ud, lr
    local okc, ctx = pcall(N, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, veh_in.context)
    local down = okc and ctx == true
    if down and not veh_in.ctx then
        game_now.accept, game_was.accept = true, false
    end
    veh_in.ctx = down
    for _, h in ipairs(veh_in.block) do
        pcall(N, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
    end
end
local function game_pressed(name: string): boolean
    return game_now[name] == true and not game_was[name]
end

local function pressed(pad: { string }, keys: { string }, game: string?): boolean
    if game ~= nil and game_pressed(game) then
        return true
    end
    for _, b in ipairs(pad) do
        local ok, yes = pcall(vise.input.pad_just_pressed, b)
        if ok and yes == true then
            return true
        end
    end
    for _, k in ipairs(keys) do
        if vise.input.just_pressed(k) then
            return true
        end
    end
    return false
end

local function hq_tick(dt: number, ped: string)
    if not hq.open then
        return
    end
    hq.opened_t += dt
    -- Wallet and bank for the header, read every 1.5 s (not every frame).
    hq.money_t -= dt
    if hq.money_t <= 0 then
        hq.money_t = 1.5
        hq.cash, hq.bank = wallet_balance(), bank_balance()
    end
    read_game_buttons()
    local okveh, vh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    local in_veh = okveh and vise.native.handle_valid(vh)
    veh_in.in_car = in_veh
    if in_veh then
        vehicle_buttons(dt)
    end
    if not hq.pad_said then
        hq.pad_said = true
        local function q(f: string): string
            local fn = (vise.input :: any)[f]
            if type(fn) ~= "function" then
                return "n/a"
            end
            local ok, v = pcall(fn)
            return tostring(if ok then v else "error")
        end
        vise.log(TAG .. "HQ input: pad connected=" .. q("pad_connected") .. " type=" .. q("pad_type") .. " backend=" .. q("pad_backend"))
    end
    -- Opened from the phone tile: the phone and the panel read the same buttons and no
    -- script can close the phone, so the panel waits until you put the phone away.
    if hq.on_phone then
        local okst, st = pcall(N, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
        if okst and type(st) == "number" and st < 0 then
            hq.on_phone = false
            hq.guard = 0.35 -- the press that put the phone away isn't a pick
            vise.log(TAG .. "HQ: phone away, panel live")
        else
            if not hq.told then
                hq.told = true
                hint("CHASER HQ", storm_opts.lang.t("Put your phone away to use Chaser HQ"), 4)
            end
            return
        end
    end
    for _, h in ipairs(block_hashes) do
        pcall(N, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
    end
    if hq.guard > 0 then
        hq.guard -= dt
        return
    end
    local rows = hq_rows()
    if pressed({ "B", "CIRCLE" }, { "BACKSPACE", "ESCAPE" }, "cancel") then
        hq_close()
        return
    end
    if pressed(if veh_in.in_car then {} else { "DPAD_LEFT" }, { "LEFT" }, "left") then
        hq.page = if hq.page == 1 then #HQ_TABS else hq.page - 1
        hq.sel, hq.scroll = 1, 0
    elseif pressed(if veh_in.in_car then {} else { "DPAD_RIGHT" }, { "RIGHT" }, "right") then
        hq.page = if hq.page == #HQ_TABS then 1 else hq.page + 1
        hq.sel, hq.scroll = 1, 0
    elseif pressed(if veh_in.in_car then {} else { "DPAD_UP" }, { "UP" }, "up") then
        hq.sel = if hq.sel <= 1 then #rows else hq.sel - 1
    elseif pressed(if veh_in.in_car then {} else { "DPAD_DOWN" }, { "DOWN" }, "down") then
        hq.sel = if hq.sel >= #rows then 1 else hq.sel + 1
    elseif pressed({ "A", "CROSS" }, { "ENTER" }, "accept") then
        local r = rows[hq.sel]
        if r ~= nil and r.act ~= nil and not r.dim then
            (r.act :: () -> ())()
            hq.guard = 0.3 -- the row list may change under the cursor; ignore a quick double press
        end
    end
    hq.sel = clamp(hq.sel, 1, math.max(1, #rows))
end

-- Drawing ------------------------------------------------------------------------

local hq_fonts: { [string]: number } = {}
local hq_font_key = 0
local function hq_load_fonts(u: number)
    local key = math.floor(u * 100 + 0.5)
    if key == hq_font_key then
        return
    end
    hq_font_key = key
    local lf = (vise.ui :: any).load_font
    if type(lf) ~= "function" then
        return
    end
    for name, spec in pairs({
        head = { "BarlowCondensed-Bold.ttf", 30 }, tab = { "BarlowCondensed-Bold.ttf", 21 },
        name = { "BarlowCondensed-Bold.ttf", 22 }, body = { "Barlow-SemiBold.ttf", 15 },
        big = { "BarlowCondensed-Black.ttf", 44 }, small = { "BarlowCondensed-Bold.ttf", 16 },
    }) do
        local ok, id = pcall(lf, "storm_chaser_assets/" .. spec[1], clamp(math.floor(spec[2] * u + 0.5), 8, 128))
        if ok and type(id) == "number" then
            hq_fonts[name] = id
        end
    end
end

local HQ_SUBTITLE = { "Your Snapmatic stream and storms", "Clips lose value as they age - sell them fresh", "Chase vehicles: better camera, steadier in wind", "Mod options" }

local function hq_draw()
    if not hq.open or hq.on_phone then
        return
    end
    local L = storm_opts.lang
    local okv, vw, vh = pcall(vise.ui.viewport_size)
    if not okv or type(vw) ~= "number" or vw <= 0 then
        vw, vh = 1920, 1080
    end
    -- Designed at 860 x 490 for 1080p; top-right corner under the game's money HUD.
    local PW, PH = 860, 490
    local u = clamp(vh / 1080, 0.6, 2.5)
    local ox, oy = vw - (PW + 28) * u, 132 * u
    hq_load_fonts(u)
    local function R(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, rd: number?)
        vise.ui.draw_rect(ox + x * u, oy + y * u, w * u, h * u, r, g, b, a, (rd or 0) * u)
    end
    local function O(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, rd: number?)
        pcall((vise.ui :: any).draw_rect_outline, ox + x * u, oy + y * u, w * u, h * u, r, g, b, a, (rd or 0) * u, 1)
    end
    local function Tx(x: number, y: number, t: string, f: string, r: number, g: number, b: number, a: number?)
        t = L.fold(t) -- the Barlow fonts are loaded with Latin-1 only
        local id = hq_fonts[f]
        if id ~= nil then
            pcall(vise.ui.draw_text, ox + x * u, oy + y * u, t, r, g, b, a or 1, id)
        else
            vise.ui.draw_text(ox + x * u, oy + y * u, t, r, g, b, a or 1)
        end
    end
    local function Wd(t: string, f: string): number
        local ok, w = pcall(vise.ui.measure_text, L.fold(t), hq_fonts[f])
        return if ok and type(w) == "number" and w > 0 then w / u else #t * 9
    end
    local function Img(path: string, x: number, y: number, w: number, h: number, a: number?): boolean
        local ok, drawn = pcall(vise.ui.draw_image, "storm_chaser_assets/" .. path, ox + x * u, oy + y * u, w * u, h * u, 1, 1, 1, a or 1)
        return ok and drawn == true
    end
    local function fit(t: string, f: string, maxw: number): string
        if Wd(t, f) <= maxw then
            return t
        end
        while #t > 3 and Wd(t .. "...", f) > maxw do
            t = string.gsub(t, "[%z\1-\127\192-\255][\128-\191]*$", "") -- one whole UTF-8 letter
        end
        return t .. "..."
    end
    local function accent(x: number, y: number, w: number, h: number)
        if not Img("bar.png", x, y, w, h) then
            R(x, y, w, h, 1, 0.3, 0.5, 1, math.min(w, h) / 2)
        end
    end
    local function chip(x: number, y: number, t: string, r: number, g: number, b: number): number
        local w = Wd(t, "small") + 16
        R(x, y, w, 22, r, g, b, 0.22, 6)
        O(x, y, w, 22, r, g, b, 0.7, 6)
        Tx(x + 8, y + 1, t, "small", math.min(1, r + 0.35), math.min(1, g + 0.35), math.min(1, b + 0.35))
        return w
    end
    local function bar(x: number, y: number, w: number, v: number, r: number, g: number, b: number)
        R(x, y, w, 6, 1, 1, 1, 0.08, 3)
        if v > 0.01 then
            R(x, y, w * clamp(v, 0, 1), 6, r, g, b, 1, 3)
        end
    end

    -- Panel: glass card with a hairline border and the Snapmatic gradient on top.
    R(0, 0, PW, PH, 0.028, 0.028, 0.055, 0.95, 18)
    O(0, 0, PW, PH, 1, 1, 1, 0.07, 18)
    accent(18, 0, PW - 36, 3)

    -- Header: badge, title, money.
    if not Img("badge.png", 20, 16, 44, 44) then
        R(20, 16, 44, 44, 1, 0.3, 0.5, 1, 12)
    end
    Tx(76, 12, "CHASER HQ", "head", 1, 1, 1)
    Tx(77, 44, L.t(HQ_SUBTITLE[hq.page] or ""), "body", 0.58, 0.6, 0.7)
    local mx = PW - 20
    for _, m in ipairs({ { L.t("BANK"), hq.bank }, { L.t("CASH"), hq.cash } }) do
        local val = if m[2] ~= nil then money(m[2] :: number) else "-"
        local w = math.max(Wd(val, "name"), Wd(m[1] :: string, "small"))
        Tx(mx - Wd(m[1] :: string, "small"), 14, m[1] :: string, "small", 0.5, 0.52, 0.62)
        Tx(mx - Wd(val, "name"), 32, val, "name", 1, 0.84, 0.38)
        mx -= w + 22
    end
    if stream.live then
        local pw = Wd("LIVE", "small") + 30
        R(mx - pw, 26, pw, 24, 1, 0.16, 0.28, 1, 6)
        R(mx - pw + 9, 35, 7, 7, 1, 1, 1, 0.5 + 0.5 * math.abs(math.sin(live_t * 3.2)), 3.5)
        Tx(mx - pw + 21, 28, "LIVE", "small", 1, 1, 1)
    end

    -- Tabs.
    local tx = 22
    for i, tab in ipairs(HQ_TABS) do
        local name = L.t(tab)
        local on = i == hq.page
        local w = Wd(name, "tab")
        Tx(tx, 78, name, "tab", if on then 1 else 0.5, if on then 1 else 0.52, if on then 1 else 0.6)
        if on then
            accent(tx, 106, w, 3)
        end
        local extra = 0
        if i == 2 and #clips > 0 then
            local c = tostring(#clips)
            local cw = Wd(c, "small") + 12
            R(tx + w + 6, 81, cw, 19, 1, 0.3, 0.5, 0.9, 6)
            Tx(tx + w + 12, 81, c, "small", 1, 1, 1)
            extra = cw + 6
        end
        tx += w + extra + 30
    end
    R(18, 112, PW - 36, 1, 1, 1, 1, 0.07)

    -- Right column: the storm card and details for the highlighted row.
    local rx, rw = 572, PW - 572 - 20
    R(rx, 126, rw, 140, 0.06, 0.06, 0.1, 1, 12)
    if storm_on then
        local tor = storm_type.tornado == true
        Tx(rx + 14, 134, L.t(if tor then "ACTIVE TORNADO" else "ACTIVE STORM"), "small", 0.5, 0.52, 0.62)
        Tx(rx + 14, 152, fit(L.title(storm_title()), "name", rw - 28), "name", 1, 1, 1)
        local cx2 = rx + 14
        if tor then
            cx2 += chip(cx2, 182, storm_type.cat, 1, 0.45, 0.2) + 6
            chip(cx2, 182, L.t("EXPERIMENTAL"), 0.95, 0.75, 0.2)
        else
            chip(cx2, 182, if storm_type.cat == "TS" then L.t("TROPICAL STORM") else L.t("CATEGORY %s", storm_type.cat), 0.3, 0.6, 1)
        end
        local zr = ZONES[#ZONES].radius
        local inner = ZONES[1].radius
        local closeness = clamp(1 - (dist_m - inner) / math.max(1, zr - inner), 0, 1)
        Tx(rx + 14, 214, fit(L.t(zone.name) .. "  -  " .. (if dist_m < 1000 then string.format("%d m", math.floor(dist_m)) else string.format("%.1f km", dist_m / 1000)), "body", rw - 28), "body", 0.85, 0.87, 0.95)
        bar(rx + 14, 240, rw - 28, closeness, 1, 0.35 + 0.4 * (1 - closeness), 0.3)
    else
        Tx(rx + 14, 134, L.t("NO ACTIVE STORM"), "small", 0.5, 0.52, 0.62)
        Tx(rx + 14, 154, fit(L.t("Skies are clear"), "name", rw - 28), "name", 0.85, 0.87, 0.95)
        Tx(rx + 14, 186, fit(L.t("Start one from the %s tab", L.t("LIVE")), "body", rw - 28), "body", 0.58, 0.6, 0.7)
        Tx(rx + 14, 208, fit(L.t(if auto_storms then "Storms also form on their own" else "Storms only start when you ask"), "body", rw - 28), "body", 0.58, 0.6, 0.7)
    end

    local rows = hq_rows()
    if hq.sel > #rows then
        hq.sel = math.max(1, #rows)
    end
    local cur = rows[hq.sel]
    R(rx, 276, rw, 150, 0.06, 0.06, 0.1, 1, 12)
    local d = if cur ~= nil then cur.detail else nil
    if cur ~= nil then
        Tx(rx + 14, 284, L.t("DETAILS"), "small", 0.5, 0.52, 0.62)
        Tx(rx + 14, 302, fit(if d ~= nil and d.title ~= nil then d.title :: string else cur.text, "name", rw - 28), "name", 1, 1, 1)
        local ly = 332
        if d ~= nil and d.bars ~= nil then
            for _, b in ipairs(d.bars :: { { any } }) do
                Tx(rx + 14, ly, fit(b[1] :: string, "small", rw - 80), "small", 0.62, 0.64, 0.74)
                local pct = string.format("%d%%", math.floor((b[2] :: number) * 100 + 0.5))
                Tx(rx + rw - 14 - Wd(pct, "small"), ly, pct, "small", 0.85, 0.87, 0.95)
                bar(rx + 14, ly + 20, rw - 28, b[2] :: number, 1, 0.3, 0.55)
                ly += 32
            end
        end
        local lines = if d ~= nil and d.lines ~= nil then d.lines :: { string } else (if cur.sub ~= nil then { cur.sub :: string } else {})
        for _, line in ipairs(lines) do
            if ly > 404 then
                break
            end
            Tx(rx + 14, ly, fit(line, "body", rw - 28), "body", 0.62, 0.64, 0.74)
            ly += 20
        end
    end

    -- Left column: the page's options.
    local cx, cw = 20, 536
    local top = 126
    if hq.page == 1 then
        local tw = (cw - 20) / 3
        local function tile(i: number, label: string, value: string, r: number, g: number, b: number, sub: string?)
            local x = cx + (i - 1) * (tw + 10)
            R(x, top, tw, 74, 0.06, 0.06, 0.1, 1, 12)
            Tx(x + 14, top + 9, fit(label, "small", tw - 28 - (if sub ~= nil then Wd(sub, "small") + 8 else 0)), "small", 0.5, 0.52, 0.62)
            Tx(x + 14, top + 30, fit(value, "head", tw - 28), "head", r, g, b)
            if sub ~= nil then
                Tx(x + tw - 14 - Wd(sub, "small"), top + 9, sub, "small", 0.6, 0.62, 0.72)
            end
        end
        if stream.live then
            local paused = stream.offline_t > 0
            local clock = string.format("%02d:%02d", math.floor(live_t / 60), math.floor(live_t % 60))
            tile(1, L.t("STREAM"), L.t(if paused then "PAUSED" else "ON AIR"), 1, if paused then 0.62 else 0.3, if paused then 0.35 else 0.45, clock)
            tile(2, L.t("WATCHING"), short(stream.viewers), 1, 1, 1)
        else
            tile(1, L.t("STREAM"), L.t("OFFLINE"), 0.6, 0.62, 0.7)
            tile(2, L.t("WATCHING"), "-", 0.6, 0.62, 0.7)
        end
        tile(3, L.t("TIPS"), money(stream.session + stream.pending), 1, 0.84, 0.38)
        top += 86
    end
    local row_h, gap = 50, 6
    local bottom = 426
    local fits = math.max(1, math.floor((bottom - top + gap) / (row_h + gap)))
    if hq.sel > hq.scroll + fits then
        hq.scroll = hq.sel - fits
    elseif hq.sel <= hq.scroll then
        hq.scroll = hq.sel - 1
    end
    for i = hq.scroll + 1, math.min(#rows, hq.scroll + fits) do
        local r = rows[i]
        local y = top + (i - hq.scroll - 1) * (row_h + gap)
        local sel = i == hq.sel
        if sel then
            R(cx, y, cw, row_h, 0.17, 0.08, 0.17, 1, 10)
            O(cx, y, cw, row_h, 1, 0.35, 0.6, 0.55, 10)
            accent(cx, y + 9, 4, row_h - 18)
        else
            R(cx, y, cw, row_h, 0.055, 0.055, 0.095, 1, 10)
        end
        local right = r.right or ""
        local rw2 = if right ~= "" then Wd(right, "name") + 16 else 0
        local tr, tg, tb = 1, 1, 1
        if r.dim then tr, tg, tb = 0.5, 0.52, 0.6 elseif r.hot then tr, tg, tb = 1, 0.64, 0.75 end
        local label = r.text
        if r.tag ~= nil then
            local tw2 = chip(cx + cw - 16 - rw2 - Wd(r.tag :: string, "small") - 16, y + 14, r.tag :: string, 0.95, 0.75, 0.2)
            rw2 += tw2 + 8
        end
        if r.sub ~= nil then
            Tx(cx + 18, y + 4, fit(label, "name", cw - 36 - rw2), "name", tr, tg, tb)
            Tx(cx + 18, y + 29, fit(r.sub :: string, "body", cw - 36 - rw2), "body", 0.56, 0.58, 0.68)
        else
            Tx(cx + 18, y + 13, fit(label, "name", cw - 36 - rw2), "name", tr, tg, tb)
        end
        if right ~= "" then
            local gold = string.sub(right, 1, 1) == "$"
            local on = right == L.t("ON") or right == L.t("SELECTED")
            Tx(cx + cw - 16 - Wd(right, "name"), y + 13, right, "name", if gold then 1 elseif on then 0.45 else 0.62, if gold then 0.84 elseif on then 0.95 else 0.64, if gold then 0.38 elseif on then 0.6 else 0.72)
        end
    end
    if #rows > fits then
        -- scroll thumb
        local track_h = bottom - top
        local th = math.max(24, track_h * fits / #rows)
        local ty = top + (track_h - th) * (hq.scroll / math.max(1, #rows - fits))
        R(cx + cw + 4, top, 3, track_h, 1, 1, 1, 0.06, 2)
        R(cx + cw + 4, ty, 3, th, 1, 0.35, 0.6, 0.9, 2)
    end

    -- Footer: button hints.
    R(18, 440, PW - 36, 1, 1, 1, 1, 0.07)
    local hints = if veh_in.in_car then { { "STICK", L.t("move") }, { "STICK < >", L.t("tabs") }, { "D-PAD >", L.t("select") }, { "O / B", L.t("close") } }
        else { { "D-PAD", L.t("move") }, { "< >", L.t("tabs") }, { "X / A", L.t("select") }, { "O / B", L.t("close") } }
    local fx = 22
    for _, h in ipairs(hints) do
        local kw = Wd(h[1], "small") + 14
        R(fx, 452, kw, 22, 1, 1, 1, 0.1, 6)
        Tx(fx + 7, 453, h[1], "small", 0.9, 0.92, 0.98)
        Tx(fx + kw + 7, 454, h[2], "body", 0.55, 0.57, 0.65)
        fx += kw + 14 + Wd(h[2], "body") + 18
    end
    local f6 = L.t("F6 opens and closes")
    if fx <= PW - 22 - Wd(f6, "body") then -- (dropped when a long translation would overlap it)
        Tx(PW - 22 - Wd(f6, "body"), 454, f6, "body", 0.4, 0.42, 0.5)
    end
end

-- The Chaser HQ phone tile now belongs to storm_phone.luau (drawn on the handset).

local clip_save_t = 30.0
local hud_frames = 0 -- HUD frames since the last script tick (the tick stops while paused)

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

if not vise.native.available() then
    vise.log(TAG .. "natives unavailable here; nothing to do")
    return
end

vise.log(TAG .. "loaded; F9 starts or ends a storm, F8 calls the truck. Cash earned " .. money(earned))

Perf.tick = function(dt: number)
    local PL, PR = Perf.lib, Perf.prof
    hud_frames = 0
    persist.step() -- at most one save-file write a frame
    PL.mark(PR, "save")
    GameUI.update()
    PL.mark(PR, "game_ui")
    dt = clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    for i = #toasts, 1, -1 do
        toasts[i].left -= dt
        if toasts[i].left <= 0 then
            table.remove(toasts, i)
        end
    end
    seed = (seed + math.floor(dt * 100000)) % 2147483648

    if vise.input.just_pressed("F8") then
        pending_truck = true
    end
    if vise.input.just_pressed("F6") then
        if hq.open then hq_close() else hq_open(false) end
    end
    if #clips > 0 then
        for _, c in ipairs(clips) do
            c.age += dt
        end
        clip_save_t -= dt
        if clip_save_t <= 0 then
            clip_save_t = 30
            save_clips()
        end
    end
    if vise.input.just_pressed("F9") then
        if storm_on then pending_end = true else pending_start = true end
    end

    if make_icon(dt) and storm_on then
        remove_blip()
        place_blip()
    end
    PL.mark(PR, "misc")

    local ped = player_ped()
    if ped == nil then
        return
    end
    local ok, px, py, pz = ped_pos(ped)
    if not ok then
        return
    end

    -- One-time: move earnings saved before cash payouts existed into the wallet.
    if account > 0 and not moved_account then
        moved_account = true
        local okc, bal = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, account)
        if okc and type(bal) == "number" and bal >= 0 then
            hint("STORM CHASER", storm_opts.lang.t("%s in earlier footage sales paid to your wallet", money(account)), 6)
            earned += account
            account = 0
            save()
        else
            moved_account = false
            account_retry += 1
            if account_retry > 600 then
                moved_account = true
            end
        end
    end

    PL.mark(PR, "player")
    truck_tick(dt, ped)
    pv.tick(dt)
    PL.mark(PR, "truck")
    hq_tick(dt, ped)
    PL.mark(PR, "hq")
    if pending_truck then
        pending_truck = false
        call_truck(ped, px, py, pz)
        PL.mark(PR, "call_truck")
    end

    if pending_end then
        pending_end = false
        end_storm("was called off")
        PL.mark(PR, "end_storm")
    end
    if pending_start then
        pending_start = false
        if storm_opts.career and not storm_on then
            storm_opts.photo = false
            forced_cat = nil
            storm_opts.career_says_no()
        elseif not storm_on then
            start_storm(px, py, pz)
            PL.mark(PR, "start_storm")
        end
    end

    if not storm_on then
        filming = false
        dashcam = false
        stream_tick(dt, false, false)
        PL.mark(PR, "stream")
        broadcast(dt, false)
        PL.mark(PR, "broadcast")
        if auto_storms or storm_opts.career then -- career mode: storms always come on their own
            idle_timer += dt
            if idle_timer >= storm_opts.GAPS[storm_opts.gap].min * 60 then
                start_storm(px, py, pz)
            end
        end
        -- Ease back to clear skies after a storm, then hand weather back to the game.
        if weather_dirty then
            if shown ~= CLEAR then
                blend_from, shown, blend_t = shown, CLEAR, 0
            end
            blend_t = math.min(1, blend_t + dt * CONFIG.blend_rate)
            apply_weather(blend_from, shown, blend_t)
            if blend_t >= 1 then
                restore_weather()
                blend_from = CLEAR
            end
        end
        return
    end

    -- Move the storm (a frozen photo storm neither moves nor ages).
    if not storm_opts.frozen then
        storm_age += dt
    end
    if storm_type.tornado and not storm_opts.frozen then
        -- Tornadoes wander: the track bends slowly one way, then the other.
        local turn = math.sin(storm_age * 0.11 + sz * 0.01) * 0.22 * dt
        local c, sn = math.cos(turn), math.sin(turn)
        vx, vy = vx * c - vy * sn, vx * sn + vy * c
    end
    if not storm_opts.frozen then
        land.steer(dt)
        PL.mark(PR, "land_steer")
        sx += vx * dt
        sy += vy * dt
    end
    blip_timer -= dt
    if blip_timer <= 0 then
        blip_timer = CONFIG.blip_update_s
        place_blip()
        PL.mark(PR, "blip")
    end

    local dx, dy = px - sx, py - sy
    dist_m = math.sqrt(dx * dx + dy * dy)
    local z = zone_for(dist_m)

    -- Storm dying in its last minute: zones shrink to nothing.
    local remaining = CONFIG.lifetime_s - storm_age
    storm_fade = if remaining < 60 then math.max(remaining, 0) / 60 else 1
    if remaining <= 0 then
        end_storm("has blown itself out")
        PL.mark(PR, "end_storm")
        return
    elseif remaining < 60 and z ~= CLEAR then
        z = zone_for(dist_m / math.max(storm_fade, 0.05))
    end

    -- Weather blends toward the zone you're in.
    if z ~= shown then
        if z ~= zone then
            if z.pay_per_s > zone.pay_per_s and z.pay_per_s > 0 then
                hint(storm_opts.lang.t("ENTERING %s", storm_opts.lang.t(z.name)), storm_opts.lang.t("%s/s filming, more on foot", money(z.pay_per_s * storm_type.pay)), 3)
            end
            next_strike = 0
        end
        if z == blend_from and blend_t < 1 then
            -- Turning back mid-blend: reverse it instead of jumping.
            blend_from, shown, blend_t = shown, z, 1 - blend_t
        else
            blend_from, shown, blend_t = shown, z, 0
        end
        weather_settled = false
    end
    zone = z
    if blend_t < 1 then
        blend_t = math.min(1, blend_t + dt * CONFIG.blend_rate)
    end
    if shown == CLEAR and blend_t >= 1 then
        -- Outside the storm's reach: leave the weather to the game.
        restore_weather()
    else
        weather_refresh -= dt
        if blend_t < 1 or not weather_settled or weather_refresh <= 0 then
            apply_weather(blend_from, shown, blend_t)
            weather_settled = blend_t >= 1
            weather_refresh = 5
        end
    end
    PL.mark(PR, "weather")

    -- Filming pays by zone.
    filming = is_filming(ped)
    dashcam = in_truck and not filming and zone.pay_per_s > 0
    if filming and zone.pay_per_s > 0 then
        local mult = if on_foot(ped) then CONFIG.on_foot_bonus else 1.0
        footage_value += zone.pay_per_s * mult * storm_type.pay * dt
        filmed_s += dt
    elseif dashcam then
        footage_value += zone.pay_per_s * VEHICLES[truck_index].dashcam * storm_type.pay * dt
        filmed_s += dt
    end

    PL.mark(PR, "filming")
    -- Lightning.
    if zone.strike_every_s > 0 and blend_t > 0.5 then
        strike_timer += dt
        if next_strike <= 0 then
            next_strike = zone.strike_every_s * (0.6 + rand() * 0.8)
        end
        if strike_timer >= next_strike then
            strike_timer = 0
            next_strike = 0
            local bx, by, d = strike_near(px, py, pz, filming)
            local seen = filming and d <= CONFIG.money_shot_m and strike_on_screen(bx, by, pz, px, py)
            if filming then
                vise.log(string.format(TAG .. "strike while filming: %d m, on screen=%s", math.floor(d), tostring(seen)))
            end
            if seen then
                stream_money_shot()
                money_shots += 1
                footage_value += CONFIG.money_shot_bonus
                hint(storm_opts.lang.t("MONEY SHOT  +%s", money(CONFIG.money_shot_bonus)), storm_opts.lang.t("Lightning %d m away caught on camera", math.floor(d)), 4)
            end
        end
    end

    PL.mark(PR, "lightning")
    stream_tick(dt, filming or dashcam, filming and on_foot(ped))
    PL.mark(PR, "stream")
    broadcast(dt, true)
    PL.mark(PR, "broadcast")
    status = if filming then "RECORDING" elseif dashcam then "DASHCAM RECORDING (half rate)" else "Open your phone camera to film"
end

vise.on_tick(function(dt: number)
    Perf.lib.start(Perf.prof)
    Perf.tick(dt)
    Perf.lib.finish(Perf.prof)
    Perf.lib.monitor(if dt > 0 then dt else 1 / 60)
end)

vise.on_unload(function(reason: string)
    if deliv.busy then
        pcall(vise.events.emit, "storm_chaser:deliver_cancel")
    end
    if reason == "shutdown" then
        -- No natives at shutdown: bank unpaid tips and unsold footage in the
        -- mod's account (paid to the wallet on the next load).
        if storm_on and footage_value > 0 then
            add_clip(storm_title(), footage_value, filmed_s, money_shots)
        end
        if stream.pending > 0 then
            account += stream.pending
            save()
        end
        save()
        persist.flush() -- what the frame-by-frame writer hasn't written yet
        return
    end
    -- Reload or removal: sell what's been filmed and pay the tips now.
    if storm_on then
        pcall(end_storm, "ended by a script reload")
    end
    pcall(pay_tips)
    remove_blip()
    pv.drop()
    if order ~= nil then
        release_model()
    end
    restore_weather()
    pcall(GameUI.close_all)
    save()
    pcall(persist.flush)
end)

-- ---------------------------------------------------------------------------
-- HUD and menu (VISE overlay)
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- HUD: Snapmatic LIVE overlay (top left), storm pill when offline, alerts
-- ---------------------------------------------------------------------------
-- Graphics and fonts live in scripts\storm_chaser_assets (fonts: Barlow /
-- Barlow Condensed, SIL Open Font License). Everything is laid out for 1080p
-- and scaled to the screen.

local A = "storm_chaser_assets/"
local FONT_SPECS = {
    head = { "BarlowCondensed-Bold.ttf", 22 },
    big = { "BarlowCondensed-Black.ttf", 26 },
    tag = { "BarlowCondensed-Bold.ttf", 16 },
    name = { "BarlowCondensed-Bold.ttf", 18 },
    body = { "Barlow-SemiBold.ttf", 16 },
}
local fonts: { [string]: number } = {}
local font_scale = 0.0

local function ui_scale(): number
    local f = (vise.ui :: any).viewport_size
    if type(f) == "function" then
        local ok, _w, h = pcall(f)
        if ok and type(h) == "number" and h > 0 then
            return clamp(h / 1080, 0.75, 2.5)
        end
    end
    return 1.0
end

local function load_fonts(k: number)
    if math.abs(k - font_scale) < 0.01 then
        return
    end
    font_scale = k
    local lf = (vise.ui :: any).load_font
    if type(lf) ~= "function" then
        return
    end
    for key, spec in pairs(FONT_SPECS) do
        local ok, id = pcall(lf, A .. spec[1], math.floor(spec[2] * k + 0.5))
        if ok and type(id) == "number" then
            fonts[key] = id
        else
            warn_once("font" .. key, "font " .. spec[1] .. " unavailable: " .. tostring(id))
        end
    end
end

local K = 1.0 -- current scale, set each frame

local function T(x: number, y: number, text: string, font: string, r: number, g: number, b: number, a: number)
    text = storm_opts.lang.fold(text) -- the Barlow fonts are loaded with Latin-1 only
    local id = fonts[font]
    if id ~= nil then
        pcall(vise.ui.draw_text, x * K, y * K, text, r, g, b, a, id)
    else
        vise.ui.draw_text(x * K, y * K, text, r, g, b, a)
    end
end

local function W(text: string, font: string): number
    local f = (vise.ui :: any).measure_text
    if type(f) == "function" then
        local ok, w = pcall(f, storm_opts.lang.fold(text), fonts[font])
        if ok and type(w) == "number" and w > 0 then
            return w / K
        end
    end
    return #text * 8
end

-- Shortens text with "..." so it fits in maxw (1080p units).
local function fit(text: string, font: string, maxw: number): string
    if W(text, font) <= maxw then
        return text
    end
    while #text > 1 and W(text .. "...", font) > maxw do
        text = string.gsub(text, "[%z\1-\127\192-\255][\128-\191]*$", "") -- one whole UTF-8 letter
    end
    return text .. "..."
end

local function R(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, round: number?)
    vise.ui.draw_rect(x * K, y * K, w * K, h * K, r, g, b, a, (round or 0) * K)
end

local function I(path: string, x: number, y: number, w: number, h: number, a: number?): boolean
    local f = (vise.ui :: any).draw_image
    if type(f) ~= "function" then
        return false
    end
    local ok, drawn = pcall(f, A .. path, x * K, y * K, w * K, h * K, 1, 1, 1, a or 1)
    return ok and drawn == true
end

local function viewers_text(v: number): string
    if v >= 1000000 then
        return string.format("%.1fM", v / 1000000)
    elseif v >= 1000 then
        return string.format("%.1fK", v / 1000)
    end
    return tostring(math.floor(v))
end

-- A stable, bright colour per username.
local function name_colour(n: string): (number, number, number)
    local h = 0
    for i = 1, #n do
        h = (h * 31 + string.byte(n, i)) % 360
    end
    local hue = h / 60
    local c, x = 0.7, 0.7 * (1 - math.abs(hue % 2 - 1))
    local r, g, b = 0, 0, 0
    if hue < 1 then r, g = c, x elseif hue < 2 then r, g = x, c elseif hue < 3 then g, b = c, x
    elseif hue < 4 then g, b = x, c elseif hue < 5 then r, b = x, c else r, b = c, x end
    return r + 0.3, g + 0.3, b + 0.3
end

local function zone_colour(z: Zone): (number, number, number)
    if z.pay_per_s >= 100 then return 1.0, 0.30, 0.40 end
    if z.pay_per_s >= 40 then return 1.0, 0.55, 0.25 end
    if z.pay_per_s >= 4 then return 0.45, 0.80, 1.0 end
    return 0.80, 0.82, 0.88
end

local function badge(x: number, y: number, size: number)
    if not I("badge.png", x, y, size, size) then
        R(x, y, size, size, 1, 0.3, 0.5, 1, size * 0.27)
    end
end


local function draw_stream(x: number, y: number): number
    local paused = stream.offline_t > 0
    local fade = if paused then 0.55 else 1.0

    -- card
    if not I("card.png", x, y, 440, 80) then
        R(x, y, 440, 80, 0.04, 0.04, 0.08, 0.78, 13)
    end
    badge(x + 14, y + 13, 54)

    -- row 1: SNAPMATIC  [LIVE]                  02:41
    local tx = x + 80
    T(tx, y + 9, "SNAPMATIC", "head", 1, 1, 1, 1)
    local px = tx + W("SNAPMATIC", "head") + 10
    if not I("live.png", px, y + 12, 58, 21, fade) then
        R(px, y + 12, 58, 21, 1, 0.16, 0.28, fade, 5)
    end
    local pulse = 0.45 + 0.55 * math.abs(math.sin(live_t * 3.2))
    R(px + 8, y + 19, 7, 7, 1, 1, 1, pulse * fade, 3.5)
    T(px + 20, y + 13, if paused then storm_opts.lang.t("PAUSED") else "LIVE", "tag", 1, 1, 1, fade)
    local mins, secs = math.floor(live_t / 60), math.floor(live_t % 60)
    local clock = string.format("%02d:%02d", mins, secs)
    T(x + 440 - 18 - W(clock, "tag"), y + 13, clock, "tag", 0.70, 0.72, 0.80, 1)

    -- row 2: (eye) 14.2K watching  ·  EYE WALL  96 M
    local ry = y + 38
    if not I("eye.png", tx, ry + 6, 20, 20) then
        T(tx, ry + 2, "o", "tag", 1, 1, 1, 1)
    end
    local vt = viewers_text(stream.viewers)
    T(tx + 26, ry, vt, "big", 1, 1, 1, 1)
    local wx = tx + 26 + W(vt, "big") + 6
    local watching = storm_opts.lang.t("watching")
    T(wx, ry + 7, watching, "body", 0.70, 0.72, 0.80, 1)
    local zx = wx + W(watching, "body") + 14
    local zr, zg, zb = zone_colour(zone)
    R(zx, ry + 14, 5, 5, zr, zg, zb, 1, 2.5)
    local ztext = storm_opts.lang.t(zone.name) .. "  " .. (if dist_m >= 1000 then string.format("%.1f KM", dist_m / 1000) else string.format("%d M", math.floor(dist_m)))
    T(zx + 11, ry + 6, fit(ztext, "tag", x + 440 - 14 - zx - 11), "tag", zr, zg, zb, 1)

    -- storm intensity bar
    local by, bw = y + 68, 440 - 80 - 18
    local level = 0.0
    if storm_on then
        level = clamp(1 - dist_m / ZONES[#ZONES].radius, 0.03, 1)
    end
    if not I("bar_track.png", tx, by, bw, 4) then
        R(tx, by, bw, 4, 1, 1, 1, 0.12, 2)
    end
    if not I("bar.png", tx, by, bw * level, 4) then
        R(tx, by, bw * level, 4, 1, 0.3, 0.5, 1, 2)
    end

    -- tips (under the card, right side)
    local cy = y + 88
    local tips = stream.session + stream.pending
    if tips > 0 then
        local tt = storm_opts.lang.t("%s TIPS", money(tips))
        local tw = W(tt, "tag") + 20
        R(x + 440 - tw, cy, tw, 22, 1, 0.78, 0.20, 0.92, 6)
        T(x + 440 - tw + 10, cy + 2, tt, "tag", 0.10, 0.07, 0.02, 1)
    end

    -- chat bubbles, newest at the bottom
    local ly = cy + (if tips > 0 then 28 else 0)
    for _, l in ipairs(stream.chat) do
        local a = clamp(1 - (l.age - 12) / 3, 0, 1)
        if a > 0.02 then
            local nw = W(l.user, "name")
            if l.cut == nil or l.cut_k ~= K then
                l.cut = fit(l.msg, "body", 440 - nw - 30)
                l.cut_k = K
            end
            local msg = l.cut :: string
            local mw = W(msg, "body")
            local bw2 = math.min(440, nw + mw + 30)
            local br, bg, bb, ba = 0.04, 0.04, 0.08, 0.62
            if l.kind == "tip" then
                br, bg, bb, ba = 0.30, 0.22, 0.04, 0.80
            elseif l.kind == "hype" then
                br, bg, bb, ba = 0.32, 0.06, 0.14, 0.75
            end
            R(x, ly, bw2, 26, br, bg, bb, ba * a, 9)
            local nr, ng, nb = name_colour(l.user)
            if l.kind == "system" then
                nr, ng, nb = 1, 0.45, 0.65
            elseif l.kind == "twitch" then
                nr, ng, nb = 0.72, 0.55, 1 -- Twitch viewers in purple
            end
            T(x + 11, ly + 3, l.user, "name", nr, ng, nb, a)
            local mr, mg, mb = 0.94, 0.95, 0.98
            if l.kind == "tip" then
                mr, mg, mb = 1, 0.86, 0.40
            end
            T(x + 19 + nw, ly + 4, msg, "body", mr, mg, mb, a)
            ly += 30
        end
    end
    return ly + 6
end

local function draw_offline_pill(x: number, y: number): number
    badge(x, y, 30)
    local dist = if dist_m >= 1000 then string.format("%.1f KM", dist_m / 1000) else string.format("%d M", math.floor(dist_m))
    local zr, zg, zb = zone_colour(zone)
    local label = string.upper(storm_name) .. "  " .. dist
    local cue = storm_opts.lang.t(if filming or dashcam then "recording - F6 to go live" else "film it, F6 to go live")
    local zname = storm_opts.lang.t(zone.name)
    local w = W(label, "tag") + W(zname, "tag") + W(cue, "body") + 64
    R(x + 36, y + 1, w, 28, 0.04, 0.04, 0.08, 0.72, 9)
    local tx = x + 48
    T(tx, y + 5, label, "tag", 1, 1, 1, 1)
    tx += W(label, "tag") + 12
    T(tx, y + 5, zname, "tag", zr, zg, zb, 1)
    tx += W(zname, "tag") + 12
    T(tx, y + 5, cue, "body", if filming or dashcam then 1 else 0.70, if filming or dashcam then 0.45 else 0.72, if filming or dashcam then 0.55 else 0.80, 1)
    return y + 40
end

local function draw_toasts(x: number, y: number)
    for _, t in ipairs(toasts) do
        local a = clamp(math.min(t.left, t.total - t.left) / 0.4, 0, 1)
        local w = math.max(W(t.title, "head"), W(t.body, "body")) + 40
        w = math.max(w, 260)
        if not I("toast.png", x, y, w, 56, a) then
            R(x, y, w, 56, 0.04, 0.04, 0.08, 0.82 * a, 10)
        end
        T(x + 20, y + 5, t.title, "head", 1, 0.72, 0.35, a)
        T(x + 20, y + 31, t.body, "body", 0.90, 0.92, 0.96, a)
        y += 64
    end
end

vise.ui.on_hud(function()
    hud_frames += 1
    if hud_frames > 8 then
        return -- paused / pause map: scripts aren't ticking
    end
    if not show_hud then
        return
    end
    K = ui_scale()
    load_fonts(K)
    local x, y = 28, 28
    if hud_right then
        local okv, vw = pcall(vise.ui.viewport_size)
        if okv and type(vw) == "number" and vw > 0 then
            x = vw / K - 440 - 28
            y = 150 -- below the game's top-right HUD
        end
    end
    if stream.live then
        y = draw_stream(x, y)
    elseif storm_on then
        y = draw_offline_pill(x, y)
    end
    draw_toasts(x, y)
    pcall(hq_draw)
end)

-- VISE menu (Insert / F4): the same controls as Chaser HQ, styled to match.
vise.ui.on_menu(function()
    local pushed = 0
    local function col(target: string, r: number, g: number, b: number, a: number)
        local ok = pcall(vise.ui.push_color, target, r, g, b, a)
        if ok then
            pushed += 1
        end
    end
    col("window_bg", 0.03, 0.03, 0.06, 0.96)
    col("title_bg", 0.55, 0.12, 0.35, 1)
    col("button", 0.17, 0.08, 0.17, 1)
    col("button_hover", 0.75, 0.2, 0.45, 1)
    col("border", 1, 0.35, 0.6, 0.35)
    local function head(t: string)
        local ok = pcall(vise.ui.push_color, "text", 1, 0.45, 0.65, 1)
        vise.ui.text(t)
        if ok then
            pcall(vise.ui.pop_color, 1)
        end
    end
    local function dim(t: string)
        local ok = pcall(vise.ui.push_color, "text", 0.6, 0.62, 0.72, 1)
        vise.ui.text(t)
        if ok then
            pcall(vise.ui.pop_color, 1)
        end
    end
    local function toggle(label: string, on: boolean): boolean
        local v, ch = vise.ui.checkbox(label, on)
        return ch and v ~= on
    end
    local L = storm_opts.lang
    local t = L.t
    -- "###" keeps the window's ImGui id (and place) the same in every language.
    vise.ui.window("Storm Chaser  -  Chaser HQ###storm_chaser_hq", function()
        head(t("CAREER"))
        vise.ui.text(t("Earned %s    Best storm %s    Storms %s", money(earned), money(best_storm), tostring(storms_chased)))
        if account > 0 then
            dim(t("Unpaid on your Storm Chaser account: %s", money(account)))
        end
        vise.ui.separator()
        head(t("STREAM"))
        if stream.live then
            vise.ui.text(t("LIVE  -  %s watching  -  %s tips", short(stream.viewers), money(stream.session + stream.pending)))
            if vise.ui.button(t("End stream")) then
                end_stream()
            end
        else
            dim(t("Offline"))
            if vise.ui.button(t("Go live on Snapmatic")) then
                go_live()
            end
        end
        vise.ui.separator()
        head(t("STORM"))
        if storm_on then
            vise.ui.text(t("%s  -  %s, %d m away", L.title(storm_title()), t(zone.name), math.floor(dist_m)))
            if storm_type.tornado then
                dim(t("Tornadoes are EXPERIMENTAL: the funnel is drawn with smoke effects."))
            end
            if vise.ui.button(t("Call off the storm  (F9)")) then
                pending_end = true
            end
        else
            dim(t("Next storm: %s", if forced_cat ~= nil then t(STORM_TYPES[forced_cat :: number].label) else t("random")))
            for i, st in ipairs(STORM_TYPES) do
                if i > 1 then
                    vise.ui.same_line()
                end
                local label = st.cat .. (if st.tornado then "*" else "")
                if vise.ui.button(if forced_cat == i then "[" .. label .. "]" else label) then
                    forced_cat = if forced_cat == i then nil else i
                end
            end
            dim(t("* tornado (EXPERIMENTAL)"))
            if vise.ui.button(t("Start a storm now  (F9)")) then
                pending_start = true
            end
        end
        vise.ui.separator()
        head(t("CHASE VEHICLE"))
        vise.ui.text(L.vehicle(VEHICLES[vehicle_pick].name))
        for i, v in ipairs(VEHICLES) do
            if i > 1 and i ~= 5 then
                vise.ui.same_line()
            end
            local short_name = string.match(v.name, "^%S+ (.-) %(") or string.match(v.name, "^%S+ (.+)$") or v.name
            local label = if i == vehicle_pick then "[" .. short_name .. "]" elseif owned[i] or i == 1 then short_name else short_name .. " $"
            if vise.ui.button(label) then
                if owned[i] or i == 1 then
                    vehicle_pick = i
                    save()
                else
                    hint(t("CHASE VEHICLE"), t("Buy the %s in Chaser HQ > %s", L.vehicle(v.name), t("GARAGE")), 4)
                end
            end
        end
        if vise.ui.button(t("Call chase vehicle  (F8)")) then
            pending_truck = true
        end
        vise.ui.separator()
        head(t("SETTINGS"))
        if vise.ui.button(t("Language: %s", L.name())) then
            L.set(L.next())
        end
        if vise.ui.button(t("Time between storms: %s", L.lower(t(storm_opts.GAPS[storm_opts.gap].name)))) then
            storm_opts.gap = storm_opts.gap % #storm_opts.GAPS + 1
            save()
        end
        if vise.ui.button(t("Tornadoes: %s", L.lower(t(storm_opts.TORNADO[storm_opts.tornado].name)))) then
            storm_opts.tornado = storm_opts.tornado % #storm_opts.TORNADO + 1
            save()
        end
        if toggle(t("Career mode"), storm_opts.career) then
            storm_opts.set_career(not storm_opts.career)
        end
        if toggle(t("Storms form on their own"), auto_storms) then
            auto_storms = not auto_storms
            save()
        end
        if toggle(t("Snapmatic LIVE overlay"), show_hud) then
            show_hud = not show_hud
            save()
        end
        if toggle(t("Overlay on the right side"), hud_right) then
            hud_right = not hud_right
            save()
        end
        if toggle(t("Twitch chat") .. (if twitch_ui.connected then "  (#" .. twitch_ui.channel .. ")" else t("  (plugin not connected)")), twitch_ui.enabled) then
            twitch_ui.enabled = not twitch_ui.enabled
            vise.storage.set("twitch_chat", twitch_ui.enabled)
        end
        if vise.ui.button(t("Twitch chat filter: %s", L.lower(t(if twitch_ui.filter == "slurs" then "SLURS ONLY" elseif twitch_ui.filter == "off" then "OFF" else "STRICT")))) then
            twitch_ui.filter = if twitch_ui.filter == "strict" then "slurs" elseif twitch_ui.filter == "slurs" then "off" else "strict"
            vise.storage.set("chat_filter", twitch_ui.filter)
            if chat_sets.filter ~= nil then
                pcall(chat_sets.filter.set_level, twitch_ui.filter)
            end
        end
        if toggle(t("Storm sirens"), sirens_on) then
            sirens_on = not sirens_on
            vise.storage.set("sirens", sirens_on)
        end
        if vise.ui.button(t("Chaser gear: %s", t(if hq.gear_busy then "changing..." elseif hq.gear_on then "on (press to take off)" else "off (press to put on)"))) then
            gear_toggle()
        end
        dim(t("F6 Chaser HQ   F7 van radar   F8 vehicle   F9 storm"))
    end, { x = 760, y = 48, w = 430, auto_resize = true })
    if pushed > 0 then
        pcall(vise.ui.pop_color, pushed)
    end
end)
