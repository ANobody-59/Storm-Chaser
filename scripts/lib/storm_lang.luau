--!strict
-- storm_lang.luau: the Storm Chaser mod's language setting and its string tables.
--
--   local Lang = require("storm_lang")
--   Lang.init()                          -- once, at the top of the script
--   Lang.t("End stream")                 -- "Terminar stream" in Spanish
--   Lang.t("%d s filmed", 42)            -- string.format-style arguments
--
-- Keys are the English text itself (so English is the key, and a key with no
-- translation simply shows in English). The tables live in lib/storm_lang_<code>.luau,
-- loaded only when that language is picked; storm_lang_en.luau lists every key.
-- Lookup: current language -> English table -> the key.
--
-- Every VISE script runs in its own Luau VM, so each one has its own copy of this
-- module. They stay in step like this:
--   * Lang.set(code) applies it here, saves it in this script's vise.storage ("lang"),
--     and broadcasts "storm_chaser:lang" { code } on the VISE event bus;
--   * Lang.init() reads this script's saved "lang", listens for "storm_chaser:lang"
--     (and saves what it hears), and asks storm_chaser.luau, which provides
--     vise.exports "storm_chaser.lang" (Lang.init({ owner = true })), for the current one.
-- Not translated here: log lines, usernames, real Twitch chat and the made-up viewer
-- chat (that has its own per-language files, lib/storm_chat_<code>.luau).
--
-- Lang.get() returns one of: "en", "es", "pt-BR", "fr", "de", "it", "pl", "tr".
--
-- Fonts: VISE 0.9.1 loads a script's own TTF (vise.ui.load_font) with ImGui's default
-- glyph range only (U+0020..U+00FF), so Polish and Turkish letters outside Latin-1
-- (ą ę ł ś ż ğ ı ş İ ...) would draw as "?" in the Barlow-drawn HUD, Chaser HQ and radar.
-- Lang.fold() swaps them for their base letter there; the VISE Menu page and the
-- vise.ui windows (Segoe UI with Latin Extended) show them as written.

local Lang = {}

export type LangInfo = { code: string, name: string }

local LIST: { LangInfo } = {
    { code = "en", name = "English" },
    { code = "es", name = "Español" },
    { code = "pt-BR", name = "Português (BR)" },
    { code = "fr", name = "Français" },
    { code = "de", name = "Deutsch" },
    { code = "it", name = "Italiano" },
    { code = "pl", name = "Polski" },
    { code = "tr", name = "Türkçe" },
}
local KNOWN: { [string]: string } = {}
for _, l in ipairs(LIST) do
    KNOWN[l.code] = l.name
end

local EVENT = "storm_chaser:lang"
local EXPORT = "storm_chaser.lang"
local STORE_KEY = "lang"

local state = {
    code = "en",
    cur = nil :: { [string]: string }?, -- the current language's table (nil = English)
    en = nil :: { [string]: string }?,
    loaded = {} :: { [string]: { [string]: string } },
    inited = false,
    owner = false,
    listeners = {} :: { (string) -> () },
}
-- Bumped on every change: scripts that cache labels compare it to refresh them.
Lang.rev = 0

-- lib/storm_lang_<code>.luau ("pt-BR" -> storm_lang_pt_br), required only when needed.
-- Literal module names, so the VISE validator can check every path.
local function req_en(): any return require("storm_lang_en") end
local function req_es(): any return require("storm_lang_es") end
local function req_pt_br(): any return require("storm_lang_pt_br") end
local function req_fr(): any return require("storm_lang_fr") end
local function req_de(): any return require("storm_lang_de") end
local function req_it(): any return require("storm_lang_it") end
local function req_pl(): any return require("storm_lang_pl") end
local function req_tr(): any return require("storm_lang_tr") end
local LOADERS: { [string]: () -> any } = {
    en = req_en, es = req_es, ["pt-BR"] = req_pt_br, fr = req_fr,
    de = req_de, it = req_it, pl = req_pl, tr = req_tr,
}

local function load_table(code: string): { [string]: string }?
    local hit = state.loaded[code]
    if hit ~= nil then
        return hit
    end
    local mod = "storm_lang_" .. string.lower((string.gsub(code, "-", "_")))
    local loader = LOADERS[code]
    if loader == nil then
        return nil
    end
    local ok, t = pcall(loader)
    if ok and type(t) == "table" then
        state.loaded[code] = t :: any
        return t :: any
    end
    pcall(vise.log, "storm_lang: " .. mod .. " unavailable (" .. tostring(t) .. "); using English")
    return nil
end

local function english(): { [string]: string }
    local en = state.en
    if en == nil then
        en = load_table("en") or {}
        state.en = en
    end
    return en :: { [string]: string }
end

local function apply(code: string): boolean
    if KNOWN[code] == nil then
        return false
    end
    if code == state.code and (code == "en" or state.cur ~= nil) then
        return false
    end
    state.code = code
    state.cur = if code == "en" then nil else load_table(code)
    Lang.rev += 1
    for _, fn in ipairs(state.listeners) do
        pcall(fn, code)
    end
    return true
end

local function store(code: string)
    pcall(function()
        if vise.storage.get(STORE_KEY) ~= code then
            vise.storage.set(STORE_KEY, code)
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Lookups
-- ---------------------------------------------------------------------------

local function raw(key: string): string
    local cur = state.cur
    if cur ~= nil then
        local s = cur[key]
        if s ~= nil then
            return s
        end
    end
    return english()[key] or key
end

-- The text for key in the current language; extra arguments go through string.format
-- (a translation whose format fails falls back to English, then to the bare key).
function Lang.t(key: string, ...: any): string
    local s = raw(key)
    if select("#", ...) == 0 then
        return s
    end
    local ok, out = pcall(string.format, s, ...)
    if ok then
        return out
    end
    local ok2, out2 = pcall(string.format, english()[key] or key, ...)
    return if ok2 then out2 else s
end

-- A multi-line text (lines separated by "\n" in the tables) as a list of lines.
function Lang.lines(key: string, ...: any): { string }
    local out: { string } = {}
    for line in string.gmatch(Lang.t(key, ...) .. "\n", "(.-)\n") do
        table.insert(out, line)
    end
    return out
end

-- True when the key is known (in English at least).
function Lang.has(key: string): boolean
    return english()[key] ~= nil
end

-- A message from another script that may carry a technical tail, e.g.
-- "could not build gear: <why>" or "<reason>; press again to retry".
function Lang.msg(s: string): string
    if Lang.has(s) then
        return Lang.t(s)
    end
    local head, tail = string.match(s, "^(.-); (press again to retry)$")
    if head ~= nil and tail ~= nil then
        return Lang.msg(head) .. "; " .. Lang.t(tail)
    end
    local pre, rest = string.match(s, "^(.-): (.+)$")
    if pre ~= nil and rest ~= nil and Lang.has(pre .. ": %s") then
        return Lang.t(pre .. ": %s", Lang.msg(rest))
    end
    return s
end

-- A storm's English title (as storm_chaser.luau builds it and saves it in clip names)
-- in the current language: "Hurricane Rosa (Cat 2)", "Tropical Storm Bram",
-- "Tornado Vera (EF4)", "Hurricane Rosa".
function Lang.title(s: string): string
    if state.cur == nil then
        return s
    end
    local kind, name
    if string.sub(s, 1, 15) == "Tropical Storm " then
        kind, name = "Tropical Storm %s", string.sub(s, 16)
    elseif string.sub(s, 1, 10) == "Hurricane " then
        kind, name = "Hurricane %s", string.sub(s, 11)
    elseif string.sub(s, 1, 8) == "Tornado " then
        kind, name = "Tornado %s", string.sub(s, 9)
    else
        return s
    end
    local tail = ""
    local base, cat = string.match(name, "^(.-) %(Cat (%w+)%)$")
    if base ~= nil and cat ~= nil then
        name, tail = base, " " .. Lang.t("(Cat %s)", cat)
    else
        local b2, ef = string.match(name, "^(.-) (%(EF%d%))$")
        if b2 ~= nil and ef ~= nil then
            name, tail = b2, " " .. ef
        end
    end
    return Lang.t(kind, name) .. tail
end

-- A chase vehicle's name with its kind in brackets translated: "Vapid Rumpo (van)".
function Lang.vehicle(name: string): string
    if state.cur == nil then
        return name
    end
    local base, kind = string.match(name, "^(.-) %((.-)%)$")
    if base == nil or kind == nil then
        return name
    end
    return base .. " (" .. Lang.t(kind) .. ")"
end

-- ---------------------------------------------------------------------------
-- Case and glyphs (UTF-8 aware for Latin-1 and Latin Extended-A; Turkish i/İ, ı/I)
-- ---------------------------------------------------------------------------

local function enc(cp: number): string
    if cp < 0x80 then
        return string.char(cp)
    end
    return string.char(0xC0 + bit32.rshift(cp, 6), 0x80 + bit32.band(cp, 0x3F))
end
local UP: { [string]: string } = {}
local LOW: { [string]: string } = {}
local function pair(u: number, l: number)
    UP[enc(l)] = enc(u)
    LOW[enc(u)] = enc(l)
end
for cp = 0xE0, 0xFE do
    if cp ~= 0xF7 then
        pair(cp - 0x20, cp)
    end
end
pair(0x178, 0xFF)
for cp = 0x100, 0x12E, 2 do pair(cp, cp + 1) end
for cp = 0x132, 0x136, 2 do pair(cp, cp + 1) end
for cp = 0x139, 0x147, 2 do pair(cp, cp + 1) end
for cp = 0x14A, 0x176, 2 do pair(cp, cp + 1) end
for cp = 0x179, 0x17D, 2 do pair(cp, cp + 1) end
UP[enc(0x131)] = "I" -- dotless ı
LOW[enc(0x130)] = "i" -- dotted İ
UP["\195\159"] = "SS" -- ß
-- U+0100..U+017F folded to a base letter (fonts loaded by scripts stop at U+00FF).
local FOLD_BASE = "AaAaAaCcCcCcCcDdDdEeEeEeEeEeGgGgGgGgHhHhIiIiIiIiIiJjJjKkkLlLlLlLlLlNnNnNnnNnOoOoOoOoRrRrRrSsSsSsSsTtTtTtUuUuUuUuUuUuWwYyYZzZzZzs"
local FOLD: { [string]: string } = {}
for i = 1, #FOLD_BASE do
    FOLD[enc(0xFF + i)] = string.sub(FOLD_BASE, i, i)
end
FOLD[enc(0x152)], FOLD[enc(0x153)] = "OE", "oe"
-- General Punctuation that loaded fonts also lack.
FOLD["\226\128\147"], FOLD["\226\128\148"] = "-", "-" -- en / em dash
FOLD["\226\128\152"], FOLD["\226\128\153"] = "'", "'"
FOLD["\226\128\156"], FOLD["\226\128\157"], FOLD["\226\128\158"] = "\"", "\"", "\"" -- incl. Polish „
FOLD["\226\128\154"] = ","
FOLD["\226\128\166"] = "..."
FOLD["\226\128\162"] = "\194\183" -- bullet -> middle dot

function Lang.upper(s: string): string
    if state.code == "tr" then
        s = string.gsub(s, "i", "\196\176")
    end
    s = string.upper(s)
    return (string.gsub(s, "[\195-\197][\128-\191]", function(c: string): string
        return UP[c] or c
    end))
end

function Lang.lower(s: string): string
    if state.code == "tr" then
        s = string.gsub(s, "I", "\196\177")
    end
    s = string.lower(s)
    s = string.gsub(s, "[\195-\197][\128-\191]", function(c: string): string
        return LOW[c] or c
    end)
    if state.code == "de" then
        -- German capitalises nouns ("1 Stunde", "Nur Beleidigungen"): for the short
        -- setting values this is used on, capitalising each word reads right.
        s = string.gsub(s, "(%f[%w\128-\255][%a\195-\197][\128-\191]?)", function(c: string): string
            return Lang.upper(c)
        end)
    end
    return s
end

-- Text for a font loaded with vise.ui.load_font (Latin-1 only in VISE 0.9.1): letters
-- from Latin Extended-A become their base letter, typographic dashes/quotes plain ASCII.
-- Anything else is left alone. Cheap for text without such letters.
function Lang.fold(s: string): string
    if not string.find(s, "[\196\197\226]") then
        return s
    end
    s = string.gsub(s, "[\196\197][\128-\191]", function(c: string): string
        return FOLD[c] or c
    end)
    return (string.gsub(s, "\226\128[\128-\191]", function(c: string): string
        return FOLD[c] or c
    end))
end

-- ---------------------------------------------------------------------------
-- The setting
-- ---------------------------------------------------------------------------

function Lang.get(): string
    return state.code
end

-- The native name of a language ("Español"); the current one when code is nil.
function Lang.name(code: string?): string
    return KNOWN[code or state.code] or (code or state.code)
end

function Lang.list(): { LangInfo }
    local out: { LangInfo } = {}
    for i, l in ipairs(LIST) do
        out[i] = { code = l.code, name = l.name }
    end
    return out
end

-- The language after code (the current one when nil) in the list, wrapping around.
function Lang.next(code: string?): string
    local c = code or state.code
    for i, l in ipairs(LIST) do
        if l.code == c then
            return LIST[i % #LIST + 1].code
        end
    end
    return LIST[1].code
end

-- fn(code) runs after every change (here or heard from another script).
function Lang.on_change(fn: (string) -> ())
    table.insert(state.listeners, fn)
end

-- Picks a language: applied at once in this script, saved, and sent to the others.
function Lang.set(code: string): boolean
    if KNOWN[code] == nil then
        return false
    end
    apply(code)
    store(code)
    pcall(vise.events.emit, EVENT, { code = code })
    return true
end

-- Asks storm_chaser.luau for the current language (it provides EXPORT).
local function sync(): boolean
    if state.owner then
        return true
    end
    local ex = (vise :: any).exports
    if type(ex) ~= "table" then
        return true -- nothing to ask: events and storage only
    end
    local okh, has = pcall(ex.has, EXPORT)
    if not okh or has ~= true then
        return false
    end
    local ok, code = pcall(ex.call, EXPORT)
    if ok and type(code) == "string" and KNOWN[code] ~= nil then
        if apply(code) then
            store(code)
        end
        return true
    end
    return false
end

-- Call once at the top of a script. opts.owner = true only in storm_chaser.luau.
function Lang.init(opts: { owner: boolean? }?)
    if state.inited then
        return
    end
    state.inited = true
    state.owner = opts ~= nil and opts.owner == true
    local okg, saved = pcall(vise.storage.get, STORE_KEY)
    if okg and type(saved) == "string" and KNOWN[saved] ~= nil then
        apply(saved)
    end
    pcall(vise.events.on, EVENT, function(p: any)
        local code = if type(p) == "table" then p.code else nil
        if type(code) == "string" and KNOWN[code] ~= nil then
            if apply(code) then
                store(code)
            end
        end
    end)
    if state.owner then
        local ex = (vise :: any).exports
        if type(ex) == "table" then
            pcall(ex.provide, EXPORT, function(): string
                return state.code
            end)
        end
        -- Scripts that loaded first hear the owner's choice.
        pcall(vise.events.emit, EVENT, { code = state.code })
    elseif not sync() then
        -- storm_chaser.luau not loaded yet: ask again a little later.
        local tries = 0
        local function retry()
            tries += 1
            if not sync() and tries < 5 then
                pcall(vise.timer.after, 2000, retry)
            end
        end
        pcall(vise.timer.after, 1500, retry)
    end
end

return Lang
