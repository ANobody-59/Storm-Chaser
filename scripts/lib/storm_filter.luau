--!strict
-- storm_filter.luau: chat filter for the Storm Chaser mod's stream overlay.
-- Cleans real Twitch chat (from storm_twitch.luau) before it is drawn on screen, so a
-- streamer does not show profanity or slurs. Pure Luau, string library only.
--
-- API:
--   local Filter = require("storm_filter")
--   Filter.clean(text)      -> (string, boolean)  masked text, true if anything was masked.
--                              "strict": profanity and slur words become first letter + "*",
--                              e.g. "f***"; "slurs": only slur words are masked; "off": as is.
--   Filter.is_blocked(text) -> boolean  true if the message holds a slur / hate term and
--                              should be hidden entirely (levels "slurs" and "strict").
--   Filter.set_level(level)    "off" | "slurs" | "strict" (default "strict"); others ignored.
--   Filter.level()          -> string
--
-- Matching is case-insensitive, per word, and undoes common evasions: leetspeak
-- (0 o, 1 i/l, 3 e, 4 a, 5 s, 7 t, @ a, $ s, ! i), repeated letters ("fuuuck"), letters
-- split by separators ("f.u.c.k", "f-u-c-k", "f u c k") and short split words ("fu ck").
-- An allowlist and word-boundary matching keep words such as "class", "Scunthorpe",
-- "cocktail" or "cumulonimbus" intact.
--
-- The slur list below is stored OBFUSCATED ON PURPOSE (each entry reversed, then ROT13)
-- so this file is not a plain readable list of slurs; it is decoded once at load.

local Filter = {}

local current_level = "strict"
local LEVELS: { [string]: boolean } = { off = true, slurs = true, strict = true }

local KIND_PROFANITY = 1
local KIND_SLUR = 2

-- Slurs / hate terms (racial, ethnic, homophobic, transphobic, ableist). Whole words,
-- a plural "s" is also matched. Obfuscated: reversed + ROT13.
local SLUR_ENC: {string} = {
	"erttva", "nttva", "mnttva", "uhttva", "unttva", "grytva", "abbp", "bbontvw",
	"lrxabzupebc", "xavup", "lxavup", "xbbt", "pvcf", "xpnogrj", "eranro", "rxvx", "rxlx",
	"qnrutne", "qnruyrjbg", "qnruerccvm", "vxnc", "tbj", "tbjvyybt", "laavanxpvc", "rvxenq",
	"frvxenq", "ahwav", "avxfqre", "bcclt", "bclt", "jnhdf", "tns", "gbttns", "lttns", "rxlq",
	"erxpncrtqhs", "laaneg", "rvaaneg", "frvaaneg", "rynzruf", "qengre", "qrqengre", "qeng",
	"mncf", "mmncf", "pvgfncf", "tabz", "qvbybtabz",
}
-- Slur entries also matched inside longer words (no innocent English word contains them).
local SLUR_SUB_ENC: {string} = {
	"erttva", "nttva", "gbttns", "laaneg", "xpnogrj", "qnrutne", "qnruyrjbg", "qnruerccvm",
	"bbontvw", "lrxabzupebc", "laavanxpvc", "rynzruf", "tbjvyybt", "erxpncrtqhs",
}

-- Common profanity, whole words (a plural "s" is also matched).
local PROF_EXACT: { string } = {
	"ass", "arse", "asshole", "arsehole", "dumbass", "jackass", "smartass", "fatass",
	"bullshit", "horseshit", "dipshit", "batshit", "apeshit", "chickenshit", "shite",
	"cock", "cocksucker", "pussy", "pussies", "tits", "titties", "cum", "dildo",
	"bollocks", "thot", "nutsack", "ballsack", "biatch", "phuck", "phuk", "fuq",
	"prick", "motherfucker",
}
-- Profanity stems that also match with the suffixes in SUFFIXES ("shitty", "dickhead").
local PROF_STEMS: { string } = {
	"fuck", "fck", "fuk", "shit", "bitch", "cunt", "dick", "piss", "wank", "slut",
	"whore", "twat", "douche", "bastard", "jizz", "skank",
}
-- Profanity matched anywhere inside a word ("motherfucking", "clusterfuck").
local PROF_SUB: { string } = { "fuck" }

local SUFFIXES: { string } = {
	"s", "es", "ed", "d", "er", "ers", "ing", "in", "ings", "y", "ty", "ey", "ie", "ies",
	"iest", "head", "heads", "hole", "holes", "face", "faces", "bag", "bags", "wad",
	"wads", "show", "fest",
}

-- Never masked or blocked (compared after leet decoding, lowercase).
local ALLOW_LIST: { string } = {
	"class", "classes", "assess", "assessed", "assessment", "assassin", "bass", "pass",
	"scunthorpe", "cocktail", "cockpit", "peacock", "hancock", "shiitake", "shitake",
	"grape", "analysis", "therapist", "button", "hello", "dickens", "dickinson", "dicker",
	"cumulus", "cumulonimbus", "cumberland", "snigger", "sniggers", "sniggered",
	"sniggering", "niger", "nigeria", "nigerian", "nigerians", "nigerien", "spice",
	"spicy", "raccoon", "cocoon", "tycoon", "pakistan", "mongoose", "mongolia",
	"retardant", "therapists", "scrap", "titanic", "title", "assist", "con",
}
-- Collapsed ("fuuuck" -> "fuck") forms that are ordinary words; such entries are not
-- matched after collapsing repeated letters.
local NO_COLLAPSE: { [string]: boolean } = { con = true }

-- Build lookup tables once at load. -----------------------------------------------

local function decode(s: string): string
	local out = string.gsub(string.reverse(s), "%a", function(c: string): string
		local b = string.byte(c)
		local base = if b >= 97 then 97 else 65
		return string.char((b - base + 13) % 26 + base)
	end)
	return out
end

-- Repeated letters: squeeze(w, false) shortens every run to one letter ("fuuuck" ->
-- "fuck"); squeeze(w, true) shortens only runs of 3+ and keeps doubles ("niiigger" style).
local function squeeze(w: string, keep_doubles: boolean): string
	local n = #w
	local parts: { string } = {}
	local i = 1
	local changed = false
	while i <= n do
		local b = string.byte(w, i)
		local j = i
		while j < n and string.byte(w, j + 1) == b do
			j += 1
		end
		local len = j - i + 1
		if len == 1 or (len == 2 and keep_doubles) then
			table.insert(parts, string.sub(w, i, j))
		else
			table.insert(parts, string.char(b))
			changed = true
		end
		i = j + 1
	end
	return if changed then table.concat(parts) else w
end

local function collapse(w: string): string
	return squeeze(w, false)
end

local EXACT_RAW: { [string]: number } = {}
local EXACT_COL: { [string]: number } = {}
local STEM_RAW: { [string]: number } = {}
local STEM_COL: { [string]: number } = {}
local SUB_RAW_T: { string } = {}
local SUB_RAW_K: { number } = {}
local SUB_COL_T: { string } = {}
local SUB_COL_K: { number } = {}
local ALLOW: { [string]: boolean } = {}

local function put(map: { [string]: number }, w: string, k: number)
	local old = map[w]
	if old == nil or old < k then
		map[w] = k
	end
end

local function add_exact(w: string, k: number)
	put(EXACT_RAW, w, k)
	local c = collapse(w)
	if not NO_COLLAPSE[c] then
		put(EXACT_COL, c, k)
	end
end

local function add_sub(w: string, k: number)
	table.insert(SUB_RAW_T, w)
	table.insert(SUB_RAW_K, k)
	table.insert(SUB_COL_T, collapse(w))
	table.insert(SUB_COL_K, k)
end

for _, e in SLUR_ENC do
	add_exact(decode(e), KIND_SLUR)
end
for _, e in SLUR_SUB_ENC do
	add_sub(decode(e), KIND_SLUR)
end
for _, w in PROF_EXACT do
	add_exact(w, KIND_PROFANITY)
end
for _, w in PROF_STEMS do
	add_exact(w, KIND_PROFANITY)
	put(STEM_RAW, w, KIND_PROFANITY)
	put(STEM_COL, collapse(w), KIND_PROFANITY)
end
for _, w in PROF_SUB do
	add_sub(w, KIND_PROFANITY)
end
for _, w in ALLOW_LIST do
	ALLOW[w] = true
end

-- Byte -> lowercase letter. MAP_I reads "1" as "i", MAP_L reads it as "l".
-- ALPHA marks real letters (a word needs at least one, so "455" is left alone).
local MAP_I: { [number]: string } = {}
local MAP_L: { [number]: string } = {}
local ALPHA: { [number]: boolean } = {}
for b = 97, 122 do
	local c = string.char(b)
	MAP_I[b], MAP_L[b], ALPHA[b] = c, c, true
	MAP_I[b - 32], MAP_L[b - 32], ALPHA[b - 32] = c, c, true
end
local LEET: { [string]: string } = {
	["0"] = "o", ["3"] = "e", ["4"] = "a", ["5"] = "s", ["7"] = "t",
	["@"] = "a", ["$"] = "s", ["!"] = "i",
}
for ch, to in LEET do
	local b = string.byte(ch)
	MAP_I[b], MAP_L[b] = to, to
end
MAP_I[string.byte("1")], MAP_L[string.byte("1")] = "i", "l"
MAP_I[string.byte("|")], MAP_L[string.byte("|")] = "l", "l"

-- Punctuation stripped from the ends of a whitespace-separated chunk ("shit!!" -> "shit").
-- "@" and "$" are kept because they can stand for letters ("$hit", "a$$").
local TRIM: { [number]: boolean } = {}
for i = 1, #"!?.,;:'\"()[]{}<>~`^&*_-+=/\\#%|" do
	TRIM[string.byte("!?.,;:'\"()[]{}<>~`^&*_-+=/\\#%|", i)] = true
end

-- Matching. ------------------------------------------------------------------------

local function lookup(
	w: string,
	exact: { [string]: number },
	stems: { [string]: number },
	sub_t: { string },
	sub_k: { number }
): number
	local best = exact[w] or 0
	if best == KIND_SLUR then
		return best
	end
	local n = #w
	if n > 2 and string.byte(w, n) == 115 then -- plural "s"
		local k = exact[string.sub(w, 1, n - 1)]
		if k and k > best then
			best = k
		end
	end
	if best == 0 then
		for _, suf in SUFFIXES do
			local m = #suf
			if n > m + 2 and string.sub(w, n - m + 1) == suf then
				local k = stems[string.sub(w, 1, n - m)]
				if k and k > best then
					best = k
					break
				end
			end
		end
	end
	for i, t in sub_t do
		local k = sub_k[i]
		if k > best and string.find(w, t, 1, true) then
			best = k
		end
	end
	return best
end

-- 0 = clean, 1 = profanity, 2 = slur.
local function check(w: string): number
	if w == "" or ALLOW[w] then
		return 0
	end
	local k = lookup(w, EXACT_RAW, STEM_RAW, SUB_RAW_T, SUB_RAW_K)
	if k == KIND_SLUR then
		return k
	end
	local p = squeeze(w, true)
	if p ~= w and not ALLOW[p] then
		local k1 = lookup(p, EXACT_RAW, STEM_RAW, SUB_RAW_T, SUB_RAW_K)
		if k1 > k then
			k = k1
		end
		if k == KIND_SLUR then
			return k
		end
	end
	local c = collapse(w)
	if c ~= w and not ALLOW[c] then
		local k2 = lookup(c, EXACT_COL, STEM_COL, SUB_COL_T, SUB_COL_K)
		if k2 > k then
			k = k2
		end
	end
	return k
end

local function check2(wi: string, wl: string): number
	local k = check(wi)
	if k < KIND_SLUR and wl ~= wi then
		local k2 = check(wl)
		if k2 > k then
			k = k2
		end
	end
	return k
end

-- Two short chunks joined ("fu ck"): whole-word entries only; slurs need 5+ letters so
-- that ordinary pairs of short words are not hidden.
local function pair_kind(wi: string, wl: string): number
	local k = EXACT_RAW[wi] or EXACT_RAW[wl] or 0
	if k == KIND_SLUR and #wi < 5 then
		return 0
	end
	if ALLOW[wi] then
		return 0
	end
	return k
end

type Span = { s: number, e: number, k: number }

local function scan(text: string): ({ Span }, boolean)
	local spans: { Span } = {}
	local blocked = false
	local n = #text

	local function add(s: number, e: number, k: number)
		table.insert(spans, { s = s, e = e, k = k })
		if k == KIND_SLUR then
			blocked = true
		end
	end

	-- run of single-letter chunks ("f u c k")
	local run_s, run_e = 0, 0
	local run_i: { string } = {}
	local run_l: { string } = {}
	local run_alpha = false
	local function flush()
		if #run_i >= 3 and run_alpha then
			local k = check2(table.concat(run_i), table.concat(run_l))
			if k > 0 then
				add(run_s, run_e, k)
			end
		end
		table.clear(run_i)
		table.clear(run_l)
		run_alpha = false
	end

	-- previous short chunk, for pair joins
	local prev_ok = false
	local prev_s = 0
	local prev_i, prev_l, prev_alpha = "", "", false

	local pos = 1
	while pos <= n do
		local s, e = string.find(text, "%S+", pos)
		if not s or not e then
			break
		end
		pos = e + 1
		while s <= e and TRIM[string.byte(text, s)] do
			s += 1
		end
		while e >= s and TRIM[string.byte(text, e)] do
			e -= 1
		end
		if s <= e then
			-- split the chunk into units: runs of letters / leet characters
			local us: { number } = {}
			local ue: { number } = {}
			local ui: { string } = {}
			local ul: { string } = {}
			local ua: { boolean } = {}
			local bi: { string } = {}
			local bl: { string } = {}
			local start, alpha = 0, false
			for j = s, e + 1 do
				local b = if j <= e then string.byte(text, j) else 32
				local ci = MAP_I[b]
				if ci then
					if start == 0 then
						start = j
					end
					table.insert(bi, ci)
					table.insert(bl, MAP_L[b])
					if ALPHA[b] then
						alpha = true
					end
				elseif start ~= 0 then
					table.insert(us, start)
					table.insert(ue, j - 1)
					table.insert(ui, table.concat(bi))
					table.insert(ul, table.concat(bl))
					table.insert(ua, alpha)
					table.clear(bi)
					table.clear(bl)
					start, alpha = 0, false
				end
			end

			local matched = false
			local any_alpha = false
			for u = 1, #ui do
				if ua[u] then
					any_alpha = true
					local k = check2(ui[u], ul[u])
					if k > 0 then
						add(us[u], ue[u], k)
						matched = true
					end
				end
			end
			if not matched and #ui > 1 and any_alpha then
				local k = check2(table.concat(ui), table.concat(ul))
				if k > 0 then
					add(us[1], ue[#ue], k)
					matched = true
				end
			end

			local single = #ui == 1 and not matched
			if single and #ui[1] == 1 then
				if #run_i == 0 then
					run_s = us[1]
				end
				run_e = ue[1]
				table.insert(run_i, ui[1])
				table.insert(run_l, ul[1])
				run_alpha = run_alpha or ua[1]
			else
				flush()
			end

			if single and #ui[1] <= 3 then
				if prev_ok and (prev_alpha or ua[1]) then
					local k = pair_kind(prev_i .. ui[1], prev_l .. ul[1])
					if k > 0 then
						add(prev_s, ue[1], k)
					end
				end
				prev_ok, prev_s, prev_i, prev_l, prev_alpha = true, us[1], ui[1], ul[1], ua[1]
			else
				prev_ok = false
			end
		end
	end
	flush()
	return spans, blocked
end

-- One-entry cache: the overlay usually calls is_blocked() and clean() on the same text.
local cache_text: string? = nil
local cache_spans: { Span } = {}
local cache_blocked = false

local function scan_cached(text: string): ({ Span }, boolean)
	if cache_text ~= text then
		cache_spans, cache_blocked = scan(text)
		cache_text = text
	end
	return cache_spans, cache_blocked
end

-- Public API. ----------------------------------------------------------------------

function Filter.clean(text: string): (string, boolean)
	if current_level == "off" or text == "" then
		return text, false
	end
	local spans = scan_cached(text)
	if #spans == 0 then
		return text, false
	end
	local min_kind = if current_level == "strict" then KIND_PROFANITY else KIND_SLUR
	local list: { Span } = {}
	for _, sp in spans do
		if sp.k >= min_kind then
			table.insert(list, sp)
		end
	end
	if #list == 0 then
		return text, false
	end
	table.sort(list, function(a: Span, b: Span): boolean
		return a.s < b.s
	end)
	local out: { string } = {}
	local pos = 1
	for _, sp in list do
		local from = if sp.s < pos then pos else sp.s
		if from <= sp.e then
			table.insert(out, string.sub(text, pos, from - 1))
			local seg = string.sub(text, from, sp.e)
			if from == sp.s then
				local rest = string.gsub(string.sub(seg, 2), "%S", "*")
				table.insert(out, string.sub(seg, 1, 1) .. rest)
			else
				local all = string.gsub(seg, "%S", "*")
				table.insert(out, all)
			end
			pos = sp.e + 1
		end
	end
	table.insert(out, string.sub(text, pos))
	return table.concat(out), true
end

function Filter.is_blocked(text: string): boolean
	if current_level == "off" or text == "" then
		return false
	end
	local _, blocked = scan_cached(text)
	return blocked
end

function Filter.set_level(level: string)
	if LEVELS[level] then
		current_level = level
	end
end

function Filter.level(): string
	return current_level
end

return Filter
