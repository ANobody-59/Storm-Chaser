--!strict
-- storm_perf.luau: frame-time logging for the Storm Chaser scripts. OFF by default.
--
-- Turn it on by setting ENABLED below to true (and reload the scripts). Then:
--   * Every 10 s storm_chaser.luau logs each script's tick time over those 10 s, from
--     VISE's own per-script profiler (vise.perf.stats): the slowest single tick and the
--     average, e.g.
--       storm_perf: 10 s: luau total max 52.1 ms avg 9.8 | storm_panic max 41.0 avg 2.1 | ...
--     (This covers every script, storm_delivery.luau too.)
--   * A script whose own tick takes longer than SLOW_MS logs which parts of the
--     tick took the time, e.g.
--       storm_panic: slow tick 41.3 ms: scan 39.8, eval 1.2, probes 0.1
--     at most once every 2 s per script (the count of slow ticks in between is added).
-- Clocks: vise.perf.now_ms() (VISE 0.9+, monotonic milliseconds). Without it,
-- everything here does nothing.

local ENABLED = false
local SLOW_MS = 8.0
local SUMMARY_S = 10.0
local LOG_GAP_MS = 2000.0

local P = {}

local perf = (vise :: any).perf
local now_ms: (() -> number)? = if type(perf) == "table" and type(perf.now_ms) == "function" then perf.now_ms else nil

P.enabled = ENABLED and now_ms ~= nil

export type Prof = {
    tag: string,
    t0: number,
    last: number,
    names: { string },
    ms: { number },
    n: number,
    next_log: number,
    skipped: number,
}

-- One profiler per script. tag is the script's log prefix ("storm_panic: ").
function P.new(tag: string): Prof
    return { tag = tag, t0 = 0, last = 0, names = {}, ms = {}, n = 0, next_log = 0, skipped = 0 }
end

-- Start of a tick.
function P.start(p: Prof)
    if not P.enabled then
        return
    end
    local t = (now_ms :: () -> number)()
    p.t0, p.last, p.n = t, t, 0
end

-- End of a section of the tick (time since the previous mark or start).
function P.mark(p: Prof, name: string)
    if not P.enabled then
        return
    end
    local t = (now_ms :: () -> number)()
    local n = p.n + 1
    p.n = n
    p.names[n] = name
    p.ms[n] = t - p.last
    p.last = t
end

-- End of the tick: logs the sections if the tick was slow.
function P.finish(p: Prof)
    if not P.enabled then
        return
    end
    local t = (now_ms :: () -> number)()
    local total = t - p.t0
    if total < SLOW_MS then
        return
    end
    if t < p.next_log then
        p.skipped += 1
        return
    end
    p.next_log = t + LOG_GAP_MS
    -- the slowest sections first (at most 6)
    local order: { number } = {}
    for i = 1, p.n do
        order[i] = i
    end
    table.sort(order, function(a: number, b: number): boolean
        return p.ms[a] > p.ms[b]
    end)
    local parts: { string } = {}
    for k = 1, math.min(6, #order) do
        local i = order[k]
        table.insert(parts, string.format("%s %.1f", p.names[i], p.ms[i]))
    end
    local rest = total - (p.last - p.t0)
    if rest >= 0.5 then
        table.insert(parts, string.format("(after last mark %.1f)", rest))
    end
    vise.log(string.format("%sslow tick %.1f ms: %s%s", p.tag, total, table.concat(parts, ", "),
        if p.skipped > 0 then string.format(" [+%d slow ticks not logged]", p.skipped) else ""))
    p.skipped = 0
end

-- Called every tick by storm_chaser.luau: every SUMMARY_S seconds, logs each script's
-- slowest and average tick from VISE's per-script profiler, then resets it.
local summary_t = 0.0
function P.monitor(dt: number)
    if not P.enabled or type(perf.stats) ~= "function" then
        return
    end
    summary_t += dt
    if summary_t < SUMMARY_S then
        return
    end
    summary_t = 0
    local ok, snap = pcall(perf.stats)
    if not ok or type(snap) ~= "table" then
        return
    end
    local scripts = if type(snap.scripts) == "table" then snap.scripts else {}
    table.sort(scripts, function(a: any, b: any): boolean
        return (tonumber(a.max_ms) or 0) > (tonumber(b.max_ms) or 0)
    end)
    local parts: { string } = {
        string.format("luau total max %.1f ms avg %.1f", tonumber(snap.total_max_ms) or 0, tonumber(snap.total_avg_ms) or 0),
    }
    for _, s in ipairs(scripts) do
        if type(s) == "table" then
            local name = string.gsub(tostring(s.name or "?"), "^.*[/\\]", "")
            name = string.gsub(name, "%.luau$", "")
            table.insert(parts, string.format("%s max %.1f avg %.2f", name, tonumber(s.max_ms) or 0, tonumber(s.avg_ms) or 0))
        end
    end
    vise.log(string.format("storm_perf: %.0f s: %s", SUMMARY_S, table.concat(parts, " | ")))
    if type(perf.reset) == "function" then
        pcall(perf.reset)
    end
end

return P
