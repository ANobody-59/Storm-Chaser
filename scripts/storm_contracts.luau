--!strict
-- storm_contracts.luau: Weazel News contracts and chaser rank for the Storm Chaser mod
-- (GTA VI 1.0.2.1, VISE 0.9.1).
--
-- Weazel News offers up to 3 short jobs at a time ("film a tornado within 300 m",
-- "reach 15K viewers", ...). You take one at a time from the Chaser HQ phone app
-- (CONTRACTS page, storm_phone.luau). Finishing one pays cash into your wallet and
-- reputation; reputation raises your chaser rank (Rookie .. Legend). A higher rank gets
-- harder, better-paying jobs and a small viewer bonus on your Snapmatic stream.
--
-- Rules:
--   * Offers are replaced when a storm ends and when a new in-game day starts.
--   * An accepted contract carries over to the next storm: it has 2 storms to be done
--     (3 for tornado and Cat 4+ jobs, which need the right storm). Each storm that ends
--     uses one up; at 0 it expires (no penalty). "Nonstop" progress resets per storm.
--   * Abandon from the phone: no penalty, the job is gone.
--
-- Progress only reads "storm_chaser:state" (storm_chaser.luau): active, dist, intensity,
-- tornado, category, viewers, live, filming, in_chase_vehicle, wind, tornado_name.
--
-- Interface (VISE event bus):
--   listens "storm_contracts:cmd"   { cmd = "accept", i = n } | { cmd = "abandon" } | { cmd = "status" }
--   emits   "storm_contracts:state" { tier, rank, rep, next_rep, next_rank, bonus, done,
--                                     offers = { { short, long, pay, rep } }, active = {...} | nil }
--   emits   "storm_chaser:cmd"      { cmd = "contract_bonus", value } (viewer bonus)
--                                   { cmd = "contract_toast", title, body } (HUD notice)
-- Natives only in the tick; every native is pcall'd.

local Lang = require("storm_lang")
Lang.init()
local t = Lang.t

local TAG = "storm_contracts: "
local N = vise.native
local WALLET = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY (same as storm_chaser.luau)

-- Rank tiers: reputation needed, pay multiplier, how much harder the jobs are, viewer bonus.
local RANKS = {
    { name = "Rookie", rep = 0, pay = 1.0, hard = 1, bonus = 0.0 },
    { name = "Spotter", rep = 150, pay = 1.3, hard = 2, bonus = 0.05 },
    { name = "Chaser", rep = 400, pay = 1.6, hard = 3, bonus = 0.10 },
    { name = "Storm Veteran", rep = 900, pay = 2.0, hard = 4, bonus = 0.15 },
    { name = "Legend", rep = 1800, pay = 2.5, hard = 5, bonus = 0.25 },
}

-- Contract kinds. target[h] / aux[h]: by difficulty step (rank). pay/rep at Rookie.
-- need: "tornado" | "hurricane" | nil (which storms it can be done in).
type Kind = { id: string, weight: number, pay: number, rep: number, storms: number,
    target: { number }, aux: { number }?, need: string?, nonstop: boolean? }
local KINDS: { Kind } = {
    { id = "tornado_close", weight = 2, pay = 6000, rep = 45, storms = 3, need = "tornado",
        target = { 5, 5, 6, 7, 8 }, aux = { 300, 250, 200, 150, 120 } },
    { id = "eye_live", weight = 3, pay = 5000, rep = 35, storms = 2, target = { 45, 60, 75, 90, 120 } },
    { id = "viewers", weight = 3, pay = 4000, rep = 30, storms = 2, target = { 8000, 15000, 30000, 50000, 80000 } },
    { id = "big_storm", weight = 2, pay = 7000, rep = 50, storms = 3, need = "hurricane", target = { 20, 30, 40, 50, 60 } },
    { id = "chase_truck", weight = 3, pay = 3500, rep = 25, storms = 2, target = { 60, 75, 90, 105, 120 } },
    { id = "wind_hold", weight = 3, pay = 4500, rep = 35, storms = 2, nonstop = true,
        target = { 30, 40, 50, 60, 75 }, aux = { 16, 19, 22, 25, 28 } },
}
local KIND_BY_ID: { [string]: Kind } = {}
for _, k in KINDS do
    KIND_BY_ID[k.id] = k
end

-- A contract (an offer, or the active one). Saved as is.
type Contract = { kind: string, target: number, aux: number, pay: number, rep: number,
    storms: number, prog: number }

local function log(s: string)
    vise.log(TAG .. s)
end
local function clock(): number
    return vise.time.clock()
end

-- ---- saving: one key per frame, at most every few seconds -----------------------------------
local save = { pending = {} :: { [string]: any }, next_at = 0.0, dirty = false }
local function load(key: string, fallback: any): any
    local ok, v = pcall(vise.storage.get, key)
    if not ok or v == nil then
        return fallback
    end
    return v
end

local function valid_contract(c: any): boolean
    return type(c) == "table" and type(c.kind) == "string" and KIND_BY_ID[c.kind] ~= nil
        and type(c.target) == "number" and type(c.pay) == "number" and type(c.rep) == "number"
end
local function read_contract(c: any): Contract?
    if not valid_contract(c) then
        return nil
    end
    return { kind = c.kind, target = c.target, aux = tonumber(c.aux) or 0, pay = math.floor(c.pay), rep = math.floor(c.rep),
        storms = math.max(1, math.floor(tonumber(c.storms) or 2)), prog = math.max(0, tonumber(c.prog) or 0) }
end

local S = {
    rep = math.max(0, math.floor(tonumber(load("rep", 0)) or 0)),
    done = math.max(0, math.floor(tonumber(load("done", 0)) or 0)),
    pending_pay = math.max(0, math.floor(tonumber(load("pending_pay", 0)) or 0)),
    active = read_contract(load("active", false)),
    offers = {} :: { Contract },
}
do
    local raw = load("offers", nil)
    if type(raw) == "table" then
        for _, c in raw do
            local r = read_contract(c)
            if r ~= nil and #S.offers < 3 then
                table.insert(S.offers, r)
            end
        end
    end
end

local function mark(key: string)
    if key == "rep" then save.pending.rep = S.rep
    elseif key == "done" then save.pending.done = S.done
    elseif key == "pending_pay" then save.pending.pending_pay = S.pending_pay
    elseif key == "active" then save.pending.active = if S.active ~= nil then S.active else false
    elseif key == "offers" then save.pending.offers = S.offers
    end
end
local function save_step(force: boolean)
    if not force and clock() < save.next_at then
        return
    end
    local key, value = next(save.pending)
    if key == nil then
        return
    end
    save.pending[key] = nil
    pcall(vise.storage.set, key, value)
    if next(save.pending) == nil then
        save.next_at = clock() + 5 -- the next batch waits a little
    end
end

-- ---- rank ----------------------------------------------------------------------------------
local function tier(): number
    local n = 1
    for i, r in RANKS do
        if S.rep >= r.rep then
            n = i
        end
    end
    return n
end

-- ---- offers ----------------------------------------------------------------------------------
local st: any = { active = false }
local st_at = -100.0
-- Career mode (storm_chaser.luau, Chaser HQ > SETTINGS): contracts only count while it's on.
local function career_on(): boolean
    return st.career == true
end

local function allowed(k: Kind): boolean
    local mode = tostring(st.tornado_name or "SOMETIMES")
    if k.need == "tornado" then
        return mode ~= "OFF"
    elseif k.need == "hurricane" then
        return mode ~= "ONLY"
    end
    return true
end

local function make_offer(k: Kind): Contract
    local r = RANKS[tier()]
    local h = r.hard
    local pay = k.pay * r.pay * (0.9 + math.random() * 0.25)
    local aux = if k.aux ~= nil then k.aux[h] else 0
    return { kind = k.id, target = k.target[h], aux = aux, pay = math.floor(pay / 50 + 0.5) * 50,
        rep = math.floor(k.rep * (1 + (h - 1) * 0.15) + 0.5), storms = k.storms, prog = 0 }
end

local function new_offers()
    table.clear(S.offers)
    local pool: { Kind } = {}
    for _, k in KINDS do
        if allowed(k) and not (S.active ~= nil and S.active.kind == k.id) then
            table.insert(pool, k)
        end
    end
    while #S.offers < 3 and #pool > 0 do
        local total = 0
        for _, k in pool do
            total += k.weight
        end
        local roll = math.random() * total
        local pick = #pool
        for i, k in pool do
            roll -= k.weight
            if roll <= 0 then
                pick = i
                break
            end
        end
        table.insert(S.offers, make_offer(pool[pick]))
        table.remove(pool, pick)
    end
    mark("offers")
end
if #S.offers == 0 then
    new_offers()
end

-- ---- text ------------------------------------------------------------------------------------
local function money(n: number): string
    local s = tostring(math.floor(n))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then
        out = out:sub(2)
    end
    return "$" .. out
end
local function count(n: number): string
    if n >= 1000 then
        local k = n / 1000
        return if k == math.floor(k) then string.format("%dK", k) else string.format("%.1fK", k)
    end
    return tostring(math.floor(n))
end

local function short_text(c: Contract): string
    local k = c.kind
    if k == "tornado_close" then return t("Tornado within %d m", c.aux) end
    if k == "eye_live" then return t("Live %d s in the eye", c.target) end
    if k == "viewers" then return t("Reach %s viewers", count(c.target)) end
    if k == "big_storm" then return t("Cat 4+ up close, %d s", c.target) end
    if k == "chase_truck" then return t("Chase vehicle, %d s", c.target) end
    return t("%d s in %d+ m/s wind", c.target, c.aux)
end
local function long_text(c: Contract): string
    local k = c.kind
    if k == "tornado_close" then return t("Film a tornado from within %d m", c.aux) end
    if k == "eye_live" then return t("Stream %d s live in the eye wall or funnel", c.target) end
    if k == "viewers" then return t("Have %s viewers watching live", count(c.target)) end
    if k == "big_storm" then return t("Film a Cat 4 or 5 from the core, %d s", c.target) end
    if k == "chase_truck" then return t("Film %d s from a chase vehicle in the core", c.target) end
    return t("Film %d s nonstop in %d+ m/s wind", c.target, c.aux)
end
local function progress_text(c: Contract): string
    local p = if c.kind == "viewers" then t("best %s / %s", count(c.prog), count(c.target))
        else string.format("%d / %d s", math.floor(c.prog), math.floor(c.target))
    local left = if c.storms <= 1 then t("last storm") else t("%d storms left", c.storms)
    return p .. "  -  " .. left
end

-- ---- events out -------------------------------------------------------------------------------
local function toast(title: string, body: string)
    pcall(vise.events.emit, "storm_chaser:cmd", { cmd = "contract_toast", title = title, body = body })
end
local bc = { next_at = 0.0, bonus_at = 0.0 }
local function broadcast()
    local n = tier()
    local r = RANKS[n]
    local nxt = RANKS[n + 1]
    local offers = {}
    for i, c in S.offers do
        offers[i] = { short = short_text(c), long = long_text(c), pay = c.pay, rep = c.rep }
    end
    local active: any = nil
    local a = S.active
    if a ~= nil then
        active = { short = short_text(a), long = long_text(a), pay = a.pay, rep = a.rep,
            progress = progress_text(a), frac = math.clamp(a.prog / math.max(a.target, 1), 0, 1) }
    end
    pcall(vise.events.emit, "storm_contracts:state", {
        tier = n, rank = t(r.name), rep = S.rep, done = S.done, bonus = r.bonus,
        next_rep = if nxt ~= nil then nxt.rep else nil,
        next_rank = if nxt ~= nil then t(nxt.name) else nil,
        offers = offers, active = active, career = career_on(),
    })
    bc.next_at = clock() + 0.5
end
local function send_bonus()
    pcall(vise.events.emit, "storm_chaser:cmd", { cmd = "contract_bonus", value = if career_on() then RANKS[tier()].bonus else 0 })
    bc.bonus_at = clock() + 15 -- again now and then, in case storm_chaser.luau reloaded
end

-- ---- commands in (handlers only set flags; the tick acts) ------------------------------------
local want = { accept = 0, abandon = false, status = false }
vise.events.on("storm_contracts:cmd", function(p: any)
    if type(p) ~= "table" then
        return
    end
    if p.cmd == "accept" then
        want.accept = math.floor(tonumber(p.i) or 0)
    elseif p.cmd == "abandon" then
        want.abandon = true
    elseif p.cmd == "status" then
        want.status = true
    end
end)
vise.events.on("storm_chaser:state", function(p: any)
    if type(p) == "table" then
        st = p
        st_at = clock()
    end
end)

-- ---- progress --------------------------------------------------------------------------------
-- Seconds this tick counts toward the active contract (0 = condition not met).
local function meets(c: Contract): boolean
    local filming = st.filming == true
    local dist = tonumber(st.dist) or math.huge
    local inten = tonumber(st.intensity) or 0
    local k = c.kind
    if k == "tornado_close" then
        return filming and st.tornado == true and dist <= c.aux
    elseif k == "eye_live" then
        return filming and st.live == true and (st.zone == "EYE WALL" or inten >= 0.99)
    elseif k == "big_storm" then
        local cat = tostring(st.category or "")
        return filming and (cat == "4" or cat == "5") and inten > 0
    elseif k == "chase_truck" then
        return filming and st.in_chase_vehicle == true and inten > 0
    elseif k == "wind_hold" then
        return filming and (tonumber(st.wind) or 0) >= c.aux
    end
    return false
end

local run = { was_active = false, hour = -1, hour_at = 0.0, pay_at = 0.0, note_t = 0.0, career = false }

local function complete(c: Contract)
    local before = tier()
    S.pending_pay += c.pay
    S.rep += c.rep
    S.done += 1
    S.active = nil
    mark("rep"); mark("done"); mark("pending_pay"); mark("active")
    log(string.format("contract done: %s, paid %d, +%d rep", c.kind, c.pay, c.rep))
    toast(t("CONTRACT DONE"), t("%s  +%d rep", money(c.pay), c.rep))
    local after = tier()
    if after > before then
        toast(t("RANK UP: %s", t(RANKS[after].name)), t("Better contracts and more viewers"))
        send_bonus()
    end
end

local function step_active(dt: number)
    local c = S.active
    if c == nil or st.active ~= true or clock() - st_at > 1.5 or not career_on() then
        return
    end
    if c.kind == "viewers" then
        if st.live == true then
            local v = tonumber(st.viewers) or 0
            if v > c.prog then
                c.prog = v
                run.note_t += 1
            end
        end
    elseif meets(c) then
        c.prog += dt
        run.note_t += dt
    elseif KIND_BY_ID[c.kind].nonstop == true and c.prog > 0 then
        c.prog = 0 -- broke the streak
        mark("active")
    end
    if run.note_t >= 10 then
        run.note_t = 0
        mark("active") -- progress is saved now and then, not every frame
    end
    if c.prog >= c.target then
        complete(c)
    end
end

local function storm_ended()
    local c = S.active
    if c ~= nil then
        c.storms -= 1
        if KIND_BY_ID[c.kind].nonstop == true then
            c.prog = 0
        end
        if c.storms <= 0 then
            toast(t("CONTRACT EXPIRED"), short_text(c))
            S.active = nil
        end
        mark("active")
    end
    new_offers()
    if #S.offers > 0 then
        toast(t("NEW CONTRACTS"), t("Weazel News: %d new jobs in Chaser HQ", #S.offers))
    end
end

-- ---- the tick ---------------------------------------------------------------------------------
local function tick(dt: number)
    if want.status then
        want.status = false
        bc.next_at = 0
    end
    if want.accept > 0 then
        local i = want.accept
        want.accept = 0
        local c = S.offers[i]
        if not career_on() then
            toast(t("CAREER MODE IS OFF"), t("Turn it on in Chaser HQ > SETTINGS"))
        elseif S.active ~= nil and c ~= nil then
            toast(t("ONE CONTRACT AT A TIME"), t("Finish or abandon the one you have"))
        elseif c ~= nil then
            table.remove(S.offers, i)
            c.prog = 0
            S.active = c
            mark("active"); mark("offers")
            toast(t("CONTRACT ACCEPTED"), short_text(c))
        end
        bc.next_at = 0
    end
    if want.abandon then
        want.abandon = false
        if S.active ~= nil then
            toast(t("CONTRACT ABANDONED"), short_text(S.active))
            S.active = nil
            mark("active")
        end
        bc.next_at = 0
    end

    -- Storm ended: offers renewed, the active contract uses up a storm.
    local active_now = st.active == true and clock() - st_at < 3
    if run.was_active and not active_now and clock() - st_at < 3 and career_on() then
        storm_ended()
        bc.next_at = 0
    end
    if clock() - st_at < 3 then
        run.was_active = active_now
    end

    step_active(dt)

    if N.available() then
        -- A new in-game day (the clock's hour wrapped round): fresh offers, when no storm runs.
        if clock() >= run.hour_at then
            run.hour_at = clock() + 5
            local ok, h = pcall(N.call, "CLOCK::GET_CLOCK_HOURS", "->i32")
            if ok and type(h) == "number" then
                if run.hour >= 0 and h < run.hour and not active_now then
                    new_offers()
                    toast(t("NEW CONTRACTS"), t("Weazel News: %d new jobs in Chaser HQ", #S.offers))
                    bc.next_at = 0
                end
                run.hour = h
            end
        end
        -- Pay what's owed (retried every few seconds if the wallet isn't there yet).
        if S.pending_pay > 0 and clock() >= run.pay_at then
            run.pay_at = clock() + 3
            local ok, bal = pcall(N.call, "VISE::_ADD_CASH", "u32,i64->i64", WALLET, S.pending_pay)
            if ok and type(bal) == "number" and bal >= 0 then
                S.pending_pay = 0
                mark("pending_pay")
            end
        end
    end

    if run.career ~= career_on() then
        run.career = career_on()
        send_bonus()
        bc.next_at = 0
    end
    if clock() >= bc.bonus_at then
        send_bonus()
    end
    if clock() >= bc.next_at then
        broadcast()
    end
    save_step(false)
end

local last_error: any = nil
vise.on_tick(function(dt: number)
    local ok, err = pcall(tick, dt or 1 / 30)
    if not ok and err ~= last_error then
        last_error = err
        log(tostring(err))
    end
end)

vise.on_unload(function(_reason: string)
    mark("active")
    while next(save.pending) ~= nil do
        save_step(true)
    end
end)

log(string.format("loaded: %s, %d rep, %d contracts done", RANKS[tier()].name, S.rep, S.done))
