--!strict
-- CHASE RADAR: the chase van's on-board weather radar for the Storm Chaser mod
-- (GTA VI 1.0.2.1, VISE).
--
-- While you drive your chase vehicle (F8), a three-monitor storm station shows
-- on screen (bottom right). Centre: a live, north-up radar centred on you with the storm
-- in National Weather Service colours (green rain, yellow/orange bands, red
-- core, magenta eye wall, a clear eye), rotating spiral bands, a sweep, range
-- rings, your heading arrow and an edge arrow pointing to the storm when it's
-- out of range, plus distance, bearing and zone. Left: a wind gauge and the
-- air pressure (falling as you close in). Right: the storm's track so far
-- against your position, your footage value and live viewers.
--
-- It follows the storm through "storm_chaser:state" (storm_chaser.luau), which
-- also says whether you're in the chase vehicle.
--
-- F7 hides / shows it. Size and on/off in the VISE menu (Insert): "Chase Radar".

local PhoneApp = require("phone_app") -- for its live canvas

local TAG = "storm_radar: "
local N = vise.native.call
local Perf = require("storm_perf") -- frame-time logging (off unless switched on there)
local prof = Perf.new(TAG)
local A = "storm_chaser_assets/"
local Lang = require("storm_lang") -- the mod's language setting (Chaser HQ > SETTINGS)
Lang.init()

local CANVAS_W, CANVAS_H = 128, 128
local MAP_CX, MAP_CY, MAP_R = 64, 64, 62 -- radar circle inside the canvas
local REDRAW_HZ = 12

-- Same zone radii as storm_chaser.luau (used unless the storm broadcasts its own).
local DEFAULT_RADII = { 250, 750, 1400, 2000, 2600 }

-- ---------------------------------------------------------------------------

local warned: { [string]: boolean } = {}
local function warn_once(key: string, msg: string)
    if not warned[key] then
        warned[key] = true
        vise.log(TAG .. msg)
    end
end

local function clamp(v: number, lo: number, hi: number): number
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- Storm state ------------------------------------------------------------------

local storm = {
    active = false, x = 0.0, y = 0.0, dist = 0.0, zone = "", wind = 0.0,
    intensity = 0.0, age = 0.0, lifetime = 480.0, seen = 99.0,
    radii = DEFAULT_RADII, name = "", category = "", in_van = false, hq_open = false,
    footage = 0, viewers = 0, live = false, title = "",
}

vise.events.on("storm_chaser:state", function(s: any)
    if type(s) ~= "table" then
        return
    end
    storm.active = s.active == true
    storm.x = tonumber(s.x) or 0
    storm.y = tonumber(s.y) or 0
    storm.dist = tonumber(s.dist) or 0
    storm.zone = tostring(s.zone or "")
    storm.wind = tonumber(s.wind) or 0
    storm.intensity = tonumber(s.intensity) or 0
    storm.age = tonumber(s.age) or 0
    storm.lifetime = tonumber(s.lifetime) or 480
    storm.name = if type(s.name) == "string" then s.name else ""
    storm.category = if s.category ~= nil then tostring(s.category) else ""
    if type(s.radii) == "table" and #s.radii >= 2 then
        storm.radii = s.radii
    end
    storm.in_van = s.in_chase_vehicle == true
    storm.hq_open = s.hq_open == true
    storm.footage = tonumber(s.footage) or 0
    storm.viewers = tonumber(s.viewers) or 0
    storm.live = s.live == true
    storm.title = if type(s.title) == "string" then s.title else ""
    storm.seen = 0
end)

-- Drawing helpers ----------------------------------------------------------------

-- On VISE 0.9+ the overlay starts a couple of seconds after scripts load, so the
-- canvas may not be available yet: it's retried from the tick until it is.
local canvas = PhoneApp.create_canvas(CANVAS_W, CANVAS_H)
local canvas_retry = 0.0
local function ensure_canvas(dt: number)
    if canvas ~= nil then
        return
    end
    canvas_retry -= dt
    if canvas_retry > 0 then
        return
    end
    canvas_retry = 2
    canvas = PhoneApp.create_canvas(CANVAS_W, CANVAS_H)
    if canvas ~= nil then
        vise.log(TAG .. "radar canvas ready")
    end
end
if canvas == nil then
    warn_once("canvas", "no live canvas yet; retrying once the overlay is up")
end

local function rgba(r: number, g: number, b: number): number
    return bit32.bor(
        math.clamp(math.floor(r), 0, 255),
        bit32.lshift(math.clamp(math.floor(g), 0, 255), 8),
        bit32.lshift(math.clamp(math.floor(b), 0, 255), 16),
        0xFF000000
    )
end

-- National Weather Service-style reflectivity ramp (0..1), blended on the background.
local RAMP = {
    { 0.12, 20, 120, 60 },
    { 0.28, 40, 190, 70 },
    { 0.42, 120, 220, 60 },
    { 0.52, 240, 220, 40 },
    { 0.62, 250, 160, 30 },
    { 0.72, 245, 90, 30 },
    { 0.82, 225, 30, 40 },
    { 0.92, 210, 40, 200 },
    { 1.01, 255, 120, 255 },
}
local BG_R, BG_G, BG_B = 6, 16, 22

local function colour(v: number, bg_r: number, bg_g: number, bg_b: number): (number, number, number)
    if v < 0.12 then
        return bg_r, bg_g, bg_b
    end
    for i = 1, #RAMP - 1 do
        local s0, s1 = RAMP[i], RAMP[i + 1]
        if v < s1[1] then
            local t = (v - s0[1]) / (s1[1] - s0[1])
            return s0[2] + (s1[2] - s0[2]) * t, s0[3] + (s1[3] - s0[3]) * t, s0[4] + (s1[4] - s0[4]) * t
        end
    end
    local last = RAMP[#RAMP]
    return last[2], last[3], last[4]
end

-- Storm reflectivity at a point relative to the storm centre.
local function reflect(rx: number, ry: number, t: number, life: number): number
    local radii = storm.radii
    local eye = radii[1] :: number
    local edge = radii[#radii] :: number
    local d = math.sqrt(rx * rx + ry * ry)
    if d > edge then
        return 0
    end
    local v: number
    if d < eye * 0.35 then
        v = 0.06 -- the clear eye
    elseif d < eye then
        v = 0.06 + (d - eye * 0.35) / (eye * 0.65) * 0.94
    else
        v = 1 - (d - eye) / (edge - eye)
        v = v ^ 0.75
        -- rotating spiral rain bands
        local theta = math.atan2(ry, rx)
        local band = math.sin(2 * theta + d / 230 - t * 0.35)
        v *= 0.62 + 0.38 * band
        -- grainy texture
        local n = math.sin(rx * 0.011 + ry * 0.017) * math.sin(rx * 0.023 - ry * 0.013 + t * 0.2)
        v += n * 0.07
    end
    return clamp(v * life, 0, 1)
end

local sweep_t = 0.0

-- What never changes per 2x2 block (worked out once instead of every redraw): inside
-- the radar circle or not, on a range ring / the cross, and the block's angle for the
-- sweep glow. kind: 0 outside, 1 inside, 2 inside on a ring or the cross.
local BLOCKS = (CANVAS_W // 2) * (CANVAS_H // 2)
local pre = { built = false, ang = buffer.create(BLOCKS * 4), kind = buffer.create(BLOCKS) }
local function build_pre()
    local i = 0
    for cy = 0, CANVAS_H - 1, 2 do
        local dy = MAP_CY - cy - 0.5
        for cx = 0, CANVAS_W - 1, 2 do
            local dx = cx + 0.5 - MAP_CX
            local rr2 = dx * dx + dy * dy
            local k = 0
            if rr2 <= MAP_R * MAP_R then
                k = 1
                local rr = math.sqrt(rr2)
                if (rr % (MAP_R / 3)) < 1.2 or math.abs(dx) < 0.8 or math.abs(dy) < 0.8 then
                    k = 2
                end
                buffer.writef32(pre.ang, i * 4, math.atan2(dx, dy) % (math.pi * 2))
            end
            buffer.writeu8(pre.kind, i, k)
            i += 1
        end
    end
    pre.built = true
end

local function render(px: number, py: number, fx: number, fy: number, range_m: number)
    if canvas == nil or not canvas:is_valid() then
        return
    end
    local buf = canvas.pixels
    local t = sweep_t
    local sweep = (t * 1.6) % (math.pi * 2)
    local life = 1.0
    if storm.active then
        local left = storm.lifetime - storm.age
        if left < 60 then
            life = clamp(left / 60, 0.15, 1)
        end
    end
    local scale = range_m / MAP_R
    local outside = rgba(10, 12, 20)
    if not pre.built then
        build_pre()
    end
    local kinds, angs = pre.kind, pre.ang
    local two_pi = math.pi * 2
    local bi = -1
    -- 2x2 blocks keep the loop inside the script's per-tick budget.
    for cy = 0, CANVAS_H - 1, 2 do
        local row = cy * CANVAS_W
        local dy = MAP_CY - cy - 0.5
        for cx = 0, CANVAS_W - 1, 2 do
            bi += 1
            local dx = cx + 0.5 - MAP_CX
            local kind = buffer.readu8(kinds, bi)
            local packed: number
            if kind == 0 then
                packed = outside
            else
                local r, g, b = BG_R, BG_G, BG_B
                -- sweep glow trailing the line
                local behind = (sweep - buffer.readf32(angs, bi * 4)) % two_pi
                if behind < 0.9 then
                    local k = 1 - behind / 0.9
                    g += 46 * k
                    b += 26 * k
                    r += 8 * k
                end
                -- range rings and cross
                if kind == 2 then
                    r += 22; g += 40; b += 36
                end
                if storm.active then
                    local wx = px + dx * scale - storm.x
                    local wy = py + dy * scale - storm.y
                    local v = reflect(wx, wy, t, life)
                    if v >= 0.12 then
                        local sr, sg, sb = colour(v, r, g, b)
                        local glow = if behind < 0.9 then 1 + 0.25 * (1 - behind / 0.9) else 1
                        r, g, b = sr * glow, sg * glow, sb * glow
                    end
                end
                packed = rgba(r, g, b)
            end
            buffer.writeu32(buf, (row + cx) * 4, packed)
            buffer.writeu32(buf, (row + cx + 1) * 4, packed)
        end
        buffer.copy(buf, (row + CANVAS_W) * 4, buf, row * 4, CANVAS_W * 4)
    end

    -- sweep line
    for i = 2, MAP_R - 1 do
        local x = MAP_CX + math.sin(sweep) * i
        local y = MAP_CY - math.cos(sweep) * i
        canvas:fill_rect(x, y, 1, 1, 160, 255, 200, 255)
    end

    -- storm centre / edge pointer
    if storm.active then
        local sx = (storm.x - px) / scale
        local sy = (storm.y - py) / scale
        local sd = math.sqrt(sx * sx + sy * sy)
        if sd <= MAP_R - 4 then
            canvas:fill_rect(MAP_CX + sx - 3, MAP_CY - sy - 0.5, 7, 1, 255, 255, 255, 255)
            canvas:fill_rect(MAP_CX + sx - 0.5, MAP_CY - sy - 3, 1, 7, 255, 255, 255, 255)
        elseif sd > 0 then
            local ux, uy = sx / sd, sy / sd
            for k = 0, 5 do
                local w = 5 - k
                local ex = MAP_CX + ux * (MAP_R - 2 - k)
                local ey = MAP_CY - uy * (MAP_R - 2 - k)
                canvas:fill_rect(ex - w / 2, ey - w / 2, w, w, 255, 90, 200, 255)
            end
        end
    end

    -- player arrow (heading)
    for k = 0, 6 do
        local w = if k < 2 then 1 else math.max(1, (k - 1))
        local ax = MAP_CX + fx * (4 - k)
        local ay = MAP_CY - fy * (4 - k)
        canvas:fill_rect(ax - w / 2, ay - w / 2, w, w, 255, 255, 255, 255)
    end
    canvas:present()
end

-- Overlay text -------------------------------------------------------------------

local fonts: { [string]: number } = {}
local fonts_px = 0
-- Fonts in layout units (the station is laid out 980 x 540 and scaled).
local function load_fonts(scale: number)
    local px = math.floor(scale * 100 + 0.5)
    if px == fonts_px then
        return
    end
    fonts_px = px
    local lf = (vise.ui :: any).load_font
    if type(lf) ~= "function" then
        return
    end
    local specs = {
        head = { "BarlowCondensed-Bold.ttf", 22 },
        big = { "BarlowCondensed-Black.ttf", 40 },
        huge = { "BarlowCondensed-Black.ttf", 56 },
        tag = { "BarlowCondensed-Bold.ttf", 20 },
        body = { "Barlow-SemiBold.ttf", 17 },
        num = { "BarlowCondensed-Black.ttf", 28 },
    }
    for key, spec in pairs(specs) do
        local ok, id = pcall(lf, A .. spec[1], clamp(math.floor(spec[2] * scale + 0.5), 8, 128))
        if ok and type(id) == "number" then
            fonts[key] = id
        end
    end
end

local function T(x: number, y: number, text: string, font: string, r: number, g: number, b: number, a: number?)
    text = Lang.fold(text) -- the Barlow fonts are loaded with Latin-1 only
    local id = fonts[font]
    if id ~= nil then
        pcall(vise.ui.draw_text, x, y, text, r, g, b, a or 1, id)
    else
        vise.ui.draw_text(x, y, text, r, g, b, a or 1)
    end
end

local function W(text: string, font: string): number
    local ok, w = pcall(vise.ui.measure_text, Lang.fold(text), fonts[font])
    if ok and type(w) == "number" and w > 0 then
        return w
    end
    return #text * 7
end

local function bearing(dx: number, dy: number): string
    local deg = math.deg(math.atan2(dx, dy)) % 360
    local names = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
    return Lang.t(names[math.floor((deg + 22.5) / 45) % 8 + 1])
end

local function zone_colour(z: string): (number, number, number)
    if z == "EYE WALL" then return 1.0, 0.35, 0.95 end
    if z == "CORE" then return 1.0, 0.30, 0.30 end
    if z == "RAIN BANDS" then return 1.0, 0.70, 0.20 end
    if z == "OUTER BANDS" then return 0.40, 0.90, 0.45 end
    return 0.70, 0.80, 0.85
end

-- Van radar state ---------------------------------------------------------------------

local function load_num(key: string, fallback: number): number
    local v = vise.storage.get(key)
    return if type(v) == "number" then v else fallback
end
local enabled = vise.storage.get("van_radar_on") ~= false
local size = load_num("van_station_size", 0.34) -- height as a part of the screen's
local hidden = false -- F7
local open = false
local redraw_t = 0.0
local phone_hold = 0.0 -- seconds left hiding the station after the phone was last seen
local hud_frames = 0 -- HUD frames since the last script tick (the tick stops while paused)
local player = { x = 0.0, y = 0.0, fx = 0.0, fy = 1.0, range = 3000.0 }

-- Storm track (centre positions) and the pressure trend.
local track_pts: { { x: number, y: number } } = {}
local track_t = 0.0
local track_name = ""
local trend_t = 0.0
local trend_dist = 0.0
local trend = 0 -- -1 falling pressure (closing in), 1 rising

local function save_settings()
    vise.storage.set("van_radar_on", enabled)
    vise.storage.set("van_station_size", size)
end

-- Tick ---------------------------------------------------------------------------------

if not vise.native.available() then
    vise.log(TAG .. "natives unavailable here; nothing to do")
    return
end
vise.log(TAG .. "loaded")

local function tick(dt: number)
    dt = clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    ensure_canvas(dt)
    storm.seen += dt
    if storm.seen > 3 then
        storm.active = false
        storm.in_van = false
    end
    if vise.input.just_pressed("F7") then
        hidden = not hidden
    end
    if storm.active then
        if storm.name ~= track_name then
            track_name = storm.name
            table.clear(track_pts)
            track_t = 0
        end
        track_t -= dt
        if track_t <= 0 then
            track_t = 3
            table.insert(track_pts, { x = storm.x, y = storm.y })
            if #track_pts > 80 then
                table.remove(track_pts, 1)
            end
        end
        trend_t -= dt
        if trend_t <= 0 then
            trend_t = 4
            local diff = storm.dist - trend_dist
            trend = if math.abs(diff) < 8 then 0 elseif diff < 0 then -1 else 1
            trend_dist = storm.dist
        end
    elseif #track_pts > 0 then
        table.clear(track_pts)
        track_name = ""
    end
    -- Hidden while the phone is out (or the game is paused / on the map: see the HUD).
    -- Three signals, any one counts: the phone state, the phone model in either hand,
    -- and Chaser HQ being open. Then hold for half a second so a one-frame blip
    -- (the state reads -1 for a moment while the phone animates in a car) can't flash it back.
    local phone_now = storm.hq_open
    local okp0, ped0 = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if okp0 and vise.native.handle_valid(ped0) then
        local oks, st = pcall(N, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped0)
        if oks and type(st) == "number" and st >= 0 then
            phone_now = true
        end
        if not phone_now then
            local okm, pm = pcall(N, "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped0)
            if okm and type(pm) == "number" and pm ~= 0 then
                for _, hand in ipairs({ "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }) do
                    local oke, e = pcall(N, hand, "h->h", ped0)
                    if oke and vise.native.handle_valid(e) then
                        local okem, em = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u32", e)
                        if okem and em == pm then
                            phone_now = true
                            break
                        end
                    end
                end
            end
        end
    end
    if phone_now then
        phone_hold = 0.5
    else
        phone_hold = math.max(0, phone_hold - dt)
    end
    local phone_out = phone_hold > 0
    local okpm, paused = false, false -- no pause-menu native on this build; the HUD's tick check covers it
    hud_frames = 0
    local want_open = enabled and storm.in_van and not hidden and not phone_out and not (okpm and paused == true)
    if want_open and not open then
        redraw_t = 0
    end
    open = want_open
    Perf.mark(prof, "phone_check")
    if not open then
        return
    end

    sweep_t += dt
    local okp, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if okp and vise.native.handle_valid(ped) then
        local okc, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if okc and type(x) == "number" then
            player.x, player.y = x, y
        end
        local okf, fx, fy = pcall(N, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
        if okf and type(fx) == "number" then
            local l = math.sqrt(fx * fx + fy * fy)
            if l > 0.01 then
                player.fx, player.fy = fx / l, fy / l
            end
        end
    end

    -- Zoom: wide when far, tighter as you close in.
    local want = 3000
    if storm.active then
        want = clamp(storm.dist * 1.35 + 400, 900, 3600)
    end
    player.range += (want - player.range) * math.min(1, dt * 1.5)

    Perf.mark(prof, "player")
    redraw_t -= dt
    if redraw_t <= 0 then
        redraw_t = 1 / REDRAW_HZ
        render(player.x, player.y, player.fx, player.fy, player.range)
        Perf.mark(prof, "render")
    end
end

vise.on_tick(function(dt: number)
    Perf.start(prof)
    tick(dt)
    Perf.finish(prof)
end)

-- Station HUD ---------------------------------------------------------------------------
-- Layout units: 980 x 540 (left monitor, big centre monitor, right monitor on a bar).

local CENTRAL_HPA = { TS = 1000, ["1"] = 985, ["2"] = 970, ["3"] = 955, ["4"] = 940, ["5"] = 920, EF2 = 965, EF4 = 935 }

vise.ui.on_hud(function()
    hud_frames += 1
    if hud_frames > 8 then
        return -- paused / pause map: scripts aren't ticking
    end
    if not open or canvas == nil or not canvas:is_valid() then
        return
    end
    local vw, vh = vise.ui.viewport_size()
    if vw <= 0 or vh <= 0 then
        vw, vh = 1920, 1080
    end
    local sc = vh * size / 540
    local ox = vw - 980 * sc - vw * 0.02
    local oy = vh - 540 * sc - vh * 0.035
    load_fonts(sc)
    local function X(u: number): number return ox + u * sc end
    local function Y(u: number): number return oy + u * sc end
    local function box(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, round: number?)
        vise.ui.draw_rect(X(x), Y(y), w * sc, h * sc, r, g, b, a, (round or 0) * sc)
    end
    local function text(x: number, y: number, t: string, font: string, r: number, g: number, b: number, a: number?)
        T(X(x), Y(y), t, font, r, g, b, a)
    end
    local function tw(t: string, font: string): number
        return W(t, font) / sc
    end
    local function line(x1: number, y1: number, x2: number, y2: number, r: number, g: number, b: number, a: number, th: number)
        pcall(vise.ui.draw_line, X(x1), Y(y1), X(x2), Y(y2), r, g, b, a, th * sc)
    end
    local function monitor(x0: number, y0: number, x1: number, y1: number)
        box(x0 + 4, y0 + 6, x1 - x0, y1 - y0, 0, 0, 0, 0.45, 10)                  -- shadow
        box((x0 + x1) / 2 - 14, y1, 28, 520 - y1, 0.15, 0.15, 0.17, 1)             -- stand
        box(x0, y0, x1 - x0, y1 - y0, 0.12, 0.12, 0.14, 0.98, 10)                  -- bezel
        box(x0 + 12, y0 + 12, x1 - x0 - 24, y1 - y0 - 24, 0.047, 0.059, 0.086, 1)  -- screen
    end
    local MINT = { 0.75, 1.0, 0.85 }
    local DIM = { 0.59, 0.63, 0.69 }

    box(0, 520, 980, 20, 0.18, 0.18, 0.20, 1, 3) -- mounting bar
    monitor(10, 150, 270, 460)
    monitor(290, 0, 690, 460)
    monitor(710, 150, 970, 460)

    -- Centre: radar --------------------------------------------------------------
    local t = Lang.t
    local title = if storm.active then Lang.upper(if storm.title ~= "" then Lang.title(storm.title) else t("STORM")) else t("NO ACTIVE STORMS")
    if storm.active and storm.category ~= "" and storm.category ~= "TS" then
        title ..= if string.sub(storm.category, 1, 2) == "EF" then "  " .. storm.category else "  " .. t("CAT %s", storm.category)
    end
    text(314, 18, t("DOPPLER") .. "  -  " .. title, "head", MINT[1], MINT[2], MINT[3])
    canvas:draw(X(325), Y(52), 330 * sc, 330 * sc)
    text(632, 56, t("N"), "tag", MINT[1], MINT[2], MINT[3], 0.9)
    text(330, 356, string.format("%.1f km", player.range / 1000), "tag", 0.55, 0.8, 0.7, 0.9)
    if storm.active then
        local d = storm.dist
        local dist_text = if d >= 1000 then string.format("%.1f KM", d / 1000) else string.format("%d M", math.floor(d))
        text(314, 390, dist_text, "big", 1, 1, 1)
        local brg = bearing(storm.x - player.x, storm.y - player.y)
        text(314 + tw(dist_text, "big") + 12, 398, brg, "num", 1, 1, 1)
        local zname = t(if storm.zone ~= "" and storm.zone ~= "CLEAR" then storm.zone else "APPROACHING")
        local zr, zg, zb = zone_colour(storm.zone)
        -- A long (translated) zone name drops to the smaller font rather than overlap.
        local room = 666 - (314 + tw(dist_text, "big") + 12 + tw(brg, "num") + 14)
        local zf = if tw(zname, "num") > room then "tag" else "num"
        text(666 - tw(zname, zf), if zf == "num" then 398 else 403, zname, zf, zr, zg, zb)
    else
        text(314, 398, t("Skies are clear for now"), "body", DIM[1], DIM[2], DIM[3])
    end

    -- Left: wind and pressure --------------------------------------------------------
    text(34, 168, t("WIND"), "tag", DIM[1], DIM[2], DIM[3])
    local cx, cy, r = 140, 300, 86
    local wind = if storm.active then storm.wind else 2
    local frac = clamp(wind / 45, 0, 1)
    local zr, zg, zb = zone_colour(storm.zone)
    local steps = 36
    for i = 0, steps - 1 do
        local a0 = math.rad(150 + 240 * i / steps)
        local a1 = math.rad(150 + 240 * (i + 1) / steps)
        local on = (i + 1) / steps <= frac + 0.001
        local rr2, gg, bb = 0.24, 0.25, 0.29
        if on then rr2, gg, bb = zr, zg, zb end
        line(cx + math.cos(a0) * r, cy + math.sin(a0) * r, cx + math.cos(a1) * r, cy + math.sin(a1) * r, rr2, gg, bb, 1, 13)
    end
    local wt = tostring(math.floor(wind + 0.5))
    text(cx - tw(wt, "huge") / 2 - 8, cy - 36, wt, "huge", 1, 1, 1)
    text(cx + tw(wt, "huge") / 2 - 4, cy - 2, "m/s", "body", DIM[1], DIM[2], DIM[3])
    local hpa = 1012
    if storm.active then
        local central = CENTRAL_HPA[storm.category] or 970
        local edge = (storm.radii[#storm.radii] :: number)
        local close = clamp(1 - storm.dist / edge, 0, 1)
        hpa = math.floor(1012 - (1012 - central) * close ^ 1.5 + 0.5)
    end
    text(32, 384, t("PRESSURE %s hPa", tostring(hpa)), "tag", 1, 1, 1)
    local tr = t(if not storm.active then "steady" elseif trend < 0 then "falling" elseif trend > 0 then "rising" else "steady")
    text(32, 412, tr, "body", if trend < 0 and storm.active then 1 else DIM[1], if trend < 0 and storm.active then 0.67 else DIM[2], if trend < 0 and storm.active then 0.27 else DIM[3])

    -- Right: storm track, footage and viewers -------------------------------------------
    text(734, 168, t("STORM TRACK"), "tag", DIM[1], DIM[2], DIM[3])
    local ax0, ay0, ax1, ay1 = 740, 200, 940, 350
    if storm.active and #track_pts >= 1 then
        local minx, maxx, miny, maxy = player.x, player.x, player.y, player.y
        for _, p in ipairs(track_pts) do
            minx, maxx = math.min(minx, p.x), math.max(maxx, p.x)
            miny, maxy = math.min(miny, p.y), math.max(maxy, p.y)
        end
        minx, maxx = math.min(minx, storm.x), math.max(maxx, storm.x)
        miny, maxy = math.min(miny, storm.y), math.max(maxy, storm.y)
        local span = math.max(maxx - minx, maxy - miny, 400) * 1.15
        local mx, my = (minx + maxx) / 2, (miny + maxy) / 2
        local k = math.min(ax1 - ax0, ay1 - ay0) / span
        local acx, acy = (ax0 + ax1) / 2, (ay0 + ay1) / 2
        local function px(wx: number): number return acx + (wx - mx) * k end
        local function py(wy: number): number return acy - (wy - my) * k end
        local prev: { x: number, y: number }? = nil
        for _, p in ipairs(track_pts) do
            if prev ~= nil then
                line(px(prev.x), py(prev.y), px(p.x), py(p.y), 1, 0.35, 0.59, 1, 4)
            end
            prev = p
        end
        local lx, ly = px(storm.x), py(storm.y)
        if prev ~= nil then
            line(px(prev.x), py(prev.y), lx, ly, 1, 0.35, 0.59, 1, 4)
        end
        box(lx - 7, ly - 7, 14, 14, 1, 0.35, 0.59, 1, 7)                        -- storm now
        box(px(player.x) - 6, py(player.y) - 6, 12, 12, 1, 1, 1, 1, 6)           -- you
    else
        text(740, 260, t("No storm to track"), "body", DIM[1], DIM[2], DIM[3])
    end
    text(734, 368, t("FOOTAGE") .. "  " .. string.format("$%d", math.floor(storm.footage)), "num", 1, 0.82, 0.35)
    if storm.live then
        box(736, 412, 10, 10, 1, 0.35, 0.59, 0.6 + 0.4 * math.abs(math.sin(sweep_t * 3)), 5)
        local v = storm.viewers
        local vt = if v >= 1000 then string.format("%.1fK", v / 1000) else tostring(math.floor(v))
        text(752, 404, t("LIVE") .. "  " .. vt, "tag", 1, 0.35, 0.59)
    else
        text(736, 404, t("OFFLINE"), "tag", DIM[1], DIM[2], DIM[3])
    end
end)

vise.ui.on_menu(function()
    local t = Lang.t
    -- "###" keeps the window's ImGui id (and place) the same in every language.
    vise.ui.window(t("Chase Radar") .. "###storm_radar", function()
        vise.ui.text(t("The storm station in your chase vehicle (F8)."))
        local on, ch = vise.ui.checkbox(t("Show it while driving the chase vehicle"), enabled)
        if ch then
            enabled = on
            save_settings()
        end
        local sz, ch2 = vise.ui.slider_float(t("Size"), size, 0.2, 0.55)
        if ch2 then
            size = sz
            save_settings()
        end
        vise.ui.text(t("F7 hides / shows it while driving."))
    end, { x = 780, y = 360, w = 380, auto_resize = true })
end)

vise.on_unload(function(reason: string)
    if canvas ~= nil then
        pcall(function()
            (canvas :: any):destroy()
        end)
    end

end)
