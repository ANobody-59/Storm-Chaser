--!strict
-- STORM MENU for the Storm Chaser mod (GTA VI 1.0.2.1, VISE 0.9.1)
--
-- Puts a "Storm Chaser" page in the VISE Menu: F4 > Extensions & Custom Menus >
-- Storm Chaser, through VISE's own scripts/lib/menu_bridge.luau (ships with VISE).
-- This script makes no native calls: every click is sent to the other Storm Chaser
-- scripts over the VISE event bus, and they do the work on their own tick.
--
-- Interface (VISE event bus):
--   emits   "storm_chaser:cmd"  { cmd = "start_storm" | "start_tornado" | "end_storm" |
--             "toggle_stream" | "call_vehicle" | "open_hq" | "toggle_auto" | "toggle_hud" |
--             "toggle_hud_right" | "toggle_twitch" | "toggle_sirens" | "cycle_gap" |
--             "cycle_tornado" | "cycle_filter" | "status" }        -> storm_chaser.luau
--   emits   "storm_chaser:gear" { action = "toggle" | "status" }   -> storm_gear.luau
--   emits   "storm_chaser:pose" { action = "toggle" | "status" }   -> storm_pose.luau
--   listens "storm_chaser:state" (storm_chaser.luau, ~4 Hz): live, storm_on, title, dist,
--             auto, hud, hud_right, twitch, sirens, gap_name, tornado_name, filter,
--             earned, storms_chased
--   listens "storm_gear:state" { on, reason } and "storm_pose:state" { on, ok, reason }
--   emits/listens "storm_chaser:lang" { code } (lib/storm_lang.luau): the language setting

local MenuBridge = require("menu_bridge")
local Lang = require("storm_lang") -- the mod's language setting (shared with Chaser HQ)
Lang.init()

-- Filter names as storm_lang keys (the same ones Chaser HQ shows), lower-cased for the labels.
local FILTER_NAMES: { [string]: string } = { strict = "STRICT", slurs = "SLURS ONLY", off = "OFF" }

-- Last known state (from the events above).
local st = {
    seen = false, -- storm_chaser.luau has broadcast at least once
    live = false,
    storm_on = false,
    title = "",
    dist = 0.0,
    auto = true,
    hud = true,
    hud_right = false,
    twitch = true,
    sirens = true,
    gap_name = "15 MIN",
    tornado_name = "SOMETIMES",
    filter = "strict",
    earned = 0,
    storms = 0,
    gear_seen = false,
    gear_on = false,
    gear_busy = false,
    pose_seen = false,
    pose_on = false,
    pose_style = "Arm out",
    frozen = false,
    career = false,
    dirty = true, -- labels need refreshing from st
    asked = false, -- status requests sent (first tick)
    ask_again = 5.0, -- once more after this many seconds if a script hasn't answered
    sync_t = 0.0,
    lang_rev = 0, -- Lang.rev the descriptions were last written in
}

local function send(cmd: string)
    pcall(vise.events.emit, "storm_chaser:cmd", { cmd = cmd })
end

local function money(n: number): string
    local s = tostring(math.floor(math.max(0, n)))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then
        out = out:sub(2)
    end
    return "$" .. out
end

-- ---------------------------------------------------------------------------
-- Page
-- ---------------------------------------------------------------------------
local bridge = MenuBridge.new()

local function on_start_storm()
    send("start_storm")
end
local function on_start_tornado()
    send("start_tornado")
end
local function on_end_storm()
    send("end_storm")
end
local function on_photo_storm()
    send("photo_storm")
end
local function on_photo_tornado()
    send("photo_tornado")
end
local function on_freeze(_on: boolean)
    send("toggle_freeze")
    st.dirty = true
end
local function on_stream()
    send("toggle_stream")
end
local function on_vehicle()
    send("call_vehicle")
end
local function on_hq()
    send("open_hq")
end
local function on_gear(_on: boolean)
    pcall(vise.events.emit, "storm_chaser:gear", { action = "toggle" })
    st.dirty = true -- snap back to the real state until storm_gear answers
end
local function on_pose(_on: boolean)
    pcall(vise.events.emit, "storm_chaser:pose", { action = "toggle" })
    st.dirty = true
end
local function on_pose_style()
    pcall(vise.events.emit, "storm_chaser:pose", { action = "next_style" })
end
local function on_career(on: boolean)
    send("toggle_career")
    st.career = on
end
local function on_auto(on: boolean)
    send("toggle_auto")
    st.auto = on
end
local function on_hud(on: boolean)
    send("toggle_hud")
    st.hud = on
end
local function on_hud_right(on: boolean)
    send("toggle_hud_right")
    st.hud_right = on
end
local function on_twitch(on: boolean)
    send("toggle_twitch")
    st.twitch = on
end
local function on_sirens(on: boolean)
    send("toggle_sirens")
    st.sirens = on
end
local function on_gap()
    send("cycle_gap")
end
local function on_tornado()
    send("cycle_tornado")
end
local function on_filter()
    send("cycle_filter")
end
local function on_info()
    send("status")
end
local function on_lang()
    Lang.set(Lang.next()) -- applied here at once and sent to the other Storm Chaser scripts
    st.dirty = true
end

-- Actions
-- Each item: id, English label (a storm_lang key; refresh() sets the live text),
-- English description (a key too, re-sent when the language changes).
local DESC: { [string]: string } = {
    info = "Your Storm Chaser career and the storm right now (click to refresh).",
    start_storm = "A hurricane or tropical storm forms 1.6-2.2 km away (F9).",
    start_tornado = "An EF2 or EF4 touches down nearby. Fast, short-lived, pays 2-3x.",
    end_storm = "Ends the storm now; its footage is saved to Chaser HQ > %s (F9).",
    photo_storm = "A Category 4 forms about 800 m away and doesn't move or die out. If a storm is running, freezes it instead.",
    photo_tornado = "A tornado touches down about 400 m away and stays put. If a storm is running, freezes it instead.",
    freeze = "Stops the current storm moving and ageing; turn off to let it go.",
    stream = "Viewers and tips while you film the storm with the phone camera.",
    call_vehicle = "A driver brings your selected chase vehicle to you (F8).",
    open_hq = "Opens (or closes) the Chaser HQ screen: %s, %s, %s, %s (F6).",
    gear = "Storm-chasing outfit (windbreaker, cap, cargos, boots). Needs storm_gear.luau.",
    pose = "Holds the phone up as if filming, without the phone camera, so photo mode opens. Move to stop. Needs storm_pose.luau.",
    pose_style = "Click to change: arm out, held up high, snap photo, kneeling.",
    lang = "Menus, Chaser HQ, the LIVE overlay and the van radar.",
    career = "Contracts and your chaser rank count. Storms come on their own: no starting, freezing or photo spawns.",
    auto = "Off: storms only start when you start one.",
    gap = "Click to change: 5, 15, 30 or 45 minutes, or 1, 2, 5 or 10 hours.",
    tornado = "Click to change. Off / sometimes (~1 in 9) / often (~1 in 3) / only.",
    hud = "The stream card: viewers, tips, zone and chat.",
    hud_right = "Moves the stream card to the right of the screen.",
    twitch = "Shows your real Twitch chat in the Snapmatic chat (storm_twitch plugin).",
    filter = "Click to change. Strict: swearing starred, slurs hidden. Slurs only. Off.",
    sirens = "Siren towers wail around storms and tornadoes.",
}
local function desc(id: string): string
    local t = Lang.t
    if id == "end_storm" then
        return t(DESC.end_storm, t("FOOTAGE"))
    elseif id == "open_hq" then
        return t(DESC.open_hq, t("LIVE"), t("FOOTAGE"), t("GARAGE"), t("SETTINGS"))
    end
    return t(DESC[id])
end
local PAGE_DESC = "Storm chasing: storms, streaming, vehicles, settings"
local page = bridge:add_menu("storm_chaser", "Storm Chaser", Lang.t(PAGE_DESC))

page:add_action("info", "Career: -", desc("info"), on_info)
page:add_action("start_storm", "Start a storm", desc("start_storm"), on_start_storm)
page:add_action("start_tornado", "Start a tornado [EXPERIMENTAL]", desc("start_tornado"), on_start_tornado)
page:add_action("end_storm", "Call off the storm", desc("end_storm"), on_end_storm)
-- Photo tools: storms that stay put for screenshots.
page:add_action("photo_storm", "Photo: still hurricane", desc("photo_storm"), on_photo_storm)
page:add_action("photo_tornado", "Photo: still tornado [EXPERIMENTAL]", desc("photo_tornado"), on_photo_tornado)
page:add_toggle("freeze", "Freeze the storm in place", desc("freeze"), false, on_freeze)
page:add_action("stream", "Go live on Snapmatic", desc("stream"), on_stream)
page:add_action("call_vehicle", "Call chase vehicle", desc("call_vehicle"), on_vehicle)
page:add_action("open_hq", "Open Chaser HQ", desc("open_hq"), on_hq)
page:add_toggle("gear", "Chaser gear", desc("gear"), false, on_gear)
page:add_toggle("pose", "Filming pose for photo mode", desc("pose"), false, on_pose)
page:add_action("pose_style", "Pose style: Arm out", desc("pose_style"), on_pose_style)
-- Settings
page:add_action("lang", "Language: English", desc("lang"), on_lang)
page:add_toggle("career", "Career mode", desc("career"), false, on_career)
page:add_toggle("auto", "Storms form on their own", desc("auto"), true, on_auto)
page:add_action("gap", "Time between storms: 15 min", desc("gap"), on_gap)
page:add_action("tornado", "Tornadoes: sometimes", desc("tornado"), on_tornado)
page:add_toggle("hud", "Snapmatic LIVE overlay", desc("hud"), true, on_hud)
page:add_toggle("hud_right", "Overlay on the right side", desc("hud_right"), false, on_hud_right)
page:add_toggle("twitch", "Twitch chat", desc("twitch"), true, on_twitch)
page:add_action("filter", "Twitch chat filter: strict", desc("filter"), on_filter)
page:add_toggle("sirens", "Storm sirens", desc("sirens"), true, on_sirens)

-- After a language change: every description again (labels follow in refresh()).
-- menu_bridge has no setter for descriptions, so its item records are updated directly.
local function relabel_descriptions()
    local p: any = page
    p.description = MenuBridge.sanitize_text(Lang.t(PAGE_DESC), 240)
    for id in pairs(DESC) do
        local item = p._items_by_id[id]
        if item ~= nil then
            item.description = MenuBridge.sanitize_text(desc(id), 240)
        end
    end
    (bridge :: any)._dirty = true
end

local function refresh()
    local t = Lang.t
    if st.lang_rev ~= Lang.rev then
        st.lang_rev = Lang.rev
        relabel_descriptions()
    end
    if st.seen then
        local info = t("Career: %s earned, %s storms", money(st.earned), tostring(st.storms))
        if st.storm_on and st.title ~= "" then
            info ..= "  |  " .. Lang.title(st.title) .. string.format(" %.1f km", st.dist / 1000)
        else
            info ..= "  |  " .. t("no storm")
        end
        page:set_label("info", info)
    else
        page:set_label("info", t("Career: waiting for storm_chaser.luau"))
    end
    page:set_label("career", t("Career mode"))
    page:set_toggle("career", st.career == true)
    page:set_label("start_storm", t(if st.career == true then "Start a storm (off in career mode)" elseif st.storm_on then "Start a storm (one is already active)" else "Start a storm"))
    page:set_label("start_tornado", t(if st.storm_on then "Start a tornado [EXPERIMENTAL] (storm active)" else "Start a tornado [EXPERIMENTAL]"))
    page:set_label("end_storm", t(if st.storm_on then "Call off the storm" else "Call off the storm (no storm)"))
    page:set_label("photo_storm", t("Photo: still hurricane"))
    page:set_label("photo_tornado", t("Photo: still tornado [EXPERIMENTAL]"))
    page:set_toggle("freeze", st.frozen)
    page:set_label("freeze", t(if st.storm_on then "Freeze the storm in place" else "Freeze the storm in place (no storm)"))
    page:set_label("stream", t(if st.live then "End stream" else "Go live on Snapmatic"))
    page:set_label("call_vehicle", t("Call chase vehicle"))
    page:set_label("open_hq", t("Open Chaser HQ"))
    page:set_label("gear", t(if not st.gear_seen then "Chaser gear (needs storm_gear.luau)" elseif st.gear_busy then "Chaser gear (changing...)" else "Chaser gear"))
    page:set_toggle("gear", st.gear_on)
    page:set_label("pose", t(if st.pose_seen then "Filming pose for photo mode" else "Filming pose (needs storm_pose.luau)"))
    page:set_label("pose_style", t("Pose style: %s", t(st.pose_style)))
    page:set_toggle("pose", st.pose_on)
    page:set_label("lang", t("Language: %s", Lang.name()))
    page:set_label("auto", t("Storms form on their own"))
    page:set_toggle("auto", st.auto)
    page:set_label("hud", t("Snapmatic LIVE overlay"))
    page:set_toggle("hud", st.hud)
    page:set_label("hud_right", t("Overlay on the right side"))
    page:set_toggle("hud_right", st.hud_right)
    page:set_label("twitch", t("Twitch chat"))
    page:set_toggle("twitch", st.twitch)
    page:set_label("sirens", t("Storm sirens"))
    page:set_toggle("sirens", st.sirens)
    page:set_label("gap", t("Time between storms: %s", Lang.lower(t(st.gap_name))))
    page:set_label("tornado", t("Tornadoes: %s", Lang.lower(t(st.tornado_name))))
    page:set_label("filter", t("Twitch chat filter: %s", Lang.lower(t(FILTER_NAMES[st.filter] or "STRICT"))))
end

-- ---------------------------------------------------------------------------
-- State from the other scripts
-- ---------------------------------------------------------------------------
local function bool_or(v: any, fallback: boolean): boolean
    if type(v) == "boolean" then
        return v
    end
    return fallback
end
local function str_or(v: any, fallback: string): string
    if type(v) == "string" then
        return v
    end
    return fallback
end
local function num_or(v: any, fallback: number): number
    if type(v) == "number" and v == v then
        return v
    end
    return fallback
end

vise.events.on("storm_chaser:state", function(p: any)
    if type(p) ~= "table" then
        return
    end
    st.seen = true
    st.live = p.live == true
    st.storm_on = bool_or(p.storm_on, p.active == true)
    st.title = str_or(p.title, "")
    st.dist = num_or(p.dist, 0)
    st.auto = bool_or(p.auto, st.auto)
    st.hud = bool_or(p.hud, st.hud)
    st.hud_right = bool_or(p.hud_right, st.hud_right)
    st.twitch = bool_or(p.twitch, st.twitch)
    st.sirens = bool_or(p.sirens, st.sirens)
    st.gap_name = str_or(p.gap_name, st.gap_name)
    st.tornado_name = str_or(p.tornado_name, st.tornado_name)
    st.filter = str_or(p.filter, st.filter)
    st.frozen = p.frozen == true
    st.career = p.career == true
    st.earned = num_or(p.earned, st.earned)
    st.storms = num_or(p.storms_chased, st.storms)
    st.dirty = true
end)

vise.events.on("storm_gear:state", function(p: any)
    if type(p) ~= "table" then
        return
    end
    st.gear_seen = true
    st.gear_on = p.on == true
    st.gear_busy = p.reason == "busy"
    st.dirty = true
end)

vise.events.on("storm_pose:state", function(p: any)
    if type(p) ~= "table" then
        return
    end
    st.pose_seen = true
    st.pose_on = p.on == true
    if type(p.style) == "string" and p.style ~= "" then
        st.pose_style = p.style
    end
    st.dirty = true
end)

local function ask_status()
    send("status")
    pcall(vise.events.emit, "storm_chaser:gear", { action = "status" })
    pcall(vise.events.emit, "storm_chaser:pose", { action = "status" })
end

-- A language picked elsewhere (Chaser HQ, the VISE window): relabel on the next tick.
Lang.on_change(function(_code: string)
    st.dirty = true
end)

refresh()
bridge:sync(true)

vise.on_tick(function(dt: number)
    -- 1. Clicks from the VISE Menu (every tick: a later click replaces the previous one).
    bridge:poll()

    local step = if dt > 0.0 and dt < 0.25 then dt else (1.0 / 60.0)
    if not st.asked then
        st.asked = true
        ask_status()
    elseif st.ask_again > 0 then
        st.ask_again -= step
        if st.ask_again <= 0 and not (st.seen and st.gear_seen and st.pose_seen) then
            ask_status()
        end
    end

    -- 2. Labels from the latest state; publish at most 4 times a second when changed.
    if st.dirty then
        st.dirty = false
        refresh()
    end
    st.sync_t += step
    if bridge:is_dirty() and st.sync_t >= 0.25 then
        st.sync_t = 0.0
        bridge:sync(false)
    end
end)
