// twitch_irc.hpp: IRC line parsing and JSON building for storm_twitch.
// Platform independent (no sockets, no VISE) so it can be unit-tested on Linux.
//
// Handles Twitch's IRCv3 message tags (twitch.tv/tags), PRIVMSG chat lines
// USERNOTICE events (subs, resubs, gift subs, raids) and moderation
// (CLEARMSG / CLEARCHAT).
#pragma once

#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace twitch {

// Longest chat text forwarded to the game (bytes, cut on a UTF-8 boundary).
// Twitch allows 500 characters; 1024 bytes covers that for most scripts.
constexpr std::size_t kMaxTextBytes = 1024;
constexpr std::size_t kMaxNameBytes = 64;
constexpr std::size_t kMaxBadgeBytes = 256;

struct IrcMessage {
    std::vector<std::pair<std::string, std::string>> tags; // values unescaped
    std::string prefix;                                    // without ':'
    std::string command;                                   // e.g. PRIVMSG, 001
    std::vector<std::string> params;                       // trailing is last
    bool has_trailing = false;

    const std::string* tag(std::string_view key) const
    {
        for (const auto& kv : tags)
            if (kv.first == key)
                return &kv.second;
        return nullptr;
    }
    std::string tag_or(std::string_view key, std::string_view fallback = {}) const
    {
        const std::string* v = tag(key);
        return v ? *v : std::string(fallback);
    }
    const std::string& param(std::size_t i) const
    {
        static const std::string empty;
        return i < params.size() ? params[i] : empty;
    }
};

// IRCv3 tag value unescaping: \: -> ';', \s -> ' ', \\ -> '\', \r -> CR,
// \n -> LF, any other \x -> x, a lone trailing backslash is dropped.
inline std::string unescape_tag(std::string_view v)
{
    std::string out;
    out.reserve(v.size());
    for (std::size_t i = 0; i < v.size(); ++i) {
        char c = v[i];
        if (c != '\\') {
            out.push_back(c);
            continue;
        }
        if (i + 1 >= v.size())
            break;
        char n = v[++i];
        switch (n) {
        case ':': out.push_back(';'); break;
        case 's': out.push_back(' '); break;
        case '\\': out.push_back('\\'); break;
        case 'r': out.push_back('\r'); break;
        case 'n': out.push_back('\n'); break;
        default: out.push_back(n); break;
        }
    }
    return out;
}

// Parses one IRC line (without CR/LF). Returns false for an empty or
// malformed line.
inline bool parse_line(std::string_view line, IrcMessage& m)
{
    m = IrcMessage{};
    while (!line.empty() && (line.back() == '\r' || line.back() == '\n'))
        line.remove_suffix(1);
    std::size_t p = 0;
    auto skip_spaces = [&] {
        while (p < line.size() && line[p] == ' ')
            ++p;
    };
    skip_spaces();
    if (p < line.size() && line[p] == '@') {
        std::size_t end = line.find(' ', p);
        if (end == std::string_view::npos)
            return false;
        std::string_view tags = line.substr(p + 1, end - p - 1);
        std::size_t s = 0;
        while (s <= tags.size()) {
            std::size_t semi = tags.find(';', s);
            if (semi == std::string_view::npos)
                semi = tags.size();
            std::string_view kv = tags.substr(s, semi - s);
            if (!kv.empty()) {
                std::size_t eq = kv.find('=');
                if (eq == std::string_view::npos)
                    m.tags.emplace_back(std::string(kv), std::string());
                else
                    m.tags.emplace_back(std::string(kv.substr(0, eq)), unescape_tag(kv.substr(eq + 1)));
            }
            s = semi + 1;
        }
        p = end;
        skip_spaces();
    }
    if (p < line.size() && line[p] == ':') {
        std::size_t end = line.find(' ', p);
        if (end == std::string_view::npos)
            return false;
        m.prefix = std::string(line.substr(p + 1, end - p - 1));
        p = end;
        skip_spaces();
    }
    {
        std::size_t end = line.find(' ', p);
        if (end == std::string_view::npos)
            end = line.size();
        m.command = std::string(line.substr(p, end - p));
        p = end;
    }
    if (m.command.empty())
        return false;
    while (p < line.size()) {
        skip_spaces();
        if (p >= line.size())
            break;
        if (line[p] == ':') {
            m.params.emplace_back(line.substr(p + 1));
            m.has_trailing = true;
            break;
        }
        std::size_t end = line.find(' ', p);
        if (end == std::string_view::npos)
            end = line.size();
        m.params.emplace_back(line.substr(p, end - p));
        p = end;
    }
    return true;
}

// "nick!user@host" -> "nick"
inline std::string nick_from_prefix(std::string_view prefix)
{
    std::size_t bang = prefix.find('!');
    std::size_t at = prefix.find('@');
    std::size_t end = bang < at ? bang : at;
    if (end == std::string_view::npos)
        end = prefix.size();
    return std::string(prefix.substr(0, end));
}

// Length of the valid UTF-8 sequence starting at s[i], or 0 if invalid.
inline std::size_t utf8_seq_len(std::string_view s, std::size_t i)
{
    const auto b = [&](std::size_t k) { return static_cast<unsigned char>(s[k]); };
    unsigned char c = b(i);
    if (c < 0x80)
        return 1;
    std::size_t n;
    uint32_t cp;
    if ((c & 0xE0) == 0xC0) { n = 2; cp = c & 0x1F; }
    else if ((c & 0xF0) == 0xE0) { n = 3; cp = c & 0x0F; }
    else if ((c & 0xF8) == 0xF0) { n = 4; cp = c & 0x07; }
    else return 0;
    if (i + n > s.size())
        return 0;
    for (std::size_t k = 1; k < n; ++k) {
        if ((b(i + k) & 0xC0) != 0x80)
            return 0;
        cp = (cp << 6) | (b(i + k) & 0x3F);
    }
    if ((n == 2 && cp < 0x80) || (n == 3 && cp < 0x800) || (n == 4 && cp < 0x10000) ||
        cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF))
        return 0;
    return n;
}

// Appends s as a JSON string literal (with quotes). Invalid UTF-8 bytes become
// '?', control characters become spaces, and the content is cut to at most
// max_bytes of input on a character boundary.
inline void json_string(std::string& out, std::string_view s, std::size_t max_bytes)
{
    out.push_back('"');
    std::size_t used = 0;
    for (std::size_t i = 0; i < s.size();) {
        std::size_t n = utf8_seq_len(s, i);
        if (n == 0) {
            if (used + 1 > max_bytes)
                break;
            out.push_back('?');
            ++used;
            ++i;
            continue;
        }
        if (used + n > max_bytes)
            break;
        if (n == 1) {
            unsigned char c = static_cast<unsigned char>(s[i]);
            if (c == '"') out += "\\\"";
            else if (c == '\\') out += "\\\\";
            else if (c < 0x20 || c == 0x7F) out.push_back(' ');
            else out.push_back(static_cast<char>(c));
        } else {
            out.append(s.data() + i, n);
        }
        used += n;
        i += n;
    }
    out.push_back('"');
}

inline long long to_int(const std::string& s)
{
    if (s.empty())
        return 0;
    char* end = nullptr;
    long long v = std::strtoll(s.c_str(), &end, 10);
    if (v < 0)
        v = 0;
    if (v > 2000000000LL)
        v = 2000000000LL;
    return v;
}

inline bool has_badge(const std::string& badges, std::string_view name)
{
    std::size_t s = 0;
    while (s < badges.size()) {
        std::size_t comma = badges.find(',', s);
        if (comma == std::string::npos)
            comma = badges.size();
        std::string_view item(badges.data() + s, comma - s);
        std::size_t slash = item.find('/');
        if (item.substr(0, slash) == name)
            return true;
        s = comma + 1;
    }
    return false;
}

inline bool valid_color(const std::string& c)
{
    if (c.size() != 7 || c[0] != '#')
        return false;
    for (std::size_t i = 1; i < 7; ++i) {
        char h = c[i];
        if (!((h >= '0' && h <= '9') || (h >= 'a' && h <= 'f') || (h >= 'A' && h <= 'F')))
            return false;
    }
    return true;
}

// Strips "\x01ACTION ...\x01" (/me). Sets *action when it was one.
inline std::string strip_action(std::string text, bool* action)
{
    *action = false;
    static const std::string kAction = "\x01" "ACTION ";
    if (text.size() >= kAction.size() && text.compare(0, kAction.size(), kAction) == 0) {
        text.erase(0, kAction.size());
        if (!text.empty() && text.back() == '\x01')
            text.pop_back();
        *action = true;
    }
    return text;
}

inline std::string channel_of(const IrcMessage& m)
{
    std::string c = m.param(0);
    if (!c.empty() && c[0] == '#')
        c.erase(0, 1);
    return c;
}

// PRIVMSG -> twitch:chat payload. Returns false if not a chat line.
inline bool build_chat_json(const IrcMessage& m, std::string& out)
{
    if (m.command != "PRIVMSG" || m.params.size() < 2)
        return false;
    std::string user = m.tag_or("display-name");
    if (user.empty())
        user = nick_from_prefix(m.prefix);
    std::string color = m.tag_or("color");
    if (!valid_color(color))
        color.clear();
    bool action = false;
    std::string text = strip_action(m.params.back(), &action);
    std::string badges = m.tag_or("badges");
    bool broadcaster = has_badge(badges, "broadcaster");
    bool mod = m.tag_or("mod") == "1";
    bool sub = m.tag_or("subscriber") == "1" || has_badge(badges, "subscriber") || has_badge(badges, "founder");

    out.clear();
    out += "{\"user\":";
    json_string(out, user, kMaxNameBytes);
    out += ",\"color\":";
    json_string(out, color, 7);
    out += ",\"text\":";
    json_string(out, text, kMaxTextBytes);
    out += ",\"bits\":" + std::to_string(to_int(m.tag_or("bits")));
    out += std::string(",\"mod\":") + (mod ? "true" : "false");
    out += std::string(",\"sub\":") + (sub ? "true" : "false");
    out += std::string(",\"broadcaster\":") + (broadcaster ? "true" : "false");
    out += std::string(",\"me\":") + (action ? "true" : "false");
    out += ",\"badges\":";
    json_string(out, badges, kMaxBadgeBytes);
    out += ",\"channel\":";
    json_string(out, channel_of(m), kMaxNameBytes);
    // Ids so moderation (CLEARMSG / CLEARCHAT) can remove the line later.
    out += ",\"id\":";
    json_string(out, m.tag_or("id"), kMaxNameBytes);
    out += ",\"login\":";
    json_string(out, nick_from_prefix(m.prefix), kMaxNameBytes);
    out += ",\"user_id\":";
    json_string(out, m.tag_or("user-id"), kMaxNameBytes);
    out += "}";
    return true;
}

// CLEARMSG / CLEARCHAT -> twitch:clear payload, so lines a moderator removed
// on Twitch disappear in game too:
//   {"kind":"message","id","login"}           one message deleted
//   {"kind":"user","login","user_id","duration"} timeout (duration s) or ban (0)
//   {"kind":"all"}                            /clear
inline bool build_clear_json(const IrcMessage& m, std::string& out)
{
    out.clear();
    if (m.command == "CLEARMSG") {
        out += "{\"kind\":\"message\",\"id\":";
        json_string(out, m.tag_or("target-msg-id"), kMaxNameBytes);
        out += ",\"login\":";
        json_string(out, m.tag_or("login"), kMaxNameBytes);
        out += "}";
        return true;
    }
    if (m.command == "CLEARCHAT") {
        if (m.has_trailing && m.params.size() >= 2 && !m.params.back().empty()) {
            out += "{\"kind\":\"user\",\"login\":";
            json_string(out, m.params.back(), kMaxNameBytes);
            out += ",\"user_id\":";
            json_string(out, m.tag_or("target-user-id"), kMaxNameBytes);
            out += ",\"duration\":" + std::to_string(to_int(m.tag_or("ban-duration")));
            out += "}";
        } else {
            out += "{\"kind\":\"all\"}";
        }
        return true;
    }
    return false;
}

// USERNOTICE -> twitch:event payload. Returns false if not a USERNOTICE.
inline bool build_event_json(const IrcMessage& m, std::string& out)
{
    if (m.command != "USERNOTICE")
        return false;
    const std::string msg_id = m.tag_or("msg-id");
    std::string kind = "other";
    if (msg_id == "sub") kind = "sub";
    else if (msg_id == "resub") kind = "resub";
    else if (msg_id == "subgift" || msg_id == "submysterygift" || msg_id == "anonsubgift" ||
             msg_id == "anonsubmysterygift")
        kind = "subgift";
    else if (msg_id == "raid") kind = "raid";

    std::string user = m.tag_or("display-name");
    if (kind == "raid") {
        std::string raider = m.tag_or("msg-param-displayName");
        if (!raider.empty())
            user = raider;
    }
    if (user.empty())
        user = m.tag_or("login");
    std::string message = m.params.size() >= 2 && m.has_trailing ? m.params.back() : std::string();
    std::string system = m.tag_or("system-msg");
    std::string text = !system.empty() ? system : message;

    long long months = to_int(m.tag_or("msg-param-cumulative-months"));
    if (months == 0)
        months = to_int(m.tag_or("msg-param-months"));
    long long viewers = to_int(m.tag_or("msg-param-viewerCount"));
    long long count = to_int(m.tag_or("msg-param-mass-gift-count"));

    out.clear();
    out += "{\"kind\":";
    json_string(out, kind, 16);
    out += ",\"msg_id\":";
    json_string(out, msg_id, 48);
    out += ",\"user\":";
    json_string(out, user, kMaxNameBytes);
    out += ",\"text\":";
    json_string(out, text, kMaxTextBytes);
    out += ",\"message\":";
    json_string(out, message, kMaxTextBytes);
    out += ",\"recipient\":";
    json_string(out, m.tag_or("msg-param-recipient-display-name"), kMaxNameBytes);
    out += ",\"months\":" + std::to_string(months);
    out += ",\"viewers\":" + std::to_string(viewers);
    out += ",\"count\":" + std::to_string(count);
    out += ",\"plan\":";
    json_string(out, m.tag_or("msg-param-sub-plan"), 16);
    out += "}";
    return true;
}

inline std::string build_status_json(std::string_view state, std::string_view channel, std::string_view reason)
{
    std::string out = "{\"state\":";
    json_string(out, state, 32);
    out += ",\"channel\":";
    json_string(out, channel, kMaxNameBytes);
    out += ",\"reason\":";
    json_string(out, reason, 200);
    out += "}";
    return out;
}

// Normalises what a streamer types as their channel: "#Name", "Name",
// "https://www.twitch.tv/Name" all become "name". Returns "" if invalid
// (Twitch logins are 1..25 of a-z, 0-9, _).
inline std::string normalize_channel(std::string_view in)
{
    std::string s(in);
    for (auto& ch : s)
        if (ch >= 'A' && ch <= 'Z')
            ch = static_cast<char>(ch - 'A' + 'a');
    std::size_t tv = s.find("twitch.tv/");
    if (tv != std::string::npos)
        s.erase(0, tv + 10);
    while (!s.empty() && (s.front() == '#' || s.front() == '@' || s.front() == ' '))
        s.erase(0, 1);
    std::size_t cut = s.find_first_of("/?#");
    if (cut != std::string::npos)
        s.erase(cut);
    if (s.empty() || s.size() > 25)
        return std::string();
    for (char ch : s)
        if (!((ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '_'))
            return std::string();
    return s;
}

// Splits a receive buffer into complete lines. Leftover partial data stays in
// buf. A line longer than max_line is discarded (protects memory).
template <class Fn>
inline void drain_lines(std::string& buf, std::size_t max_line, Fn&& fn)
{
    std::size_t start = 0;
    for (;;) {
        std::size_t nl = buf.find('\n', start);
        if (nl == std::string::npos)
            break;
        std::size_t end = nl;
        if (end > start && buf[end - 1] == '\r')
            --end;
        if (end > start)
            fn(std::string_view(buf.data() + start, end - start));
        start = nl + 1;
    }
    buf.erase(0, start);
    if (buf.size() > max_line)
        buf.clear();
}

} // namespace twitch
