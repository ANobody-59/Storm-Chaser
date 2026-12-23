--!strict
-- storm_phone.luau: Chaser HQ on the iFruit phone for the Storm Chaser mod (GTA VI 1.0.2.1, VISE).
--
-- Adds a "Chaser HQ" tile to the phone's home screen. Opening it draws the app on the
-- handset's own 3D screen, in the player's hand: a render target of ours is swapped in for
-- the phone's screen while the app is open, drawn with VISE's ui_kit_draw (the game's own
-- sprite drawing, not the overlay, so it also shows with frame generation on), and the
-- phone's own screen is given back when the app closes.
--
-- The way a render target is put on the handset was worked out by vise-trailer
-- (bagelshootingvertigo) and Palmshift (Piixell); phone-kit by dazacode (MIT OR
-- Apache-2.0, github.com/dazacode/phone-kit) showed it in Luau. This is our own code.
--
-- A folder of apps: LIVE, STORM, CONTRACTS, AFTERMATH, SETTINGS (left / right between them).
-- Up / down picks a row, A or Enter runs it, B or Backspace closes the app. Rows send "storm_chaser:cmd" (storm_chaser.luau), the
-- same commands as the VISE Menu page, and the pages follow "storm_chaser:state".

local D = require("ui_kit_draw")
local Lang = require("storm_lang")
Lang.init()
local t = Lang.t

local TAG = "storm_phone: "
local N = vise.native
local phone: any = if type(vise.gameui) == "table" then (vise.gameui :: any).phone else nil

local RT_W, RT_H = 690, 1206 -- the size phone-kit, Palmshift and vise-trailer allocate
local RT_FORMAT = 28
local WARM_DRAWS = 3 -- draws into a new render target before it goes on the handset
local SETTLE = 0.5 -- the game draws a frame or two behind: keep ours alive this long after giving back
local BLOCK_AFTER = 0.3 -- keep the phone's buttons blocked this long after closing
local ICON = "storm_chaser_app_icon.png" -- round, with a see-through background

-- Controls the phone's own screens and the player react to (the list Palmshift found).
-- The phone's controls (the list Palmshift found), minus the game-menu family: in GTA VI a
-- switched-off action reads as not pressed, and that family is how most controllers and the
-- keyboard reach scripts (Chaser HQ's panel and VISE's UI kit read it too). The script-pad and
-- frontend families, the extras and the phone button stay off while the app is open.
local PHONE_BUTTON = 0x4CF871D0
local BLOCK = {
    0x0DC15ADD, 0x6319DB71, 0xB1DA5574, 0x05CA7C52,
    0x1AF81D9E, 0xA65EBAB4, 0x82A9B758, 0xDEB34313,
    0x37933367, 0xC7B5340A, 0x22A3B800, 0x156F7119,
    0xD596CFB0, 0x771D6E13, 0x7C0162C0, 0x4CF871D0,
}

-- Buttons: pad names, then VISE key names (arrows, Enter, Backspace: letter keys also move the player).
local KEYS = {
    up = { { "DPAD_UP" }, { "UP" } },
    down = { { "DPAD_DOWN" }, { "DOWN" } },
    left = { { "DPAD_LEFT", "LB" }, { "LEFT" } },
    right = { { "DPAD_RIGHT", "RB" }, { "RIGHT" } },
    accept = { { "A", "CROSS" }, { "RETURN" } },
    back = { { "B", "CIRCLE" }, { "BACK" } },
}
local REPEAT_DELAY, REPEAT_EVERY = 0.35, 0.08
-- The game's own menu buttons (game menu, script pad, frontend families), the same ones
-- Chaser HQ's panel reads. The keyboard reaches scripts through these, not as key codes.
-- They're switched off for the phone while the app is open (a switch-off lasts one frame),
-- so they're read at the very start of each tick, before this tick switches them off.
local GAME_BTN: { [string]: { number } } = {
    up = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71 },
    down = { 0x4403F97F, 0xB1DA5574, 0x05CA7C52 },
    left = { 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 },
    right = { 0x65F9EC5B, 0x82A9B758, 0xDEB34313 },
    accept = { 0x43DBF61F, 0x37933367, 0xC7B5340A },
    back = { 0x308588E6, 0x22A3B800, 0x156F7119 },
}
local game_now: { [string]: boolean } = {}
local game_was: { [string]: boolean } = {}
local input_said: { [string]: boolean } = {}

local function log(s: string)
    vise.log(TAG .. s)
end
local function call(name: string, sig: string, ...: any): any
    return N.call(name, sig, ...)
end
local function valid(e: any): boolean
    return type(e) == "string" and N.handle_valid(e)
end
local function clock(): number
    return vise.time.clock()
end
local function cmd(name: string)
    pcall(vise.events.emit, "storm_chaser:cmd", { cmd = name })
    pcall(vise.events.emit, "storm_chaser:cmd", { cmd = "status" })
end

-- ---- what the pages show ----------------------------------------------------------------
local st: any = { active = false, live = false, viewers = 0, footage = 0, earned = 0 }
vise.events.on("storm_chaser:state", function(p: any)
    if type(p) == "table" then
        st = p
    end
end)
-- Weazel News contracts and chaser rank (storm_contracts.luau); nil until it reports.
local con: any = nil
vise.events.on("storm_contracts:state", function(p: any)
    if type(p) == "table" then
        con = p
    end
end)
local function contract_cmd(name: string, i: number?)
    pcall(vise.events.emit, "storm_contracts:cmd", { cmd = name, i = i })
end
-- Aftermath jobs (storm_aftermath.luau), ~1 Hz.
local after: { any } = {}
vise.events.on("storm_aftermath:jobs", function(p: any)
    if type(p) == "table" and type(p.jobs) == "table" then
        after = p.jobs
    end
end)
local gear = { on = false, busy = false }
vise.events.on("storm_gear:state", function(p: any)
    if type(p) == "table" then
        gear.on = p.on == true
        gear.busy = p.reason == "busy"
    end
end)

-- ---- app state --------------------------------------------------------------------------
local app = {
    tile = nil :: number?, icon = nil :: string?, add_at = 0.0, add_tries = 0,
    open = false, opened_at = 0.0, closing = false, block_until = 0.0,
    page = 1, sel = 1, last_press = {} :: { [string]: number }, held = {} :: { [string]: number },
    flash = 0.0, flash_text = "", phone_state = nil :: number?,
    home_sel = 1, -- page 0 is the folder: a grid of the apps
}
local rt: any = { id = nil, entity = nil, original = nil, attached = false, confirmed = false, draws = 0, restoring = false, settle = nil }

local PAGES = { "LIVE", "STORM", "CONTRACTS", "AFTERMATH", "SETTINGS" }

local function onoff(v: any): string
    return t(if v == true then "ON" else "OFF")
end
local function money(n: any): string
    local v = math.floor(tonumber(n) or 0)
    local s = tostring(v)
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then
        out = out:sub(2)
    end
    return "$" .. out
end

local FILTER_NAMES: { [string]: string } = { strict = "STRICT", slurs = "SLURS ONLY", off = "OFF" }

type Row = { label: string, value: string?, act: () -> (), closes: boolean? }

local function rows_for(page: string): { Row }
    local r: { Row } = {}
    table.insert(r, { label = "<  " .. t("All apps"), act = function()
        app.home_sel = table.find(PAGES, page) or 1
        app.page = 0
    end })
    if page == "LIVE" then
        table.insert(r, { label = t(if st.live then "End stream" else "Go live on Snapmatic"), act = function() cmd("toggle_stream") end })
        table.insert(r, { label = t("CHASER GEAR"), value = if gear.busy then "..." else onoff(gear.on),
            act = function() pcall(vise.events.emit, "storm_chaser:gear", { action = "toggle" }) end })
        table.insert(r, { label = t("Snapmatic LIVE overlay"), value = onoff(st.hud), act = function() cmd("toggle_hud") end })
        table.insert(r, { label = t("Twitch chat"), value = onoff(st.twitch), act = function() cmd("toggle_twitch") end })
        table.insert(r, { label = t("Twitch chat filter"), value = t(FILTER_NAMES[tostring(st.filter)] or "STRICT"), act = function() cmd("cycle_filter") end })
    elseif page == "STORM" then
        if st.career == true then
            if st.storm_on or st.active then
                table.insert(r, { label = t("End storm"), act = function() cmd("end_storm") end })
            end
            table.insert(r, { label = t("Career mode"), value = t("ON"), act = function() cmd("toggle_career") end })
            table.insert(r, { label = t("Call chase vehicle"), act = function() cmd("call_vehicle") end })
        else
            if st.storm_on or st.active then
                table.insert(r, { label = t("End storm"), act = function() cmd("end_storm") end })
                table.insert(r, { label = t("Freeze the storm in place"), value = onoff(st.frozen), act = function() cmd("toggle_freeze") end })
            else
                table.insert(r, { label = t("Start a storm"), act = function() cmd("start_storm") end })
                table.insert(r, { label = t("Start a tornado"), value = t("EXPERIMENTAL"), act = function() cmd("start_tornado") end })
            end
            table.insert(r, { label = t("Call chase vehicle"), act = function() cmd("call_vehicle") end })
            table.insert(r, { label = t("Photo: still hurricane"), act = function() cmd("photo_storm") end })
            table.insert(r, { label = t("Photo: still tornado"), act = function() cmd("photo_tornado") end })
        end
    elseif page == "CONTRACTS" then
        -- CONTRACTS: the active job (abandon), then Weazel News' offers (accept).
        if st.career ~= true then
            table.insert(r, { label = t("Turn on career mode"), act = function() cmd("toggle_career") end })
        elseif con ~= nil then
            if con.active ~= nil then
                table.insert(r, { label = t("Abandon contract"), value = string.format("%d%%", math.floor((tonumber(con.active.frac) or 0) * 100)),
                    act = function() contract_cmd("abandon") end })
            end
            for i, o in con.offers or {} do
                local idx = i
                table.insert(r, { label = tostring(o.short or ""), value = money(o.pay), act = function() contract_cmd("accept", idx) end })
            end
        end
    elseif page == "AFTERMATH" then
        for _, j in after do
            local d = tonumber(j.dist) or 0
            local dist = if d >= 1000 then string.format("%.1f km", d / 1000) else string.format("%d m", math.floor(d))
            local kind = t(if j.kind == "stranded" then "Stranded" else "Supplies")
            local where = if j.phase == "ride" or j.phase == "drop" then t("Shelter") else dist
            local id = j.id
            table.insert(r, { label = kind .. "  " .. where, value = money(j.pay),
                act = function() pcall(vise.events.emit, "storm_aftermath:cmd", { cmd = "waypoint", id = id }) end })
        end
    else
        table.insert(r, { label = t("Career mode"), value = onoff(st.career), act = function() cmd("toggle_career") end })
        table.insert(r, { label = t("Auto storms"), value = onoff(st.auto), act = function() cmd("toggle_auto") end })
        table.insert(r, { label = t("Time between storms"), value = t(tostring(st.gap_name or "")), act = function() cmd("cycle_gap") end })
        table.insert(r, { label = t("Tornadoes"), value = t(tostring(st.tornado_name or "")), act = function() cmd("cycle_tornado") end })
        table.insert(r, { label = t("Storm sirens"), value = onoff(st.sirens), act = function() cmd("toggle_sirens") end })
        table.insert(r, { label = t("Overlay on the right side"), value = onoff(st.hud_right), act = function() cmd("toggle_hud_right") end })
        table.insert(r, { label = t("Language"), value = Lang.name(Lang.get()), act = function() Lang.set(Lang.next(Lang.get())) end })
        table.insert(r, { label = t("FOOTAGE") .. " / " .. t("GARAGE"), value = "F6", closes = true,
            act = function() cmd("open_hq_phone") end })
    end
    return r
end

-- ---- drawing (UI units: the render target is about 618 x 1080) -----------------------------
local BG = { 12, 12, 16, 1 }
local CARD = { 28, 28, 36, 1 }
local ROW = { 22, 22, 28, 1 }
local HOT = { 255, 46, 136, 1 } -- Snapmatic pink: the selected row
local TEXT = { 255, 255, 255, 1 }
local DIM = { 160, 160, 172, 1 }
local LIVE_RED = { 230, 30, 50, 1 }
local GRAD = { { 255, 46, 136 }, { 255, 72, 110 }, { 255, 98, 84 }, { 255, 124, 60 }, { 255, 150, 40 } }

local function career(): string
    return t("Career: %s earned, %s storms", money(st.earned), tostring(math.floor(tonumber(st.storms_chased) or 0)))
end

local function card_lines(page: string): { { string } }
    -- { text, style } style: "big" | "head" | "" (body) | "dim"
    if page == "LIVE" then
        if st.live then
            return { { string.format("%d", math.floor(tonumber(st.viewers) or 0)), "big" }, { t("watching"), "dim" },
                { t("FOOTAGE") .. "  " .. money(st.footage), "" }, { career(), "dim" } }
        end
        return { { t("OFFLINE"), "head" }, { t("Viewers and tips while you film"), "dim" },
            { t("FOOTAGE") .. "  " .. money(st.footage), "" }, { career(), "dim" } }
    elseif page == "STORM" then
        if st.active then
            local d = tonumber(st.dist) or 0
            local dist = if d >= 1000 then string.format("%.1f km", d / 1000) else string.format("%d m", math.floor(d))
            local left = math.max(0, (tonumber(st.lifetime) or 0) - (tonumber(st.age) or 0))
            return { { tostring(st.title or st.name or ""), "head" }, { dist .. "  " .. t(tostring(st.zone or "")), "" },
                { string.format("%s %d m/s", t("WIND"), math.floor(tonumber(st.wind) or 0)), "" },
                { t("%d:%02d left", math.floor(left / 60), math.floor(left % 60)), "dim" } }
        end
        return { { t("NO ACTIVE STORMS"), "head" }, { career(), "dim" } }
    elseif page == "CONTRACTS" then
        if con == nil then
            return { { t("CONTRACTS"), "head" }, { t("Needs storm_contracts.luau"), "dim" } }
        end
        local head = { t("%s  -  %d rep", tostring(con.rank or ""), math.floor(tonumber(con.rep) or 0)), "head" }
        if st.career ~= true then
            return { head, { t("Career mode is off"), "" }, { t("Contracts count in career mode only"), "dim" } }
        end
        local nxt = if con.next_rank ~= nil then t("Next: %s at %d rep", tostring(con.next_rank), math.floor(tonumber(con.next_rep) or 0))
            else t("Top rank: Legend")
        local a = con.active
        if a ~= nil then
            return { head, { tostring(a.long or ""), "" }, { tostring(a.progress or ""), "" },
                { t("Pays %s  +%d rep", money(a.pay), math.floor(tonumber(a.rep) or 0)), "dim" } }
        end
        local offers = if type(con.offers) == "table" then #con.offers else 0
        local pick = if offers > 0 then t("Pick a Weazel News job below") else t("No jobs right now - new ones after the next storm")
        return { head, { pick, "" }, { nxt, "dim" } }
    end
    if page == "AFTERMATH" then
        if #after == 0 then
            return { { t("NO AFTERMATH JOBS"), "head" }, { t("Jobs appear when a storm ends"), "dim" } }
        end
        return { { t("%d jobs near the storm's path", #after), "head" }, { t("Pick a job to set a waypoint"), "dim" } }
    end
    return { { t("SETTINGS"), "head" }, { Lang.name(Lang.get()), "dim" } }
end

-- The folder: one icon per app, 3 across. Each icon is drawn from rectangles (no pictures).
local ICON_COLORS: { [string]: { number } } = {
    LIVE = { 230, 30, 50, 1 }, STORM = { 40, 110, 220, 1 }, CONTRACTS = { 235, 170, 20, 1 },
    AFTERMATH = { 30, 160, 90, 1 }, SETTINGS = { 90, 90, 104, 1 },
}
local function draw_glyph(name: string, x: number, y: number, s: number)
    local w = { 255, 255, 255, 1 }
    local c = x + s / 2
    if name == "LIVE" then -- a record dot in a ring
        D.round_rect(c - s * 0.26, y + s * 0.24, s * 0.52, s * 0.52, s * 0.26, w)
        D.round_rect(c - s * 0.16, y + s * 0.34, s * 0.32, s * 0.32, s * 0.16, ICON_COLORS.LIVE)
        D.round_rect(c - s * 0.1, y + s * 0.4, s * 0.2, s * 0.2, s * 0.1, w)
    elseif name == "STORM" then -- a funnel: bars narrowing downwards
        local widths = { 0.62, 0.48, 0.36, 0.24, 0.14 }
        for i, f in widths do
            D.round_rect(c - s * f / 2 + (if i % 2 == 0 then s * 0.04 else 0), y + s * (0.16 + (i - 1) * 0.14), s * f, s * 0.08, s * 0.04, w)
        end
    elseif name == "CONTRACTS" then -- a clipboard with lines
        D.round_rect(c - s * 0.24, y + s * 0.18, s * 0.48, s * 0.64, s * 0.06, w)
        D.rect(c - s * 0.1, y + s * 0.14, s * 0.2, s * 0.08, ICON_COLORS.CONTRACTS)
        for i = 0, 2 do
            D.rect(c - s * 0.15, y + s * (0.34 + i * 0.13), s * 0.3, s * 0.05, ICON_COLORS.CONTRACTS)
        end
    elseif name == "AFTERMATH" then -- a first-aid cross
        D.rect(c - s * 0.09, y + s * 0.2, s * 0.18, s * 0.6, w)
        D.rect(c - s * 0.3, y + s * 0.41, s * 0.6, s * 0.18, w)
    else -- SETTINGS: three sliders
        for i = 0, 2 do
            local ly = y + s * (0.28 + i * 0.22)
            D.rect(c - s * 0.3, ly, s * 0.6, s * 0.05, w)
            local kx = c + s * (if i == 1 then 0.12 else -0.14)
            D.round_rect(kx - s * 0.06, ly - s * 0.045, s * 0.12, s * 0.14, s * 0.06, w)
        end
    end
end

local function draw_home(W: number, H: number)
    local cols, size, gapx = 3, 150, 0
    gapx = (W - 2 * 42 - cols * size) / (cols - 1)
    for i, name in PAGES do
        local col, row = (i - 1) % cols, (i - 1) // cols
        local x = 42 + col * (size + gapx)
        local y = 170 + row * 250
        local on = i == app.home_sel
        if on then
            D.round_rect(x - 10, y - 10, size + 20, size + 20, 42, HOT)
        end
        D.round_rect(x, y, size, size, 36, ICON_COLORS[name] or CARD)
        draw_glyph(name, x, y, size)
        local label_color = if on then TEXT else DIM
        D.text(t(name), x + size / 2, y + size + 18, { size = 24, face = "condensed", align = "center", color = label_color, max_width = size + 30 })
    end
    D.text(t("A open    B close"), W / 2, H - 50, { size = 22, align = "center", color = DIM, max_width = W - 48 })
end

local function draw_app()
    local W, H = D.width(), D.height()
    D.rect(0, 0, W, H, BG)
    for i, c in GRAD do
        D.rect((i - 1) * W / #GRAD, 0, W / #GRAD + 1, 12, { c[1], c[2], c[3], 1 })
    end
    D.text("CHASER HQ", 36, 44, { size = 54, face = "condensed", color = TEXT })
    if st.live then
        D.round_rect(W - 150, 52, 114, 44, 22, LIVE_RED)
        D.text("LIVE", W - 93, 59, { size = 28, face = "bold", align = "center", color = TEXT })
    end
    if app.page == 0 then
        draw_home(W, H)
        return
    end
    -- this app's name, with the next and previous apps either side (left / right)
    local pname = PAGES[app.page]
    local n = #PAGES
    D.text("<  " .. t(PAGES[(app.page - 2) % n + 1]), 36, 136, { size = 22, face = "condensed", color = DIM, max_width = 160 })
    D.text(t(PAGES[app.page % n + 1]) .. "  >", W - 36, 136, { size = 22, face = "condensed", align = "right", color = DIM, max_width = 160 })
    D.text(t(pname), W / 2, 124, { size = 36, face = "condensed", align = "center", color = TEXT, max_width = W - 360 })
    D.rect(W / 2 - 40, 172, 80, 5, HOT)
    -- card
    D.round_rect(24, 200, W - 48, 210, 24, CARD)
    local y = 222
    for _, l in card_lines(pname) do
        local style = l[2]
        if style == "big" then
            D.text(l[1], 52, y, { size = 76, face = "condensed", color = TEXT })
            y += 82
        elseif style == "head" then
            D.text(l[1], 52, y, { size = 38, face = "condensed", color = TEXT, max_width = W - 104 })
            y += 50
        else
            local body_color = if style == "dim" then DIM else TEXT
            D.text(l[1], 52, y, { size = 26, color = body_color, max_width = W - 104 })
            y += 36
        end
        if y > 384 then
            break
        end
    end
    -- the active contract's progress bar, under the card's text
    if pname == "CONTRACTS" and con ~= nil and con.active ~= nil then
        local frac = math.clamp(tonumber(con.active.frac) or 0, 0, 1)
        D.round_rect(52, 390, W - 104, 10, 5, ROW)
        if frac > 0 then
            D.round_rect(52, 390, math.max(10, (W - 104) * frac), 10, 5, HOT)
        end
    end
    -- rows
    local rows = rows_for(pname)
    if app.sel > #rows then
        app.sel = #rows
    end
    local ry = 436
    for i, row in rows do
        local on = i == app.sel
        if on then
            D.round_rect(24, ry, W - 48, 76, 18, HOT)
        else
            D.rect(24, ry, W - 48, 76, ROW)
        end
        local vw = 0
        if row.value ~= nil and row.value ~= "" then
            local value_color = if on then TEXT else DIM
            vw = D.text(row.value, W - 48, ry + 22, { size = 26, align = "right", color = value_color, max_width = 200 })
        end
        D.text(row.label, 48, ry + 20, { size = 28, face = "bold", color = TEXT, max_width = W - 120 - vw })
        ry += 84
        if D.full() then
            break
        end
    end
    -- confirmation line and hints
    if app.flash > clock() then
        D.text(app.flash_text, W / 2, H - 92, { size = 24, align = "center", color = TEXT, max_width = W - 48 })
    end
    D.text(t("A select    B close    < > apps"), W / 2, H - 50, { size = 22, align = "center", color = DIM, max_width = W - 48 })
end

-- ---- the handset's screen (after phone-kit's runtime) ----------------------------------------
local function handset(): string?
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not valid(ped) then
        return nil
    end
    local model = call("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped)
    if type(model) ~= "number" or model == 0 then
        return nil
    end
    for _, native in { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" } do
        local e = call(native, "h->h", ped)
        if valid(e) and call("ENTITY::GET_ENTITY_MODEL", "h->u32", e) == model then
            return e
        end
    end
    return nil
end
local function screen_of(e: string): any
    return call("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", e, 0)
end
local function set_screen(e: string, id: number)
    call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", e, 0, id)
end

-- Gives the phone its own screen back and frees ours; true when done.
local function give_back(): boolean
    if not rt.id then
        return true
    end
    -- Never wait long: if the phone was put away (or swapped) under us, the screen to give back
    -- may never come back. After 2 s our render target is freed anyway.
    if rt.give_by == nil then
        rt.give_by = clock() + 2
    end
    local late = clock() > rt.give_by
    if rt.attached and valid(rt.entity) and not late then
        local now = screen_of(rt.entity)
        if not rt.restoring and (now == rt.id or now == rt.original or type(now) ~= "number" or now <= 0) then
            set_screen(rt.entity, rt.original)
            rt.restoring = true
            now = screen_of(rt.entity)
        end
        if rt.restoring and now ~= rt.original then
            return false
        end
    end
    if not rt.settle then
        rt.settle = clock() + SETTLE
        return false
    end
    if clock() < rt.settle and not late then
        return false
    end
    call("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt.id)
    rt = { id = nil, entity = nil, original = nil, attached = false, confirmed = false, draws = 0, restoring = false, settle = nil, give_by = nil }
    return true
end

local function render(dt: number)
    local e = handset()
    if not e then
        if not rt.id and clock() - app.opened_at < 1.5 then
            return -- the handset can take a moment to reach the hand
        end
        error("the phone is not in the player's hand")
    end
    if rt.entity and rt.entity ~= e then
        error("the phone changed")
    end
    if not rt.id then
        local id = call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", RT_W, RT_H, RT_FORMAT, false)
        if type(id) ~= "number" or id <= 0 then
            error("no render target")
        end
        rt.id, rt.entity = id, e
    end
    if rt.draws >= WARM_DRAWS then
        if not rt.attached then
            local orig = screen_of(e)
            if type(orig) ~= "number" or orig <= 0 or orig == rt.id then
                error("the phone has no screen to swap")
            end
            rt.original, rt.attached = orig, true
            set_screen(e, rt.id)
            log("on the handset")
        else
            local now = screen_of(e)
            if now == rt.id then
                rt.confirmed = true
            elseif rt.confirmed then
                error("the game took the phone's screen back")
            end
        end
    end
    local default = call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
    D.begin_frame(dt)
    if D.backend() ~= "game" then
        D.end_frame()
        error("VISE's game drawing is not available")
    end
    local ow, oh = D.width(), D.height() -- only the aspect matters to set_screen
    D.set_screen(RT_W, RT_H)
    call("HUD::SET_TEXT_RENDER_ID", "i32->", rt.id)
    local ok, err = pcall(draw_app)
    call("HUD::SET_TEXT_RENDER_ID", "i32->", default)
    D.set_screen(ow, oh)
    D.end_frame()
    if not ok then
        error(err)
    end
    rt.draws += 1
end

-- ---- opening, closing and input -----------------------------------------------------------
local function close(reason: string)
    if not app.open then
        return
    end
    log("closed (" .. reason .. ")")
    app.open = false
    app.closing = true
    app.block_until = clock() + BLOCK_AFTER
end

local function open()
    if app.open then
        return
    end
    app.open, app.closing, app.opened_at = true, false, clock()
    app.page, app.sel = 0, 1 -- opens on the folder
    table.clear(app.held)
    cmd("status")
    local function q(f: string): string
        local fn = (vise.input :: any)[f]
        if type(fn) ~= "function" then
            return "n/a"
        end
        local ok, v = pcall(fn)
        return tostring(if ok then v else "error")
    end
    log("opened; pad connected=" .. q("pad_connected") .. " type=" .. q("pad_type") .. " backend=" .. q("pad_backend")
        .. " name=" .. q("pad_name"))
    app.phone_state = nil
end

local FAMILY = { "game menu", "script pad", "frontend" }
local family_said: { [string]: boolean } = {}
local function read_game_buttons()
    for name, list in GAME_BTN do
        local down = false
        for i, h in list do
            local ok2, d2 = pcall(N.call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, h)
            if ok2 and d2 == true then
                down = true
                local key = name .. i
                if app.open and not family_said[key] then
                    family_said[key] = true
                    log("button " .. name .. " fires through the " .. FAMILY[i] .. " family")
                end
                break
            end
        end
        game_was[name] = game_now[name] == true
        game_now[name] = down
    end
end

local function said(source: string)
    if not input_said[source] then
        input_said[source] = true
        log("input works through " .. source)
    end
end

local function pressed(name: string, dt: number): boolean
    local spec = KEYS[name]
    local now = clock()
    local fresh = false
    if game_now[name] and not game_was[name] then
        fresh = true
        said("the game's menu buttons")
    end
    for _, b in spec[1] do
        local ok, yes = pcall(vise.input.pad_just_pressed, b)
        if ok and yes == true then
            fresh = true
            said("the pad")
        end
    end
    for _, k in spec[2] do
        local ok, yes = pcall(vise.input.just_pressed, k)
        if ok and yes == true then
            fresh = true
            said("the keyboard")
        end
    end
    -- The keyboard can also reach us as the virtual pad: one press within 0.12 s counts once.
    if fresh then
        if now - (app.last_press[name] or -1) < 0.12 then
            return false
        end
        app.last_press[name] = now
        if name == "up" or name == "down" then
            app.held[name] = now + REPEAT_DELAY
        end
        return true
    end
    -- A held up / down repeats, like a menu list.
    local next_at = app.held[name]
    if next_at ~= nil then
        local down = game_now[name] == true
        for _, b in spec[1] do
            local ok, yes = pcall(vise.input.pad_is_down, b)
            if ok and yes == true then
                down = true
            end
        end
        for _, k in spec[2] do
            local ok, yes = pcall(vise.input.is_down, k)
            if ok and yes == true then
                down = true
            end
        end
        if not down then
            app.held[name] = nil
        elseif now >= next_at then
            app.held[name] = now + REPEAT_EVERY
            return true
        end
    end
    return false
end

local function handle_input(dt: number)
    if app.page == 0 then
        -- the folder: pick an app (3 across), A opens it, B closes Chaser HQ
        local n = #PAGES
        if pressed("back", dt) then
            close("B")
            return
        end
        if pressed("left", dt) then
            app.home_sel = (app.home_sel - 2) % n + 1
        elseif pressed("right", dt) then
            app.home_sel = app.home_sel % n + 1
        end
        if pressed("up", dt) then
            app.home_sel = if app.home_sel > 3 then app.home_sel - 3 else math.min(n, app.home_sel + 3)
        elseif pressed("down", dt) then
            app.home_sel = if app.home_sel + 3 <= n then app.home_sel + 3 elseif app.home_sel > 3 then app.home_sel - 3 else app.home_sel
        end
        if pressed("accept", dt) then
            app.page, app.sel = app.home_sel, 1
        end
        return
    end
    local rows = rows_for(PAGES[app.page])
    -- B also reaches the phone under us and puts it away, so B closes Chaser HQ everywhere.
    -- The "All apps" row (first in every app) goes back to the folder.
    if pressed("back", dt) then
        close("B")
        return
    end
    if pressed("left", dt) then
        app.page = (app.page - 2) % #PAGES + 1
        app.sel = 1
    elseif pressed("right", dt) then
        app.page = app.page % #PAGES + 1
        app.sel = 1
    end
    if pressed("up", dt) and #rows > 0 then
        app.sel = (app.sel - 2) % #rows + 1
    elseif pressed("down", dt) and #rows > 0 then
        app.sel = app.sel % #rows + 1
    end
    if pressed("accept", dt) then
        local row = rows[app.sel]
        if row ~= nil then
            local ok, err = pcall(row.act)
            if not ok then
                log("row failed: " .. tostring(err))
            end
            app.flash, app.flash_text = clock() + 1.5, row.label
            if row.closes == true then
                close("full Chaser HQ")
            end
        end
    end
end

-- ---- the tile ---------------------------------------------------------------------------
local function add_tile()
    if app.tile ~= nil or phone == nil or type(phone.app_add) ~= "function" then
        return
    end
    if clock() < app.add_at or app.add_tries >= 20 then
        return
    end
    app.add_tries += 1
    app.add_at = clock() + 5
    if app.icon == nil then
        local ok, key = pcall(vise.gameui.picture_load, ICON, "storm_chaser_phone_icon")
        if ok and type(key) == "string" then
            app.icon = key
        end
    end
    local ok, tile, why = pcall(phone.app_add, "storm_chaser_hq", "Chaser HQ", app.icon)
    if ok and type(tile) == "number" then
        app.tile = tile
        log("Chaser HQ tile on the home screen")
    elseif app.add_tries == 1 or app.add_tries == 20 then
        log("tile not added yet: " .. tostring(if ok then why else tile))
    end
end

-- ---- the tick ---------------------------------------------------------------------------
local function tick(dt: number)
    read_game_buttons() -- first: later in this tick they're switched off for the phone
    add_tile()
    if not N.available() then
        if app.open then
            close("game not available")
        end
        return
    end
    local launched = false
    if app.tile ~= nil then
        local n = phone.app_poll(app.tile) -- always read, so a press while closing isn't kept for later
        launched = type(n) == "number" and n > 0
    end
    if app.closing or clock() < app.block_until then
        for _, c in BLOCK do
            if c ~= PHONE_BUTTON then -- never keep the phone from coming out again
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, false)
            end
        end
    end
    if app.closing then
        if give_back() then
            app.closing = false
        end
        return
    end
    if launched and phone.is_open() then
        open()
        game_was.accept = true -- the press that opened the app is not a pick
    end
    if not app.open then
        return
    end
    if not phone.is_open() then
        close("phone put away")
        return
    end
    for _, c in BLOCK do
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, false)
    end
    -- The game-menu buttons also reach the phone under our screen. If they open another of
    -- its screens (the camera, say), step aside instead of fighting it.
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    local okst, pst = pcall(N.call, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
    if okst and type(pst) == "number" then
        if app.phone_state == nil and clock() - app.opened_at > 0.3 then
            app.phone_state = pst
            log("phone state under the app: " .. tostring(pst))
        elseif app.phone_state ~= nil and pst ~= app.phone_state then
            close("the phone changed screen (" .. tostring(app.phone_state) .. " -> " .. tostring(pst) .. ")")
            return
        end
    end
    handle_input(dt)
    if app.open then
        render(dt)
    end
end

local last_error: any = nil
vise.on_tick(function(dt: number)
    local ok, err = pcall(tick, dt or 1 / 30)
    if not ok then
        if app.open then
            close("error: " .. tostring(err))
        end
        if err ~= last_error then
            log(tostring(err))
        end
        last_error = err
    end
end)

vise.on_unload(function(reason: string)
    if app.open then
        close("unloading")
    end
    pcall(give_back)
    if reason ~= "shutdown" then
        if app.tile ~= nil then
            pcall(phone.app_remove, app.tile)
        end
        if app.icon ~= nil then
            pcall(vise.gameui.picture_release, app.icon)
        end
    end
end)

if phone == nil then
    log("this VISE has no phone API; the Chaser HQ phone app is off")
else
    log("loaded")
end
