--!strict
-- STORM GEAR for the Storm Chaser mod (GTA VI 1.0.2.1, VISE 0.9.1)
--
-- A "Chaser gear" toggle. First press: keep a copy of what the player wears,
-- then dress them in a storm-chasing outfit (windbreaker, cap / boonie hat,
-- cargo pants, boots). Second press: put the kept outfit back. Jason and Lucia
-- each have their own kept outfit and their own gear presets.
--
-- How it dresses the player (luau-cookbook.md, "Dressing a Ped From an Outfit
-- Collection" and "Dressing a Ped in a Model's Outfit"):
--   1. MISC::_REQUEST_OUTFIT_COLLECTION + MISC::_COPY_PED_OUTFIT_TO_COLLECTION
--      -> the kept copy of the player's clothes (held until gear goes off).
--   2. A second copy of the player's look; for each gear piece the slot it
--      replaces is taken out (MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG)
--      and the piece goes in (MISC::_INSERT_OUTFIT_COLLECTION_ITEM, the item as
--      "0x<variant><item>", variant "base" = 0x44E21C90, docs/re-deep/
--      outfits-and-peds-tasks-1.0.2.1.md section 1). A piece is first tried in a
--      scratch collection, so a slot is only stripped when its piece is accepted.
--   3. VISE::_LOAD_OUTFIT_COLLECTION, then over the next ticks
--      MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION / MISC::_HAS_OUTFIT_REQUEST_LOADED,
--      then INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED; the working collection is
--      released after the apply.
--   "Off" loads and applies the kept copy the same way, then releases it.
--
-- Item hashes come from the vise-menu wardrobe catalog
-- (plugins/vise-menu/src/wardrobe_catalog_data.hpp): each colour of a piece has
-- its own item hash there. The game has no raincoat or poncho for the
-- protagonists in that catalog, so windbreakers are the rain layer.
--
-- Notes:
--   * Changing clothes in a store while the gear is on: "off" still puts back
--     the outfit kept when the gear went on (the store clothes are dropped).
--   * The kept outfit lives only for this session. Reloading or removing this
--     script releases it; the player then keeps wearing the gear until they
--     change in a store / wardrobe.
--   * Switching character while the gear is on is fine: each character's state
--     is kept separately and "off" acts on whoever the player is now.
--
-- Interface (VISE event bus):
--   listens "storm_chaser:gear"  { action = "toggle" | "on" | "off" | "status" }
--   emits   "storm_gear:state"   { on = bool, who = "jason"|"lucia"|"other",
--                                  ok = bool, reason = string, preset = number }
--   after every change attempt, once at load (first tick) and on "status".
-- No hotkey by default (CONFIG.hotkey = nil); set e.g. "F10" to use one.
-- Every native is pcall'd; log lines start with "storm_gear: ".

type Piece = { item: number, name: string, slot: string }

local CONFIG = {
    hotkey = nil :: string?, -- e.g. "F10"; nil = event bus only
    give_up_s = 6.0,         -- seconds an outfit load may take before giving up
    strip_slots = true,      -- take the old item of a slot out before the gear piece goes in
    require_all = false,     -- true: refuse the gear unless every piece is accepted

    -- Which preset of CONFIG.gear each character wears (1-based).
    preset = { jason = 1, lucia = 1 },

    -- Slot -> outfit tags removed before a piece of that slot goes in.
    -- Tag names: vise-menu wardrobe_logic.hpp (hats, coats, pants, boots) and
    -- luau-cookbook.md "Reading an Outfit Collection's Items" (bottoms, shoes, ...).
    slot_tags = {
        jacket = { "coats" },
        hat = { "hats" },
        pants = { "pants", "bottoms", "shorts", "skirts" },
        boots = { "boots", "shoes", "footwear" },
    } :: { [string]: { string } },

    gear = {
        jason = {
            { -- 1: black ripstop shell, camo hunting cap, tactical cargos, hiking boots
                { item = 0xA1102DB4, name = "Eris Elite Windbreaker (Black Ripstop)", slot = "jacket" },
                { item = 0x77E9FFD6, name = "Hunting Cap (Forest Camo)", slot = "hat" },
                { item = 0xAAE07AF0, name = "Tactical Cargos (Earthy Green)", slot = "pants" },
                { item = 0x28179FEC, name = "Lightweight Hiking Boots (Tan)", slot = "boots" },
            },
            { -- 2: forest camo windbreaker, boonie hat, kneepad cargos, black hiking boots
                { item = 0xEE4F4831, name = "Lightweight Windbreaker (Forest Camo)", slot = "jacket" },
                { item = 0x594D7B7A, name = "ARM Boonie Hat (Earthy Green)", slot = "hat" },
                { item = 0x31BD6365, name = "Kneepad Utility Cargos (Deep Olive Camo)", slot = "pants" },
                { item = 0xA66D06E4, name = "Hiking Boots (Black)", slot = "boots" },
            },
            { -- 3: retro green windbreaker, army cap, weathered utility pants, work boots
                { item = 0x0008A1AE, name = "Retro Zipped Windbreaker (Earthy Green)", slot = "jacket" },
                { item = 0xBE055882, name = "Army Cap (Earthy Green)", slot = "hat" },
                { item = 0x7F99A45F, name = "Weathered Utility Pants (Tan)", slot = "pants" },
                { item = 0x7D943A92, name = "Leather Work Boots (Dark Brown)", slot = "boots" },
            },
            -- other picks from the catalog (Jason):
            --   0x0575767D Eris Elite Windbreaker (Gray Camo Ripstop)  jacket
            --   0x1BFC1CFF Retro Zipped Windbreaker (Taupe U.S. Army)  jacket
            --   0xA71F3E5D Aimtru Boonie Hat (Black)                   hat
            --   0x278B48A0 Hunting Cargos (Forest Camo)                pants
            --   0xC906E1C8 Lightweight Tactical Boots (Black)          boots
        } :: { { Piece } },
        lucia = {
            { -- 1: black ripstop shell, army cap, utility cargos, hiking boots
                { item = 0x338F3C4F, name = "Eris Elite Windbreaker (Black Ripstop)", slot = "jacket" },
                { item = 0x7B22D257, name = "Army Cap (Earthy Green)", slot = "hat" },
                { item = 0x6CC7F38B, name = "Utility Cargos (Earthy Green)", slot = "pants" },
                { item = 0x07ADE72B, name = "Lightweight Hiking Boots (Tan)", slot = "boots" },
            },
            { -- 2: forest camo windbreaker, camo hunting cap, tactical cargos, tactical boots
                { item = 0x23509BD2, name = "Lightweight Windbreaker (Forest Camo)", slot = "jacket" },
                { item = 0x614EAD3C, name = "Hunting Cap (Forest Camo)", slot = "hat" },
                { item = 0x5071BD4A, name = "Tactical Cargos (Muted Green)", slot = "pants" },
                { item = 0x99700AAD, name = "Lightweight Tactical Boots (Earthy Green)", slot = "boots" },
            },
            { -- 3: "Hurricane" zip hoodie, black boonie hat, loose utility cargos, combat boots
                { item = 0x55001546, name = "Hurricane Cropped Zip Hoodie (Iron Gray)", slot = "jacket" },
                { item = 0x09E213DE, name = "Aimtru Boonie Hat (Black)", slot = "hat" },
                { item = 0x3AFFCCC4, name = "Loose Fit Utility Cargos (Earthy Green)", slot = "pants" },
                { item = 0x572496A3, name = "Combat Boots (Black)", slot = "boots" },
            },
            -- other picks from the catalog (Lucia):
            --   0x50DBF6E8 Eris Elite Windbreaker (Gray Camo Ripstop)  jacket
            --   0x787BDC3D Hurricane Cropped Zip Hoodie (Cool Blue)    jacket (hoodie: tag may be "tops")
            --   0x5CD557CC Baseball Cap (Desert Camo)                  hat
            --   0x9D37F3EF Hunting Cargos (Forest Camo)                pants
            --   0x08BBECEA Ankle Work Boots (Brown)                    boots
        } :: { { Piece } },
    },
}

local PERSCHAR_JASON = 0x072B3FF4 -- joaat32("player_jason")
local PERSCHAR_LUCIA = 0xD058819F -- joaat32("player_lucia")
local VARIANTS = { 0x44E21C90, 0 } -- "base" state first, then 0 (= default per wardrobe RE doc)

type Who = "jason" | "lucia" | "other"
type Job = { kind: string, who: Who, coll: number, kept: number?, req: string?, waited: number, preset: number }

local wearing: { [string]: boolean } = { jason = false, lucia = false, other = false }
local kept: { [string]: number? } = {} -- who -> collection holding the outfit to put back
local job: Job? = nil
local pending: string? = nil -- next action from the bus / hotkey (latest wins)
local last_who: Who = "other"
local announced = false

local function log(msg: string)
    vise.log("storm_gear: " .. msg)
end

local function N(name: string, sig: string, ...: any): (boolean, any)
    return pcall(vise.native.call, name, sig, ...)
end

local function release(coll: number?)
    if coll ~= nil then
        N("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", coll)
    end
end

local function new_collection(): number?
    local ok, c = N("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
    if ok and type(c) == "number" and c ~= -1 and (c % 65536) ~= 65535 then
        return c
    end
    return nil
end

local function emit(who: Who, ok: boolean, reason: string)
    local preset = (CONFIG.preset :: any)[who] or 0
    pcall(vise.events.emit, "storm_gear:state", {
        on = wearing[who] == true,
        who = who,
        ok = ok,
        reason = reason,
        preset = preset,
    })
end

local function player(): string?
    local ok, p = N("PLAYER::PLAYER_PED_ID", "->h")
    if not ok or p == nil then
        return nil
    end
    local ok2, exists = N("ENTITY::DOES_ENTITY_EXIST", "h->b", p)
    if ok2 and exists then
        return p
    end
    return nil
end

local function detect_who(): Who
    local ok, h = N("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
    if ok and h == PERSCHAR_JASON then
        return "jason"
    elseif ok and h == PERSCHAR_LUCIA then
        return "lucia"
    end
    return "other"
end

-- Copy of the ped's current look in a fresh collection, or nil and a reason.
local function copy_look(ped: string): (number?, string)
    local c = new_collection()
    if c == nil then
        return nil, "no free outfit collection"
    end
    local ok, copied = N("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", ped, c)
    if ok and copied then
        return c, ""
    end
    release(c)
    return nil, if ok then "the game refused to copy the outfit" else tostring(copied)
end

local function pair(variant: number, item: number): string
    return string.format("0x%08X%08X", variant, item)
end

-- The item string the game accepts for this piece (tried in a scratch
-- collection), or nil when it takes none of the variants.
local function accepted_form(item: number): string?
    local scratch = new_collection()
    if scratch == nil then
        return nil
    end
    local form: string? = nil
    for _, v in VARIANTS do
        local p = pair(v, item)
        local ok, took = N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", scratch, p)
        if ok and took then
            form = p
            break
        end
    end
    release(scratch)
    return form
end

local function strip_slot(coll: number, slot: string)
    local tags = CONFIG.slot_tags[slot]
    if tags == nil then
        return
    end
    for _, tag in tags do
        -- takes out one item per call, false once none is left
        for _ = 1, 16 do
            local ok, removed = N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", coll, vise.joaat(tag))
            if not (ok and removed) then
                break
            end
        end
    end
end

-- Starts a load of `coll` onto the player. True when the game took it.
local function start_load(coll: number): (boolean, string)
    local ok, taken = N("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", coll)
    if ok and taken then
        return true, ""
    end
    return false, if ok then "the game refused the outfit load" else tostring(taken)
end

local function gear_on(ped: string, who: Who)
    local presets = (CONFIG.gear :: any)[who] :: { { Piece } }?
    if presets == nil or #presets == 0 then
        emit(who, false, "no gear preset for this character")
        log("gear refused (" .. who .. "): no preset for this character")
        return
    end
    local idx = math.clamp(math.floor((CONFIG.preset :: any)[who] or 1), 1, #presets)
    local pieces = presets[idx]

    local saved, why = copy_look(ped)
    if saved == nil then
        emit(who, false, "could not keep current outfit: " .. why)
        log("gear failed (" .. who .. "): could not keep current outfit: " .. why)
        return
    end
    local gear, why2 = copy_look(ped)
    if gear == nil then
        release(saved)
        emit(who, false, "could not build gear: " .. why2)
        log("gear failed (" .. who .. "): " .. why2)
        return
    end

    local took, refused = 0, {}
    for _, piece in pieces do
        local form = accepted_form(piece.item)
        if form ~= nil then
            if CONFIG.strip_slots then
                strip_slot(gear, piece.slot)
            end
            local ok, ins = N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", gear, form)
            if ok and ins then
                took += 1
            else
                table.insert(refused, piece.name)
            end
        else
            table.insert(refused, piece.name)
        end
    end
    if #refused > 0 then
        log("pieces refused (" .. who .. ", preset " .. idx .. "): " .. table.concat(refused, ", "))
    end
    if took == 0 or (CONFIG.require_all and #refused > 0) then
        release(gear)
        release(saved)
        local r = if took == 0 then "no gear piece was accepted (clothes not loaded?)" else "some pieces were refused"
        emit(who, false, r)
        log("gear failed (" .. who .. ", preset " .. idx .. "): " .. r)
        return
    end

    local started, why3 = start_load(gear)
    if not started then
        release(gear)
        release(saved)
        emit(who, false, why3)
        log("gear failed (" .. who .. "): " .. why3)
        return
    end
    job = { kind = "on", who = who, coll = gear, kept = saved, waited = 0, preset = idx }
end

local function gear_off(who: Who)
    local saved = kept[who]
    if saved == nil then
        wearing[who] = false
        emit(who, false, "no kept outfit to put back")
        log("gear off refused (" .. who .. "): no kept outfit")
        return
    end
    local started, why = start_load(saved)
    if not started then
        -- the kept copy is unusable: let it go so the next press starts clean
        release(saved)
        kept[who] = nil
        wearing[who] = false
        emit(who, false, "kept outfit could not be loaded: " .. why)
        log("gear off failed (" .. who .. "): " .. why)
        return
    end
    job = { kind = "off", who = who, coll = saved, waited = 0, preset = 0 }
end

local function run_action(action: string)
    local who = detect_who()
    last_who = who
    if action == "status" then
        emit(who, true, if job ~= nil then "busy" else "status")
        return
    end
    if job ~= nil then
        emit(who, false, "busy")
        return
    end
    local want_on = if action == "toggle" then not wearing[who] else action == "on"
    if want_on == wearing[who] then
        emit(who, true, if want_on then "already on" else "already off")
        return
    end
    local ped = player()
    if ped == nil then
        emit(who, false, "no player ped")
        return
    end
    local okd, dead = N("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true)
    local oks, sw = N("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "->b")
    if (okd and dead) or (oks and sw) then
        emit(who, false, "player is dead or switching")
        return
    end
    if want_on then
        gear_on(ped, who)
    else
        gear_off(who)
    end
end

-- One look at the running load; finishes the job when the outfit is on.
local function poll_job(j: Job, dt: number)
    j.waited += dt
    local done = false
    local ok, err = pcall(function()
        local req = j.req or vise.native.call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", j.coll)
        j.req = req
        if vise.native.call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", req) then
            local ped = vise.native.call("PLAYER::PLAYER_PED_ID", "->h")
            vise.native.call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", ped, req, false)
            done = true
        end
    end)
    if ok and not done and j.waited <= CONFIG.give_up_s then
        return -- still loading
    end
    job = nil
    local reason = if not ok then tostring(err) else (if done then "" else "outfit did not load in time")
    if j.kind == "on" then
        release(j.coll)
        if done then
            release(kept[j.who]) -- should be nil; never leak an older copy
            kept[j.who] = j.kept
            wearing[j.who] = true
            emit(j.who, true, "gear on")
            log("gear on (" .. j.who .. ", preset " .. j.preset .. ")")
        else
            release(j.kept)
            emit(j.who, false, reason)
            log("gear failed (" .. j.who .. "): " .. reason)
        end
    else
        if done then
            release(j.coll)
            kept[j.who] = nil
            wearing[j.who] = false
            emit(j.who, true, "gear off")
            log("gear off (" .. j.who .. "): own outfit back")
        else
            -- keep the copy so another press can try again
            emit(j.who, false, reason .. "; press again to retry")
            log("gear off failed (" .. j.who .. "): " .. reason)
        end
    end
end

vise.events.on("storm_chaser:gear", function(p: any)
    local action = if type(p) == "table" then p.action elseif type(p) == "string" then p else "toggle"
    if action == nil then
        action = "toggle"
    end
    if action == "toggle" or action == "on" or action == "off" or action == "status" then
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
            last_who = detect_who()
            emit(last_who, true, "loaded")
        end
        local j = job
        if j ~= nil then
            poll_job(j, dt)
        end
        local a = pending
        if a ~= nil and (job == nil or a == "status") then
            pending = nil
            run_action(a)
        end
    end)
    if not ok then
        log("tick error: " .. tostring(err))
        local j = job
        if j ~= nil then
            job = nil
            if j.kind == "on" then
                release(j.coll)
                release(j.kept)
            end
            emit(j.who, false, "error: " .. tostring(err))
        end
    end
end)

vise.on_unload(function(reason: string)
    if reason == "shutdown" then
        return -- natives unavailable; the game is closing anyway
    end
    local j = job
    if j ~= nil then
        release(j.coll)
        if j.kind == "on" then
            release(j.kept)
        end
    end
    for who, c in pairs(kept) do
        if c ~= nil and not (j ~= nil and j.kind == "off" and j.coll == c) then
            release(c)
        end
        kept[who] = nil
    end
    job = nil
end)
