-- storm_twitch.luau: real Twitch chat for the Storm Chaser mod's Snapmatic LIVE overlay.
-- Loaded with require("storm_twitch"). Needs the native plugin plugins\storm_twitch.asi,
-- which reads the chat (read-only, anonymous) and sends it over the VISE event bus:
--   "twitch:chat"   { user, color, text, bits, mod, sub, broadcaster, me, badges, channel,
--                     id, login, user_id }
--   "twitch:clear"  { kind = "message", id, login } | { kind = "user", login, user_id, duration }
--                   | { kind = "all" }   a moderator removed something on Twitch
--   "twitch:event"  { kind = "sub"|"resub"|"subgift"|"raid"|"other", user, text, message,
--                     recipient, months, viewers, count, plan }
--   "twitch:status" { state = "connecting"|"connected"|"joined"|"disconnected"|"disabled",
--                     channel, reason }
-- Without the plugin nothing arrives and status() stays "off".
--
-- API:
--   TwitchChat.poll(max)     -> { msg }   oldest first, removes them (max optional)
--   TwitchChat.events_poll() -> { event } subs / raids since the last call
--   TwitchChat.clears_poll() -> { clear } moderation since the last call (remove those
--                                         lines from anything already on screen)
--   TwitchChat.status()      -> (state, channel, reason)
--   TwitchChat.connected()   -> boolean   true while chat is live (joined)
--   TwitchChat.clear()                    drops anything queued
-- msg   = { user, color ("#RRGGBB" or ""), text, bits, mod, sub, broadcaster, me, badges, id, login }
-- clear = { kind = "message"|"user"|"all", id, login }
-- Queued messages that a moderator removes are dropped here before poll() returns them.
-- event = { kind, user, text, message, recipient, months, viewers, count, plan }

local TwitchChat = {}

local TAG = "storm_twitch: "
local MAX_MESSAGES = 60
local MAX_EVENTS = 20

local messages = {}
local events = {}
local clears = {}
local MAX_CLEARS = 40
local state = "off"
local channel = ""
local reason = ""

local function clip(v: any, max_len: number): string
    if type(v) ~= "string" then
        return ""
    end
    if #v > max_len then
        return string.sub(v, 1, max_len)
    end
    return v
end

local function whole(v: any): number
    local n = tonumber(v)
    if n == nil or n ~= n then
        return 0
    end
    return math.max(0, math.floor(n))
end

local function push(list: { any }, item: any, cap: number)
    table.insert(list, item)
    while #list > cap do
        table.remove(list, 1)
    end
end

local function on_chat(p: any)
    if type(p) ~= "table" then
        return
    end
    local text = clip(p.text, 1024)
    if text == "" then
        return
    end
    -- A chat line means we are in, even if this script missed the status
    -- (it loads after the plugin, or it hot-reloaded).
    if state ~= "joined" then
        state = "joined"
        if channel == "" then
            channel = clip(p.channel, 64)
        end
    end
    push(messages, {
        user = clip(p.user, 64),
        color = clip(p.color, 7),
        text = text,
        bits = whole(p.bits),
        mod = p.mod == true,
        sub = p.sub == true,
        broadcaster = p.broadcaster == true,
        me = p.me == true,
        badges = clip(p.badges, 256),
        id = clip(p.id, 64),
        login = string.lower(clip(p.login, 64)),
    }, MAX_MESSAGES)
end

local function on_event(p: any)
    if type(p) ~= "table" then
        return
    end
    push(events, {
        kind = clip(p.kind, 16),
        user = clip(p.user, 64),
        text = clip(p.text, 1024),
        message = clip(p.message, 1024),
        recipient = clip(p.recipient, 64),
        months = whole(p.months),
        viewers = whole(p.viewers),
        count = whole(p.count),
        plan = clip(p.plan, 16),
    }, MAX_EVENTS)
end

local function on_clear(p: any)
    if type(p) ~= "table" then
        return
    end
    local kind = clip(p.kind, 16)
    local id = clip(p.id, 64)
    local login = string.lower(clip(p.login, 64))
    if kind == "message" and id == "" then
        return
    end
    if kind == "user" and login == "" then
        return
    end
    if kind ~= "message" and kind ~= "user" and kind ~= "all" then
        return
    end
    -- Drop matching lines that haven't been shown yet.
    for i = #messages, 1, -1 do
        local m = messages[i]
        if kind == "all" or (kind == "message" and m.id == id) or (kind == "user" and m.login == login) then
            table.remove(messages, i)
        end
    end
    push(clears, { kind = kind, id = id, login = login }, MAX_CLEARS)
end

local function on_status(p: any)
    if type(p) ~= "table" then
        return
    end
    local new_state = clip(p.state, 32)
    if new_state == "" then
        return
    end
    local changed = new_state ~= state
    state = new_state
    channel = clip(p.channel, 64)
    reason = clip(p.reason, 200)
    if changed and (state == "joined" or state == "disconnected" or state == "disabled") then
        local line = TAG .. "twitch " .. state
        if channel ~= "" then
            line = line .. " #" .. channel
        end
        if reason ~= "" then
            line = line .. " (" .. reason .. ")"
        end
        vise.log(line)
    end
end

local function listen(name: string, fn: (any) -> ())
    local ok, err = pcall(vise.events.on, name, function(p: any)
        local ok2, err2 = pcall(fn, p)
        if not ok2 then
            vise.log(TAG .. name .. " handler failed: " .. tostring(err2))
        end
    end)
    if not ok then
        vise.log(TAG .. "could not listen for " .. name .. ": " .. tostring(err))
    end
end

listen("twitch:chat", on_chat)
listen("twitch:event", on_event)
listen("twitch:status", on_status)
listen("twitch:clear", on_clear)

function TwitchChat.poll(max: number?): { any }
    local out = {}
    local limit = max or #messages
    while #out < limit and #messages > 0 do
        table.insert(out, table.remove(messages, 1))
    end
    return out
end

function TwitchChat.events_poll(): { any }
    local out = events
    events = {}
    return out
end

function TwitchChat.clears_poll(): { any }
    local out = clears
    clears = {}
    return out
end

function TwitchChat.status(): (string, string, string)
    return state, channel, reason
end

function TwitchChat.connected(): boolean
    return state == "joined"
end

function TwitchChat.clear()
    table.clear(messages)
    table.clear(events)
    table.clear(clears)
end

return TwitchChat
