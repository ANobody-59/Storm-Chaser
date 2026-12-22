// storm_twitch.asi: read-only Twitch chat bridge for the Storm Chaser mod (VISE plugin).
//
// Connects anonymously (justinfanNNNNN, no OAuth) to Twitch IRC on its own
// thread, joins the channel named in storm_twitch.ini (next to this .asi) and
// hands chat to Luau scripts over the VISE host event bus:
//
//   twitch:chat   {"user","color","text","bits","mod","sub","broadcaster","me","badges","channel",
//                  "id","login","user_id"}
//   twitch:event  {"kind":"sub|resub|subgift|raid|other","msg_id","user","text","message",
//                  "recipient","months","viewers","count","plan"}
//   twitch:clear  {"kind":"message","id","login"} | {"kind":"user","login","user_id","duration"}
//                 | {"kind":"all"}   (a moderator deleted a message, timed out / banned someone,
//                 or cleared chat)
//   twitch:status {"state":"connecting|connected|joined|disconnected|disabled","channel","reason"}
//
// Threading: the socket thread never calls the host. It queues log lines and
// events under a mutex; a tick callback (script thread) drains the queue and
// calls host->log / host->emit_event. If the host offers no tick, events are
// emitted straight from the socket thread, which docs/abi.md allows
// ("emit_event ... Safe from any thread").
//
// Build: see README.md (CMake + MSVC; CI builds and signs official releases).

#include <vise.h>

#include "twitch_irc.hpp"

#include <atomic>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <deque>
#include <string>
#include <string_view>
#include <vector>

#ifdef _WIN32
#  ifndef WIN32_LEAN_AND_MEAN
#    define WIN32_LEAN_AND_MEAN
#  endif
#  ifndef NOMINMAX
#    define NOMINMAX
#  endif
#  include <winsock2.h>
#  include <ws2tcpip.h>
#  include <windows.h>
#else
#  include <arpa/inet.h>
#  include <cerrno>
#  include <cstdlib>
#  include <fcntl.h>
#  include <netdb.h>
#  include <netinet/in.h>
#  include <pthread.h>
#  include <sys/select.h>
#  include <sys/socket.h>
#  include <sys/time.h>
#  include <time.h>
#  include <unistd.h>
#endif

namespace {

// ---------------------------------------------------------------------------
// Small portability shim (Win32 / POSIX)
// ---------------------------------------------------------------------------
#ifdef _WIN32
using sock_t = SOCKET;
constexpr sock_t kBadSock = INVALID_SOCKET;
inline void sock_close(sock_t s) { closesocket(s); }
inline int sock_err() { return WSAGetLastError(); }
inline bool would_block(int e) { return e == WSAEWOULDBLOCK || e == WSAEINPROGRESS || e == WSAEINTR; }
inline bool set_nonblocking(sock_t s)
{
    u_long on = 1;
    return ioctlsocket(s, FIONBIO, &on) == 0;
}
inline uint64_t now_ms() { return GetTickCount64(); }
inline void sleep_ms(unsigned ms) { Sleep(ms); }
constexpr int kSendFlags = 0;

struct Mutex {
    CRITICAL_SECTION cs;
    Mutex() { InitializeCriticalSection(&cs); }
    ~Mutex() { DeleteCriticalSection(&cs); }
    void lock() { EnterCriticalSection(&cs); }
    void unlock() { LeaveCriticalSection(&cs); }
};
#else
using sock_t = int;
constexpr sock_t kBadSock = -1;
inline void sock_close(sock_t s) { ::close(s); }
inline int sock_err() { return errno; }
inline bool would_block(int e) { return e == EWOULDBLOCK || e == EAGAIN || e == EINPROGRESS || e == EINTR; }
inline bool set_nonblocking(sock_t s)
{
    int fl = fcntl(s, F_GETFL, 0);
    return fl >= 0 && fcntl(s, F_SETFL, fl | O_NONBLOCK) == 0;
}
inline uint64_t now_ms()
{
    timespec ts{};
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return static_cast<uint64_t>(ts.tv_sec) * 1000u + static_cast<uint64_t>(ts.tv_nsec) / 1000000u;
}
inline void sleep_ms(unsigned ms) { usleep(ms * 1000u); }
constexpr int kSendFlags = MSG_NOSIGNAL;

struct Mutex {
    pthread_mutex_t m;
    Mutex() { pthread_mutex_init(&m, nullptr); }
    ~Mutex() { pthread_mutex_destroy(&m); }
    void lock() { pthread_mutex_lock(&m); }
    void unlock() { pthread_mutex_unlock(&m); }
};
#endif

struct Lock {
    Mutex& m;
    explicit Lock(Mutex& mm) : m(mm) { m.lock(); }
    ~Lock() { m.unlock(); }
};

// ---------------------------------------------------------------------------
// Config
// ---------------------------------------------------------------------------
struct Config {
    bool enabled = true;
    std::string channel;             // normalised login, "" = not set
    std::string channel_raw;         // as written in the ini
    std::string server = "irc.chat.twitch.tv";
    int port = 6667;
    bool log_chat = false;           // copy every chat line into vise.log
};

std::string trim(std::string s)
{
    const char* ws = " \t\r\n";
    std::size_t a = s.find_first_not_of(ws);
    if (a == std::string::npos)
        return std::string();
    std::size_t b = s.find_last_not_of(ws);
    return s.substr(a, b - a + 1);
}

std::string lower(std::string s)
{
    for (auto& c : s)
        if (c >= 'A' && c <= 'Z')
            c = static_cast<char>(c - 'A' + 'a');
    return s;
}

bool truthy(const std::string& v)
{
    std::string l = lower(v);
    return l == "1" || l == "true" || l == "yes" || l == "on";
}

void parse_ini(const std::string& text, Config& cfg)
{
    std::string section;
    std::size_t s = 0;
    while (s < text.size()) {
        std::size_t e = text.find('\n', s);
        if (e == std::string::npos)
            e = text.size();
        std::string line = trim(text.substr(s, e - s));
        s = e + 1;
        if (line.empty() || line[0] == ';' || line[0] == '#')
            continue;
        if (line.size() >= 3 && static_cast<unsigned char>(line[0]) == 0xEF) // UTF-8 BOM
            line = trim(line.substr(3));
        if (!line.empty() && line[0] == '[') {
            std::size_t close = line.find(']');
            section = lower(trim(line.substr(1, close == std::string::npos ? std::string::npos : close - 1)));
            continue;
        }
        std::size_t eq = line.find('=');
        if (eq == std::string::npos)
            continue;
        if (!section.empty() && section != "twitch")
            continue;
        std::string key = lower(trim(line.substr(0, eq)));
        std::string val = trim(line.substr(eq + 1));
        // Allow a trailing " ; comment" after a value.
        std::size_t sc = val.find(" ;");
        if (sc != std::string::npos)
            val = trim(val.substr(0, sc));
        if (val.size() >= 2 && val.front() == '"' && val.back() == '"')
            val = val.substr(1, val.size() - 2);
        if (key == "channel") {
            cfg.channel_raw = val;
            cfg.channel = twitch::normalize_channel(val);
        } else if (key == "enabled") {
            cfg.enabled = truthy(val);
        } else if (key == "server") {
            if (!val.empty())
                cfg.server = val;
        } else if (key == "port") {
            int p = std::atoi(val.c_str());
            if (p > 0 && p < 65536)
                cfg.port = p;
        } else if (key == "log_chat") {
            cfg.log_chat = truthy(val);
        }
    }
}

const char kIniTemplate[] =
    "; Storm Chaser - Twitch chat bridge (storm_twitch.asi)\r\n"
    "; Put your Twitch channel name below (the part after twitch.tv/), save,\r\n"
    "; and restart the game. Read-only: no login or token is needed.\r\n"
    "[twitch]\r\n"
    "channel = yourchannelname\r\n"
    "enabled = true\r\n"
    "; log_chat = true copies every chat line into vise.log\r\n"
    "log_chat = false\r\n";

// ---------------------------------------------------------------------------
// Plugin state
// ---------------------------------------------------------------------------
struct Pending {
    bool is_log = false;
    vise_log_level_t level = VISE_LOG_INFO;
    std::string name;    // event name
    std::string text;    // log text or JSON payload
};

constexpr std::size_t kMaxQueue = 300;    // pending items (oldest chat dropped first)
constexpr std::size_t kDrainPerTick = 24; // at most this many emits per tick

const vise_host_api_v1* g_host = nullptr;
vise_handle_t g_tick{};
bool g_tick_mode = false;
Mutex* g_mu = nullptr;                // heap: never destroyed while a thread may use it
std::deque<Pending>* g_queue = nullptr;
bool g_alive = false;                 // guarded by g_mu; false once shutdown began
std::size_t g_dropped = 0;            // guarded by g_mu
std::atomic<bool> g_stop{false};
Config g_cfg;
std::string g_dir;                    // plugin directory (UTF-8), for messages

#ifdef _WIN32
HANDLE g_thread = nullptr;
#else
pthread_t g_thread{};
bool g_thread_started = false;
#endif

void host_log_now(vise_log_level_t level, const std::string& msg)
{
    if (!g_host || !g_host->log)
        return;
    std::string line = "storm_twitch: " + msg;
    vise_str_view_t v{line.data(), line.size()};
    g_host->log(g_host->ctx, level, v);
}

void host_emit_now(const std::string& name, const std::string& payload)
{
    if (!g_host || !g_host->emit_event)
        return;
    std::string p = payload;
    if (p.size() > VISE_EVENT_MAX_PAYLOAD_BYTES) // never happens with our caps; keep valid anyway
        p = "{}";
    vise_str_view_t n{name.data(), name.size()};
    vise_str_view_t v{p.data(), p.size()};
    (void)g_host->emit_event(g_host->ctx, n, v, VISE_EVENT_EMIT_DEFERRED);
}

// Called from the socket thread (and from init). Never calls the host while in
// tick mode.
void post(Pending&& item)
{
    if (!g_mu)
        return;
    Lock lk(*g_mu);
    if (!g_alive)
        return;
    if (!g_tick_mode) {
        if (item.is_log)
            host_log_now(item.level, item.text);
        else
            host_emit_now(item.name, item.text);
        return;
    }
    if (g_queue->size() >= kMaxQueue) {
        bool dropped = false;
        for (auto it = g_queue->begin(); it != g_queue->end(); ++it) {
            if (!it->is_log && it->name == "twitch:chat") {
                g_queue->erase(it);
                dropped = true;
                break;
            }
        }
        if (!dropped)
            g_queue->pop_front();
        ++g_dropped;
    }
    g_queue->push_back(std::move(item));
}

void post_log(vise_log_level_t level, std::string msg)
{
    Pending p;
    p.is_log = true;
    p.level = level;
    p.text = std::move(msg);
    post(std::move(p));
}

void post_event(const char* name, std::string payload)
{
    Pending p;
    p.name = name;
    p.text = std::move(payload);
    post(std::move(p));
}

void post_status(const char* state, const std::string& reason = std::string())
{
    post_event("twitch:status", twitch::build_status_json(state, g_cfg.channel, reason));
}

void VISE_CALL on_tick(void*, double)
{
    Pending batch[kDrainPerTick];
    std::size_t n = 0;
    std::size_t dropped = 0;
    {
        Lock lk(*g_mu);
        if (!g_alive)
            return;
        while (n < kDrainPerTick && !g_queue->empty()) {
            batch[n++] = std::move(g_queue->front());
            g_queue->pop_front();
        }
        dropped = g_dropped;
        g_dropped = 0;
    }
    if (dropped)
        host_log_now(VISE_LOG_WARN, "chat is busier than the game can show; skipped " + std::to_string(dropped) + " message(s)");
    for (std::size_t i = 0; i < n; ++i) {
        if (batch[i].is_log)
            host_log_now(batch[i].level, batch[i].text);
        else
            host_emit_now(batch[i].name, batch[i].text);
    }
}

// ---------------------------------------------------------------------------
// Networking (socket thread)
// ---------------------------------------------------------------------------
bool wait_or_stop(unsigned ms)
{
    uint64_t end = now_ms() + ms;
    while (!g_stop.load()) {
        uint64_t t = now_ms();
        if (t >= end)
            return true;
        uint64_t left = end - t;
        sleep_ms(static_cast<unsigned>(left < 100 ? left : 100));
    }
    return false;
}

// select() on one socket for up to ms. Returns >0 ready, 0 timeout, <0 error.
int wait_sock(sock_t s, bool for_write, unsigned ms, bool* failed = nullptr)
{
    fd_set rs, ws, es;
    FD_ZERO(&rs);
    FD_ZERO(&ws);
    FD_ZERO(&es);
    if (for_write)
        FD_SET(s, &ws);
    else
        FD_SET(s, &rs);
    FD_SET(s, &es);
    timeval tv;
    tv.tv_sec = static_cast<long>(ms / 1000u);
    tv.tv_usec = static_cast<long>((ms % 1000u) * 1000u);
#ifdef _WIN32
    int r = select(0, &rs, &ws, &es, &tv);
#else
    int r = select(s + 1, &rs, &ws, &es, &tv);
#endif
    if (failed)
        *failed = r > 0 && FD_ISSET(s, &es);
    return r;
}

sock_t connect_to(const std::string& host, int port, std::string& err)
{
    addrinfo hints{};
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;
    hints.ai_protocol = IPPROTO_TCP;
    addrinfo* res = nullptr;
    std::string port_s = std::to_string(port);
    int gai = getaddrinfo(host.c_str(), port_s.c_str(), &hints, &res);
    if (gai != 0 || !res) {
        err = "could not look up " + host + " (no internet?)";
        return kBadSock;
    }
    sock_t out = kBadSock;
    err = "could not connect to " + host + ":" + port_s;
    for (addrinfo* ai = res; ai && out == kBadSock && !g_stop.load(); ai = ai->ai_next) {
        sock_t s = socket(ai->ai_family, ai->ai_socktype, ai->ai_protocol);
        if (s == kBadSock)
            continue;
        if (!set_nonblocking(s)) {
            sock_close(s);
            continue;
        }
        int r = connect(s, ai->ai_addr, static_cast<int>(ai->ai_addrlen));
        if (r != 0 && !would_block(sock_err())) {
            sock_close(s);
            continue;
        }
        bool ok = r == 0;
        uint64_t deadline = now_ms() + 10000;
        while (!ok && !g_stop.load() && now_ms() < deadline) {
            bool failed = false;
            int w = wait_sock(s, true, 250, &failed);
            if (w < 0 || failed)
                break;
            if (w > 0) {
                int so = 0;
#ifdef _WIN32
                int len = sizeof(so);
                getsockopt(s, SOL_SOCKET, SO_ERROR, reinterpret_cast<char*>(&so), &len);
#else
                socklen_t len = sizeof(so);
                getsockopt(s, SOL_SOCKET, SO_ERROR, &so, &len);
#endif
                if (so == 0)
                    ok = true;
                break;
            }
        }
        if (ok)
            out = s;
        else
            sock_close(s);
    }
    freeaddrinfo(res);
    return out;
}

bool send_all(sock_t s, const std::string& data)
{
    std::size_t off = 0;
    uint64_t deadline = now_ms() + 5000;
    while (off < data.size()) {
        if (g_stop.load() || now_ms() > deadline)
            return false;
        int n = send(s, data.data() + off, static_cast<int>(data.size() - off), kSendFlags);
        if (n > 0) {
            off += static_cast<std::size_t>(n);
            continue;
        }
        if (n < 0 && would_block(sock_err())) {
            if (wait_sock(s, true, 250) < 0)
                return false;
            continue;
        }
        return false;
    }
    return true;
}

unsigned random_suffix()
{
#ifdef _WIN32
    uint64_t seed = GetTickCount64() ^ (static_cast<uint64_t>(GetCurrentProcessId()) << 16);
    LARGE_INTEGER qpc;
    QueryPerformanceCounter(&qpc);
    seed ^= static_cast<uint64_t>(qpc.QuadPart);
#else
    uint64_t seed = now_ms() ^ (static_cast<uint64_t>(getpid()) << 16);
#endif
    seed ^= seed >> 33;
    seed *= 0xff51afd7ed558ccdULL;
    seed ^= seed >> 33;
    return 10000u + static_cast<unsigned>(seed % 89999u);
}

enum class SessionEnd { stopped, dropped, reconnect_now };

// One connection, from connect to close. Returns why it ended; reason says
// what to log.
SessionEnd run_session(std::string& reason, bool& was_joined)
{
    const Config& cfg = g_cfg;
    was_joined = false;
    post_status("connecting");
    post_log(VISE_LOG_INFO, "connecting to " + cfg.server + ":" + std::to_string(cfg.port) + " for #" + cfg.channel);

    std::string err;
    sock_t s = connect_to(cfg.server, cfg.port, err);
    if (s == kBadSock) {
        reason = g_stop.load() ? "shutting down" : err;
        return g_stop.load() ? SessionEnd::stopped : SessionEnd::dropped;
    }

    const std::string nick = "justinfan" + std::to_string(random_suffix());
    if (!send_all(s, "CAP REQ :twitch.tv/tags twitch.tv/commands\r\nPASS SCHMOOPIIE\r\nNICK " + nick + "\r\n")) {
        sock_close(s);
        reason = "could not send login";
        return g_stop.load() ? SessionEnd::stopped : SessionEnd::dropped;
    }

    std::string buf;
    buf.reserve(16384);
    uint64_t last_rx = now_ms();
    uint64_t join_sent_at = 0;
    bool ping_sent = false;
    bool connected = false;
    bool warned_join = false;
    uint64_t last_status_at = 0;
    SessionEnd end = SessionEnd::dropped;
    reason.clear();
    char rbuf[8192];

    while (reason.empty()) {
        if (g_stop.load()) {
            reason = "shutting down";
            end = SessionEnd::stopped;
            break;
        }
        uint64_t now = now_ms();
        // Twitch PINGs about every 5 minutes. If it goes quiet, ask once,
        // then give up and reconnect.
        if (!ping_sent && now - last_rx > 330000) {
            ping_sent = true;
            if (!send_all(s, "PING :tmi.twitch.tv\r\n"))
                reason = "send failed";
        } else if (now - last_rx > 400000) {
            reason = "connection timed out";
        }
        // Repeat "joined" now and then so a script that hot-reloaded learns
        // the state without waiting for a reconnect.
        if (was_joined && now - last_status_at > 15000) {
            last_status_at = now;
            post_status("joined");
        }
        if (connected && !was_joined && join_sent_at && !warned_join && now - join_sent_at > 15000) {
            warned_join = true;
            post_log(VISE_LOG_WARN, "no reply to JOIN #" + cfg.channel + " after 15 s; is the channel name right?");
        }
        if (!reason.empty())
            break;

        int w = wait_sock(s, false, 250);
        if (w < 0) {
            reason = "socket error";
            break;
        }
        if (w == 0)
            continue;
        int n = recv(s, rbuf, static_cast<int>(sizeof(rbuf)), 0);
        if (n == 0) {
            reason = "server closed the connection";
            break;
        }
        if (n < 0) {
            if (would_block(sock_err()))
                continue;
            reason = "connection lost";
            break;
        }
        last_rx = now_ms();
        ping_sent = false;
        buf.append(rbuf, static_cast<std::size_t>(n));

        twitch::drain_lines(buf, 16384, [&](std::string_view line) {
            if (!reason.empty())
                return;
            twitch::IrcMessage m;
            if (!twitch::parse_line(line, m))
                return;
            const std::string& c = m.command;
            if (c == "PING") {
                std::string arg = m.params.empty() ? std::string("tmi.twitch.tv") : m.params.back();
                if (!send_all(s, "PONG :" + arg + "\r\n"))
                    reason = "send failed";
            } else if (c == "001") {
                connected = true;
                post_status("connected");
                post_log(VISE_LOG_INFO, "connected as " + nick + " (read-only); joining #" + cfg.channel);
                join_sent_at = now_ms();
                if (!send_all(s, "JOIN #" + cfg.channel + "\r\n"))
                    reason = "send failed";
            } else if (c == "JOIN" || c == "ROOMSTATE") {
                bool ours = c == "ROOMSTATE" || twitch::nick_from_prefix(m.prefix) == nick;
                if (ours && !was_joined && twitch::channel_of(m) == cfg.channel) {
                    was_joined = true;
                    last_status_at = now_ms();
                    post_status("joined");
                    post_log(VISE_LOG_INFO, "joined #" + cfg.channel + "; chat is live in game");
                }
            } else if (c == "PRIVMSG") {
                if (twitch::channel_of(m) != cfg.channel)
                    return;
                std::string json;
                if (twitch::build_chat_json(m, json)) {
                    if (cfg.log_chat) {
                        std::string who = m.tag_or("display-name");
                        if (who.empty())
                            who = twitch::nick_from_prefix(m.prefix);
                        post_log(VISE_LOG_INFO, "chat " + who + ": " + m.params.back().substr(0, 200));
                    }
                    post_event("twitch:chat", std::move(json));
                }
            } else if (c == "USERNOTICE") {
                if (twitch::channel_of(m) != cfg.channel)
                    return;
                std::string json;
                if (twitch::build_event_json(m, json)) {
                    post_log(VISE_LOG_INFO, "event " + m.tag_or("msg-id") + " from " + m.tag_or("display-name"));
                    post_event("twitch:event", std::move(json));
                }
            } else if (c == "CLEARMSG" || c == "CLEARCHAT") {
                if (twitch::channel_of(m) != cfg.channel)
                    return;
                std::string json;
                if (twitch::build_clear_json(m, json))
                    post_event("twitch:clear", std::move(json));
            } else if (c == "RECONNECT") {
                reason = "Twitch asked us to reconnect";
                end = SessionEnd::reconnect_now;
            } else if (c == "NOTICE") {
                std::string text = m.params.empty() ? std::string() : m.params.back();
                post_log(VISE_LOG_WARN, "Twitch notice: " + text.substr(0, 300));
                if (text.find("authentication failed") != std::string::npos ||
                    text.find("Improperly formatted auth") != std::string::npos)
                    reason = "Twitch refused the anonymous login";
            } else if (c == "PART") {
                if (twitch::nick_from_prefix(m.prefix) == nick)
                    reason = "removed from the channel";
            }
        });
    }
    sock_close(s);
    return end;
}

#ifdef _WIN32
DWORD WINAPI worker(LPVOID)
#else
void* worker(void*)
#endif
{
#ifdef _WIN32
    WSADATA wsa;
    if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) {
        post_log(VISE_LOG_ERROR, "Windows networking (WSAStartup) failed; Twitch chat is off");
        post_status("disconnected", "networking unavailable");
        return 0;
    }
#endif
    unsigned backoff = 1000;
    while (!g_stop.load()) {
        std::string reason;
        bool was_joined = false;
        SessionEnd end = run_session(reason, was_joined);
        if (end == SessionEnd::stopped || g_stop.load())
            break;
        if (was_joined || end == SessionEnd::reconnect_now)
            backoff = 1000;
        post_status("disconnected", reason);
        post_log(VISE_LOG_WARN, "disconnected: " + reason + "; retrying in " + std::to_string(backoff / 1000) + " s");
        if (!wait_or_stop(backoff))
            break;
        backoff = backoff >= 30000 ? 60000 : backoff * 2;
    }
#ifdef _WIN32
    WSACleanup();
#endif
    return 0;
}

// ---------------------------------------------------------------------------
// Files
// ---------------------------------------------------------------------------
#ifdef _WIN32
std::wstring g_dir_w;

std::string to_utf8(const std::wstring& w)
{
    if (w.empty())
        return std::string();
    int n = WideCharToMultiByte(CP_UTF8, 0, w.c_str(), static_cast<int>(w.size()), nullptr, 0, nullptr, nullptr);
    std::string out(static_cast<std::size_t>(n > 0 ? n : 0), '\0');
    if (n > 0)
        WideCharToMultiByte(CP_UTF8, 0, w.c_str(), static_cast<int>(w.size()), out.data(), n, nullptr, nullptr);
    return out;
}

void find_plugin_dir()
{
    HMODULE self = nullptr;
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                            reinterpret_cast<LPCWSTR>(&find_plugin_dir), &self))
        return;
    std::vector<wchar_t> path(32768);
    DWORD n = GetModuleFileNameW(self, path.data(), static_cast<DWORD>(path.size()));
    if (n == 0 || n >= path.size())
        return;
    std::wstring p(path.data(), n);
    std::size_t slash = p.find_last_of(L"\\/");
    g_dir_w = slash == std::wstring::npos ? std::wstring() : p.substr(0, slash);
    // With enable_plugin_watch = true VISE loads a shadow copy from
    // plugins\.vise-hot\; the ini lives in plugins\ itself.
    const std::wstring hot = L"\\.vise-hot";
    if (g_dir_w.size() > hot.size() &&
        _wcsicmp(g_dir_w.c_str() + g_dir_w.size() - hot.size(), hot.c_str()) == 0)
        g_dir_w.resize(g_dir_w.size() - hot.size());
    g_dir = to_utf8(g_dir_w);
}

bool read_ini(std::string& out)
{
    std::wstring path = g_dir_w + L"\\storm_twitch.ini";
    FILE* f = _wfopen(path.c_str(), L"rb");
    if (!f)
        return false;
    char tmp[4096];
    std::size_t n;
    while ((n = fread(tmp, 1, sizeof(tmp), f)) > 0 && out.size() < 65536)
        out.append(tmp, n);
    fclose(f);
    return true;
}

bool write_template_ini()
{
    std::wstring path = g_dir_w + L"\\storm_twitch.ini";
    FILE* f = _wfopen(path.c_str(), L"wbx"); // x: never overwrite
    if (!f)
        return false;
    fwrite(kIniTemplate, 1, sizeof(kIniTemplate) - 1, f);
    fclose(f);
    return true;
}
#else
void find_plugin_dir()
{
    const char* d = std::getenv("STORM_TWITCH_DIR");
    g_dir = d && *d ? d : ".";
}

bool read_ini(std::string& out)
{
    FILE* f = std::fopen((g_dir + "/storm_twitch.ini").c_str(), "rb");
    if (!f)
        return false;
    char tmp[4096];
    std::size_t n;
    while ((n = fread(tmp, 1, sizeof(tmp), f)) > 0 && out.size() < 65536)
        out.append(tmp, n);
    fclose(f);
    return true;
}

bool write_template_ini()
{
    FILE* f = std::fopen((g_dir + "/storm_twitch.ini").c_str(), "wbx");
    if (!f)
        return false;
    fwrite(kIniTemplate, 1, sizeof(kIniTemplate) - 1, f);
    fclose(f);
    return true;
}
#endif

bool host_usable(const vise_host_api_v1* host)
{
    // We need the ABI 1.3 event bus; everything later is optional.
    return host && host->abi_major == VISE_ABI_MAJOR && host->abi_minor >= 3 &&
           host->size >= offsetof(vise_host_api_v1, emit_event) + sizeof(void*) &&
           host->log && host->emit_event;
}

bool has_cap(const vise_host_api_v1* host, const char* name)
{
    if (!host->query_capability)
        return false;
    int32_t present = 0;
    vise_str_view_t v{name, std::strlen(name)};
    return host->query_capability(host->ctx, v, &present) == VISE_OK && present != 0;
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    if (!info)
        return VISE_ERR_INVALID_ARG;
    if (!host_usable(host))
        return VISE_ERR_ABI_MISMATCH;
    if (g_host)
        return VISE_ERR_ALREADY_REGISTERED;

    info->size = sizeof(vise_plugin_info_v1);
    info->abi_major = VISE_ABI_MAJOR;
    info->abi_minor = 3; // event bus; works on any host from ABI 1.3 on
    info->name = vise_str_view_t{"Storm Twitch", 12};
    info->version = vise_str_view_t{"1.0.0", 5};
    info->author = vise_str_view_t{"Storm Chaser", 12};

    g_host = host;
    if (!has_cap(host, "events")) {
        host_log_now(VISE_LOG_WARN, "this VISE has no event bus (\"events\" capability); Twitch chat is off");
        g_host = nullptr;
        return VISE_ERR_NOT_SUPPORTED;
    }

    if (!g_mu)
        g_mu = new Mutex();
    if (!g_queue)
        g_queue = new std::deque<Pending>();
    {
        Lock lk(*g_mu);
        g_alive = true;
        g_queue->clear();
        g_dropped = 0;
    }
    g_stop.store(false);
    g_cfg = Config{};

    find_plugin_dir();
    std::string ini;
    if (!read_ini(ini)) {
        bool made = write_template_ini();
        host_log_now(VISE_LOG_WARN, std::string("no storm_twitch.ini in ") + (g_dir.empty() ? "the plugins folder" : g_dir) +
                                        (made ? "; wrote a template. Set your channel in it and restart the game"
                                              : "; create one with [twitch] channel = yourname"));
        host_emit_now("twitch:status", twitch::build_status_json("disabled", "", "no storm_twitch.ini"));
        return VISE_OK; // idle
    }
    parse_ini(ini, g_cfg);
    if (!g_cfg.enabled) {
        host_log_now(VISE_LOG_INFO, "enabled = false in storm_twitch.ini; Twitch chat is off");
        host_emit_now("twitch:status", twitch::build_status_json("disabled", g_cfg.channel, "enabled = false"));
        return VISE_OK;
    }
    if (g_cfg.channel.empty() || g_cfg.channel == "yourchannelname") {
        host_log_now(VISE_LOG_WARN, "storm_twitch.ini has no valid channel (got \"" + g_cfg.channel_raw.substr(0, 60) +
                                        "\"); set channel = yourname and restart. Twitch chat is off");
        host_emit_now("twitch:status", twitch::build_status_json("disabled", "", "no channel set"));
        return VISE_OK;
    }

    g_tick_mode = false;
    if (has_cap(host, "script_tick") && host->register_tick &&
        host->register_tick(host->ctx, on_tick, nullptr, &g_tick) == VISE_OK) {
        g_tick_mode = true;
    } else {
        g_tick = vise_handle_t{};
        host_log_now(VISE_LOG_INFO, "no script tick; emitting events from the network thread");
    }

#ifdef _WIN32
    g_thread = CreateThread(nullptr, 0, worker, nullptr, 0, nullptr);
    bool started = g_thread != nullptr;
#else
    g_thread_started = pthread_create(&g_thread, nullptr, worker, nullptr) == 0;
    bool started = g_thread_started;
#endif
    if (!started) {
        host_log_now(VISE_LOG_ERROR, "could not start the network thread; Twitch chat is off");
        if (g_tick_mode && host->unregister_tick)
            host->unregister_tick(host->ctx, g_tick);
        g_tick_mode = false;
        return VISE_OK;
    }
    host_log_now(VISE_LOG_INFO, "loaded; reading Twitch chat for #" + g_cfg.channel + " (read-only, anonymous)");
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host)
{
    if (!g_host || host != g_host)
        return;
    g_stop.store(true);
    bool joined = true;
#ifdef _WIN32
    if (g_thread) {
        // The thread checks g_stop every 250 ms; only a DNS lookup can hold it longer.
        joined = WaitForSingleObject(g_thread, 5000) == WAIT_OBJECT_0;
        CloseHandle(g_thread);
        g_thread = nullptr;
    }
#else
    if (g_thread_started) {
        pthread_join(g_thread, nullptr);
        g_thread_started = false;
    }
#endif
    if (g_mu) {
        Lock lk(*g_mu);
        g_alive = false; // a straggling thread can no longer reach the host
        if (g_queue)
            g_queue->clear();
    }
    if (g_tick_mode && host->unregister_tick)
        host->unregister_tick(host->ctx, g_tick);
    g_tick = vise_handle_t{};
    g_tick_mode = false;
    host_log_now(VISE_LOG_INFO, joined ? "stopped" : "stopped (network thread still finishing a DNS lookup)");
    g_host = nullptr;
}
