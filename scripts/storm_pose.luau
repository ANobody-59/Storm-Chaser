--!strict
-- STORM POSE for the Storm Chaser mod (GTA VI 1.0.2.1, VISE 0.9.1)
--
-- "Filming pose": the player stands holding the phone up as if filming the
-- storm, WITHOUT the real phone camera (phone states 13/14) being active, so the
-- game's photo mode can be opened for promo screenshots.
--
-- How: a looping in-place scenario on the player ped through
-- TASK::TASK_START_SCENARIO_IN_PLACE_HASH (0xEDD6EAB0ADB4ABC9), signature
-- "h,u32,i32,b,u32,f32,b->" (docs/re-shards/graphics-script-tasks: corroborated;
-- docs/re-deep/ped-flags-anims-tasks-1.0.2.1.md section 5: ms < 0 = infinite).
-- The scenario hashes come from vise-menu's live-registry-verified 1.0.2.1
-- catalog (plugins/vise-menu/src/scenario_catalog.hpp) and its curated
-- "Phone & Tech" presets (anim_player.hpp: phone_camera = stand_cellphone_camera,
-- "plays ... animations with props"). vise-menu plays them on the player exactly
-- like this: CLEAR_PED_TASKS_IMMEDIATELY, then the _HASH native with the ped's
-- own heading, -1 ms, enter anim on. The scenario brings its own phone prop, so
-- this script attaches nothing and has nothing to delete.
--
-- Never the old 9-cell TASK_START_SCENARIO_IN_PLACE (raw scrString crash trap):
-- only plain JOAAT32 numbers go to scenario natives here.
--
-- Methods (CONFIG.methods, tried in order until the game reports the ped in a
-- scenario via PED::IS_PED_USING_ANY_SCENARIO / TASK::IS_PED_ACTIVE_IN_SCENARIO,
-- both "h,b->b"):
--   1. stand_cellphone_camera          (0xF7356024) phone held up, camera
--   2. stand_cellphone_camera_overhead (0x8DCC66AD) phone held up high
--   3. stand_cellphone_camera via TASK_START_SCENARIO_AT_POSITION
--      ("h,u32,v3,f32,i32,b,b,i32,f32,b->", heading radians)
--   4. stand_cellphone                 (0xA98783F1) looking at the phone (last resort)
-- If none is confirmed, method 1 is started again and kept (reported as
-- "unconfirmed") since the confirm query may simply not count player scenarios.
-- Not used: TASK_PLAY_ANIM (removed in 1.0.2.1) / PLAY_ENTITY_SCRIPTED_ANIM (no
-- documented phone-filming dict/clip to feed it), and MOBILE:: phone states (no
-- documented "held up" state that is not the camera, which blocks photo mode).
--
-- Auto stop (never traps control), checked only while the game is running
-- (MISC::GET_FRAME_TIME > 0, so a paused game / photo mode does not stop it):
--   moving stick / WASD (INPUT_MOVE_UD / INPUT_MOVE_LR held), speed > 0.5 m/s,
--   entering a vehicle, ragdoll, death, or the scenario ending by itself.
-- Tasks are only cleared when the ped is on foot, alive and not ragdolled
-- (CLEAR_PED_TASKS_IMMEDIATELY would yank a ped out of a car / snap a ragdoll).
--
-- Interface (VISE event bus):
--   listens "storm_chaser:pose" { action = "toggle" | "on" | "off" | "status" }
--   emits   "storm_pose:state"  { on = bool, ok = bool, reason = string, method = string }
--   after every change, once at load (first tick) and on "status".
-- No hotkey (F10 is VODKA's menu); use the VISE menu page. Log lines start with "storm_pose: ".

type Method = { kind: string, name: string, hash: number }

local CONFIG = {
    hotkey = nil :: string?, -- e.g. "F11"; nil = event bus only
    confirm_s = 1.5,         -- seconds a method has to show up as a scenario before the next one is tried
    keep_unconfirmed = true, -- none confirmed: restart method 1 anyway and leave it on
    grace_s = 1.0,           -- no auto stop right after starting (enter anim, menu click)
    stop_speed = 0.5,        -- m/s
    stick_threshold = 0.5,   -- |move input| that counts as "wants to walk"
    stick_hold_s = 0.3,      -- held this long -> stop
    end_hold_s = 0.6,        -- confirmed scenario gone this long -> treat as stopped
    gentle_off = true,       -- "off" from the menu: CLEAR_PED_TASKS (exit anim) instead of immediately
    -- Pose styles (cycled from the VISE menu with action "next_style"); the chosen one is
    -- tried first, then the fallbacks below. Scenario hashes from vise-menu's
    -- scenario_catalog.hpp (stand_cellphone_camera_selfie is its "Phone: Take Selfie").
    styles = {
        { label = "Arm out", m = { kind = "scenario", name = "stand_cellphone_camera_selfie", hash = 0x966B6182 } },
        { label = "Held up high", m = { kind = "scenario", name = "stand_cellphone_camera_overhead", hash = 0x8DCC66AD } },
        { label = "Snap photo", m = { kind = "scenario", name = "stand_cellphone_camera", hash = 0xF7356024 } },
        { label = "Kneeling", m = { kind = "scenario", name = "kneel_cellphone_camera", hash = 0x64FD2914 } },
    } :: { { label: string, m: Method } },
    style = 1,
    fallbacks = {
        { kind = "scenario_at", name = "stand_cellphone_camera", hash = 0xF7356024 },
        { kind = "scenario", name = "stand_cellphone", hash = 0xA98783F1 },
    } :: { Method },
    methods = {} :: { Method }, -- built from style + fallbacks (rebuild_methods)
}
do
    local saved = vise.storage.get("pose_style")
    if type(saved) == "number" and CONFIG.styles[saved] ~= nil then
        CONFIG.style = saved
    end
end
local function rebuild_methods()
    -- In game only TASK_START_SCENARIO_AT_POSITION starts these scenarios on the player
    -- (the in-place call is never confirmed), so the chosen style goes "at position" first.
    local m = CONFIG.styles[CONFIG.style].m
    local list: { Method } = { { kind = "scenario_at", name = m.name, hash = m.hash }, m }
    for _, m in ipairs(CONFIG.fallbacks) do
        table.insert(list, m)
    end
    CONFIG.methods = list
end
rebuild_methods()

local N = vise.native.call
local MOVE_INPUTS = { vise.joaat("INPUT_MOVE_UD"), vise.joaat("INPUT_MOVE_LR") }

local st = {
    phase = "off",   -- "off" | "starting" | "on"
    idx = 0,         -- method being tried / running
    t = 0.0,         -- seconds in the current phase
    confirmed = false,
    gone_t = 0.0,
    stick_t = 0.0,
    method = "",
    fails = {} :: { string },
}
local pending: string? = nil
local announced = false

local function log(msg: string)
    vise.log("storm_pose: " .. msg)
end

local function emit(ok: boolean, reason: string)
    pcall(vise.events.emit, "storm_pose:state", { on = st.phase ~= "off", ok = ok, reason = reason, method = st.method,
        style = CONFIG.styles[CONFIG.style].label })
end

local function player_ped(): string?
    local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and ped ~= nil and vise.native.handle_valid(ped) then
        return ped
    end
    return nil
end

local function ask_bool(name: string, sig: string, ...): boolean?
    local ok, v = pcall(N, name, sig, ...)
    if ok and type(v) == "boolean" then
        return v
    end
    return nil
end

local function in_vehicle(ped: string): boolean
    return ask_bool("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true
        or ask_bool("PED::IS_PED_GETTING_INTO_A_VEHICLE", "h->b", ped) == true
end

local function ragdolled(ped: string): boolean
    return ask_bool("PED::IS_PED_RAGDOLL", "h->b", ped) == true
end

local function dead(ped: string): boolean
    return ask_bool("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true
end

local function speed(ped: string): number
    local ok, v = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", ped)
    if ok and type(v) == "number" and v == v then
        return v
    end
    return 0.0
end

-- true = in a scenario, false = not, nil = neither query answered
local function in_scenario(ped: string): boolean?
    local a = ask_bool("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", ped, false)
    local b = ask_bool("TASK::IS_PED_ACTIVE_IN_SCENARIO", "h,b->b", ped, false)
    if a == true or b == true then
        return true
    end
    if a == nil and b == nil then
        return nil
    end
    return false
end

local function game_running(): boolean
    local ok, ft = pcall(N, "MISC::GET_FRAME_TIME", "->f32")
    if ok and type(ft) == "number" then
        return ft > 0.0001
    end
    return true
end

local function stick_pushed(): boolean
    for _, h in ipairs(MOVE_INPUTS) do
        local ok, v = pcall(N, "PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, h)
        if ok and type(v) == "number" and math.abs(v) > CONFIG.stick_threshold then
            return true
        end
    end
    return false
end

-- Clears the player's tasks only when that is safe (on foot, alive, not ragdolled).
local function clear_tasks(ped: string?, gentle: boolean)
    if ped == nil or in_vehicle(ped) or ragdolled(ped) or dead(ped) then
        return
    end
    if gentle then
        local ok = pcall(N, "TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
        if ok then
            return
        end
    end
    pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
end

-- Starts method `m` on `ped`; returns nil on success or an error string.
local function start_method(ped: string, m: Method): string?
    pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    local okh, hdg = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    local h = if okh and type(hdg) == "number" and hdg == hdg then hdg else 0.0
    if m.kind == "scenario" then
        local ok, err = pcall(N, "TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->",
            ped, m.hash, -1, true, 0, h, false)
        if not ok then
            return "TASK_START_SCENARIO_IN_PLACE_HASH error: " .. tostring(err)
        end
        return nil
    elseif m.kind == "scenario_at" then
        local okp, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not okp or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
            return "no player position"
        end
        local ok, err = pcall(N, "TASK::TASK_START_SCENARIO_AT_POSITION", "h,u32,v3,f32,i32,b,b,i32,f32,b->",
            ped, m.hash, x, y, z, h, -1, false, true, 0, -1.0, false)
        if not ok then
            return "TASK_START_SCENARIO_AT_POSITION error: " .. tostring(err)
        end
        return nil
    end
    return "unknown method kind " .. m.kind
end

local function label(m: Method): string
    return if m.kind == "scenario_at" then "scenario " .. m.name .. " at position" else "scenario " .. m.name
end

local function set_off(reason: string, ok: boolean)
    st.phase = "off"
    st.idx = 0
    st.t = 0.0
    st.confirmed = false
    st.method = ""
    emit(ok, reason)
end

-- Tries methods from index `from` on; leaves st.phase = "starting" or reports failure.
local function try_from(ped: string, from: number)
    local list = CONFIG.methods
    local i = from
    while i <= #list do
        local m = list[i]
        local err = start_method(ped, m)
        if err == nil then
            st.phase = "starting"
            st.idx = i
            st.t = 0.0
            st.confirmed = false
            st.gone_t = 0.0
            st.stick_t = 0.0
            st.method = label(m)
            return
        end
        table.insert(st.fails, label(m) .. ": " .. err)
        log(label(m) .. " failed: " .. err)
        i += 1
    end
    -- every method tried
    local first = list[1]
    if CONFIG.keep_unconfirmed and first ~= nil and start_method(ped, first) == nil then
        st.phase = "on"
        st.idx = 1
        st.t = 0.0
        st.confirmed = false
        st.gone_t = 0.0
        st.stick_t = 0.0
        st.method = label(first) .. " (unconfirmed)"
        log("filming pose on (" .. st.method .. "); no method was confirmed: " .. table.concat(st.fails, "; "))
        emit(true, "pose started, but the game did not confirm it")
        return
    end
    clear_tasks(ped, false)
    log("filming pose failed: " .. table.concat(st.fails, "; "))
    set_off("no filming pose worked", false)
end

local function turn_on()
    local ped = player_ped()
    if ped == nil then
        emit(false, "no player")
        return
    end
    if in_vehicle(ped) then
        emit(false, "get out of the vehicle first")
        return
    end
    if dead(ped) or ragdolled(ped) then
        emit(false, "player can't pose right now")
        return
    end
    if speed(ped) > CONFIG.stop_speed * 2 then
        emit(false, "stand still first")
        return
    end
    st.fails = {}
    try_from(ped, 1)
end

local function turn_off(reason: string, gentle: boolean, clear: boolean)
    if st.phase == "off" then
        emit(true, reason)
        return
    end
    if clear then
        clear_tasks(player_ped(), gentle)
    end
    log("filming pose off (" .. reason .. ")")
    set_off(reason, true)
end

local function run_action(a: string)
    if a == "status" then
        emit(true, "status")
    elseif a == "next_style" then
        CONFIG.style = CONFIG.style % #CONFIG.styles + 1
        pcall(vise.storage.set, "pose_style", CONFIG.style)
        rebuild_methods()
        log("pose style: " .. CONFIG.styles[CONFIG.style].label)
        if st.phase ~= "off" then
            turn_off("style changed", false, true)
            turn_on()
        else
            emit(true, "style changed")
        end
    elseif a == "on" then
        if st.phase == "off" then
            turn_on()
        else
            emit(true, "already on")
        end
    elseif a == "off" then
        turn_off("turned off", CONFIG.gentle_off, true)
    else -- toggle
        if st.phase == "off" then
            turn_on()
        else
            turn_off("turned off", CONFIG.gentle_off, true)
        end
    end
end

local function watch(dt: number)
    if st.phase == "off" then
        return
    end
    local ped = player_ped()
    if ped == nil then
        set_off("player gone", true)
        return
    end
    if not game_running() then
        return -- paused / photo mode: keep the pose exactly as it is
    end
    st.t += dt
    -- hard stops first; no task clearing on these
    if dead(ped) then
        log("filming pose off (player died)")
        set_off("player died", true)
        return
    end
    if ragdolled(ped) then
        log("filming pose off (ragdoll)")
        set_off("knocked over", true)
        return
    end
    if in_vehicle(ped) then
        log("filming pose off (vehicle)")
        set_off("entered a vehicle", true)
        return
    end

    local sc = in_scenario(ped)
    if st.phase == "starting" then
        if sc == true then
            st.phase = "on"
            st.confirmed = true
            st.t = 0.0
            log("filming pose on (" .. st.method .. ")")
            if #st.fails > 0 then
                log("earlier methods: " .. table.concat(st.fails, "; "))
            end
            emit(true, "pose on")
            return
        end
        if st.t >= CONFIG.confirm_s then
            local why = if sc == nil then "scenario queries did not answer" else "not in a scenario after " .. CONFIG.confirm_s .. " s"
            table.insert(st.fails, st.method .. ": " .. why)
            log(st.method .. " not confirmed: " .. why)
            try_from(ped, st.idx + 1)
            return
        end
    elseif st.confirmed then
        if sc == false then
            st.gone_t += dt
            if st.gone_t >= CONFIG.end_hold_s then
                log("filming pose off (scenario ended)")
                set_off("pose ended", true)
                return
            end
        else
            st.gone_t = 0.0
        end
    end

    if st.t < CONFIG.grace_s then
        return
    end
    if speed(ped) > CONFIG.stop_speed then
        turn_off("player moved", false, true)
        return
    end
    if stick_pushed() then
        st.stick_t += dt
        if st.stick_t >= CONFIG.stick_hold_s then
            turn_off("player moved", false, true)
            return
        end
    else
        st.stick_t = 0.0
    end
end

vise.events.on("storm_chaser:pose", function(p: any)
    local action = if type(p) == "table" then p.action elseif type(p) == "string" then p else "toggle"
    if action == nil then
        action = "toggle"
    end
    if action == "toggle" or action == "on" or action == "off" or action == "status" or action == "next_style" then
        pending = action
    else
        log("unknown action " .. tostring(action))
    end
end)

vise.on_tick(function(dt: number)
    if not vise.native.available() then
        return
    end
    local hk = CONFIG.hotkey
    if hk ~= nil then
        local okk, pressed = pcall(vise.input.just_pressed, hk)
        if okk and pressed then
            pending = "toggle"
        end
    end
    local ok, err = pcall(function()
        if not announced then
            announced = true
            emit(true, "loaded")
        end
        local a = pending
        if a ~= nil then
            pending = nil
            run_action(a)
        end
        watch(dt)
    end)
    if not ok then
        log("tick error: " .. tostring(err))
        if st.phase ~= "off" then
            clear_tasks(player_ped(), false)
            set_off("error: " .. tostring(err), false)
        end
    end
end)

vise.on_unload(function(reason: string)
    if reason == "shutdown" then
        return
    end
    if st.phase ~= "off" then
        pcall(clear_tasks, player_ped(), false)
        st.phase = "off"
    end
end)
