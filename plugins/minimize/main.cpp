// Lets apps minimize and maximize themselves, and maximized windows come back
// to their own size when you drag them away, as on Plasma.
//
// Minimize: Hyprland 0.57 ignores the request an app sends when you click the
// minimize button it draws itself (Firefox, Chrome, GNOME apps and others
// that have no Kirkshell title bar). This plugin passes that request on as
// Hyprland's "window.minimize" event, which Kirkshell's settings (hypr/
// kirkshell/session.lua) turn into a minimize, as for a click on the panel.
//
// Maximize: Kirkshell maximizes floating windows itself (hypr/kirkshell/
// windows.lua), so they stay normal windows that others can go above, and
// tells Hyprland to leave apps' own maximize requests alone. This plugin
// passes those requests on to kirkshell.app_maximize(), also the one an X11
// app makes as it opens. It gives Kirkshell hl.plugin.kirkshell.set_maximized(),
// which tells an X11 app whether it is maximized, so its own button shows the
// right state.
//
// Wayland apps are told they are maximized, always, as Hyprland does on its
// own. It has to: Hyprland 0.57 draws all of a window's picture from the
// window's corner, and leaves out where the app says its window is inside
// that picture (xdg-shell's window geometry). An app that isn't maximized
// leaves room round its window for a shadow (Chrome: 10 px), which then
// shows as a gap inside the border at the top and left, and the window is
// cut off at the right and bottom. So a Wayland app's maximize button always
// shows "restore", and asking to restore only means it was clicked: that is
// passed on as nil (maximize the window, or make it smaller again). Asking
// to be maximized is passed on as true.
//
// After one click on that button Chrome's would do nothing any more: Chrome
// remembers it was maximized before it was restored, and asks for that,
// which it is, until it hears it isn't maximized. So after a click this
// plugin tells a Wayland app it isn't maximized and, straight after that, it
// is: both go out together (see remindMaximized()), so the app takes both in
// before it draws again.
//
// Dragging: a window Kirkshell maximized has the tag "kirkshell-maximized",
// and its size from before in the tag "kirkshell-maximized:dx,dy,w,h,..."
// (see windows.lua). When a drag of it starts, it goes back to that size
// under the pointer and loses both tags; a drag of its edge (a resize) just
// makes it a normal window again.
//
// Size limits: hl.plugin.kirkshell.size_limits() gives the smallest and
// biggest size an app lets its window have, so Kirkshell doesn't stretch a
// window past what the app allows.
//
// Windows open before the rule: Hyprland only reads window rules as a window
// opens, so hl.plugin.kirkshell.take_maximize_requests() leaves the requests
// of windows already open to Kirkshell too (once the plugin is loaded, at
// login or after an update). hl.plugin.kirkshell.managed() tells Kirkshell
// whether Hyprland places and sizes a window, which X11 menus, tooltips and
// overlays do themselves.
//
// Updates: the file is named after its source, so after an update Hyprland
// unloads this one and loads the new one as it reloads its settings. Every
// listener goes in PLUGIN_EXIT.
//
// It works for Wayland and X11 (XWayland) apps alike: both kinds of window
// report their requests through their backend's stateRequest signal.
//
// Built by bin/kirkshell-titlebars for the Hyprland installed, like the
// title bars.

#define WLR_USE_UNSTABLE

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowBackend.hpp>
#include <hyprland/src/desktop/view/window/WindowFullscreenPolicy.hpp>
#include <hyprland/src/desktop/rule/windowRule/WindowRuleApplicator.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/config/shared/actions/ConfigActions.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/layout/supplementary/DragController.hpp>
#include <hyprland/src/layout/target/Target.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>

#include <lua.hpp>

#include <algorithm>
#include <charconv>
#include <cmath>
#include <cstdint>
#include <format>
#include <memory>
#include <optional>
#include <stdexcept>
#include <string>
#include <vector>

static HANDLE PHANDLE = nullptr;

static const std::string MAXIMIZED_TAG = "kirkshell-maximized";
static const std::string RECORD_PREFIX = "kirkshell-maximized:";

static std::string addressOf(const PHLWINDOW& w) {
    return std::format("0x{:x}", reinterpret_cast<uintptr_t>(w.get()));
}

// Kirkshell's Lua (hypr/kirkshell/*.lua) does the rest, as for a click on its
// title bar buttons
static void askKirkshell(const PHLWINDOW& w, std::optional<bool> want, bool initial) {
    const std::string WANT = want.has_value() ? (*want ? "true" : "false") : "nil";
    HyprlandAPI::invokeHyprctlCommand("dispatch", std::format("kirkshell.app_maximize('{}', {}, {})", addressOf(w), WANT, initial ? "true" : "false"));
}

// Is Hyprland told to leave this window's maximize requests alone (Kirkshell's
// window rule)? Only then are they passed on.
static bool maximizeLeftToKirkshell(const PHLWINDOW& w) {
    return w->fullscreenPolicy().requestSuppression().maximize;
}

// A Wayland window's xdg-shell toplevel (nothing for an X11 window)
static SP<CXDGToplevelResource> xdgToplevel(const PHLWINDOW& w) {
    if (!w || w->backend().isX11())
        return nullptr;
    const auto SURFACE = w->backend().surface();
    if (!SURFACE || !SURFACE->m_role || SURFACE->m_role->role() != SURFACE_ROLE_XDG_SHELL)
        return nullptr;
    const auto XDG = reinterpretPointerCast<CXDGSurfaceRole>(SURFACE->m_role)->m_xdgSurface.lock();
    return XDG ? XDG->m_toplevel.lock() : nullptr;
}

// Tell an X11 app whether it is maximized, through its window's properties
// (Wayland apps are always told they are: see the top)
static void tellMaximized(const PHLWINDOW& w, bool on) {
    if (w && w->backend().isX11())
        w->backend().setMaximized(on);
}

// Reminders still to go out (taken back if the plugin is unloaded first)
static std::vector<uint64_t> g_reminders;

// Tell a Wayland app it isn't maximized and then that it is, so Chrome
// forgets that it was maximized before (see the top). Hyprland sends what it
// has to tell an app once it is done with what it is doing, in turn: first
// "not maximized" (with the window's new size, once Kirkshell has changed
// it), then this plugin's turn comes, and "maximized" goes out right after.
// (Both at once would tell the app nothing: Hyprland only sends how things
// end up.)
static void remindMaximized(const PHLWINDOW& w) {
    const auto TOPLEVEL = xdgToplevel(w);
    if (!TOPLEVEL)
        return;
    TOPLEVEL->setMaximized(false);
    const WP<CXDGToplevelResource> REF = TOPLEVEL;
    const auto                     SEQ = std::make_shared<uint64_t>(0);
    *SEQ                               = g_pEventLoopManager->doLater([REF, SEQ] {
        std::erase(g_reminders, *SEQ);
        if (const auto LATER = REF.lock(); LATER)
            LATER->setMaximized(true);
    });
    g_reminders.push_back(*SEQ);
}

// The windows listened to
struct SWatched {
    PHLWINDOWREF        window;
    CHyprSignalListener listener;
};
static std::vector<SWatched> g_watched;

// Windows that asked to be maximized before they opened (X11 apps can)
static std::vector<PHLWINDOWREF> g_openMaximized;

// Windows opening and going away
static CHyprSignalListener g_onOpen, g_onOpenLate, g_onDestroy;

static void watch(PHLWINDOW window) {
    if (!window)
        return;

    std::erase_if(g_watched, [](const auto& w) { return w.window.expired(); });
    if (std::ranges::any_of(g_watched, [&](const auto& w) { return w.window.lock() == window; }))
        return;

    PHLWINDOWREF ref = window;
    g_watched.push_back({ref, window->backend().m_events.stateRequest.listen([ref](const auto& request) {
                             const auto WINDOW = ref.lock();
                             if (!WINDOW)
                                 return;

                             if (request.minimized.has_value())
                                 Event::bus()->m_events.window.minimize.emit(WINDOW, request.minimized.value());

                             if (request.maximized.has_value() && validMapped(WINDOW) && maximizeLeftToKirkshell(WINDOW)) {
                                 if (WINDOW->backend().isX11()) {
                                     // an X11 app says what it wants
                                     askKirkshell(WINDOW, request.maximized.value(), false);
                                     return;
                                 }
                                 // For a Wayland app Hyprland passes on the opposite of its own
                                 // maximize, whatever the app asked, so that is read from the
                                 // app's request itself (still there while Hyprland passes it
                                 // on). Asking to restore is a click (see the top).
                                 const auto TOPLEVEL = xdgToplevel(WINDOW);
                                 const bool CLICK    = !TOPLEVEL || TOPLEVEL->m_state.requestsMaximize != true;
                                 askKirkshell(WINDOW, CLICK ? std::nullopt : std::optional<bool>{true}, false);
                                 if (CLICK)
                                     remindMaximized(WINDOW);
                             }
                         })});
}

static PHLWINDOW windowByAddress(const char* address) {
    if (!address)
        return nullptr;
    for (const auto& w : Desktop::windowState()->windows()) {
        if (w && addressOf(w) == address)
            return w;
    }
    return nullptr;
}

// hl.plugin.kirkshell.set_maximized("0x...", true): tells an X11 app (a
// Wayland app is always told it is maximized)
static int luaSetMaximized(lua_State* L) {
    const auto WINDOW = windowByAddress(lua_tostring(L, 1));
    if (WINDOW && validMapped(WINDOW))
        tellMaximized(WINDOW, lua_toboolean(L, 2));
    return 0;
}

// hl.plugin.kirkshell.take_maximize_requests("0x..."): Hyprland leaves the
// window's maximize requests to Kirkshell (this plugin passes them on), as
// Kirkshell's window rule does for windows that open after it
static int luaTakeMaximizeRequests(lua_State* L) {
    const auto WINDOW = windowByAddress(lua_tostring(L, 1));
    if (!WINDOW)
        return 0;
    auto suppression     = WINDOW->fullscreenPolicy().requestSuppression();
    suppression.maximize = true;
    WINDOW->fullscreenPolicy().setRequestSuppression(suppression);
    return 0;
}

// hl.plugin.kirkshell.managed("0x...") -> whether Hyprland places and sizes
// the window: not an X11 menu, tooltip or overlay
static int luaManaged(lua_State* L) {
    const auto WINDOW = windowByAddress(lua_tostring(L, 1));
    lua_pushboolean(L, WINDOW && validMapped(WINDOW) && !WINDOW->backend().traits().overrideRedirect);
    return 1;
}

// hl.plugin.kirkshell.size_limits("0x...") -> min width, min height, max
// width, max height (0 for no limit); nothing for a window that isn't there.
// The app's own limits, which Hyprland keeps a floating window inside.
static int luaSizeLimits(lua_State* L) {
    const auto WINDOW = windowByAddress(lua_tostring(L, 1));
    if (!WINDOW || !validMapped(WINDOW))
        return 0;

    const auto HINTS = WINDOW->backend().geometryHints(Desktop::View::eBackendState::BACKEND_STATE_CURRENT);
    const auto MIN   = HINTS.minSize.value_or(Vector2D{0, 0});
    const auto MAX   = HINTS.maxSize.value_or(Vector2D{0, 0});
    // (no limit is a huge number)
    const auto LIMIT = [](double v) { return std::isfinite(v) && v > 0 && v < 1e7 ? v : 0.0; };
    lua_pushnumber(L, LIMIT(MIN.x));
    lua_pushnumber(L, LIMIT(MIN.y));
    lua_pushnumber(L, LIMIT(MAX.x));
    lua_pushnumber(L, LIMIT(MAX.y));
    return 4;
}

// Dragging a maximized window --------------------------------------------------

static CFunctionHook* g_dragHook = nullptr;
using FnUpdateDragWindow         = bool (*)(Layout::Supplementary::CDragStateController*);

// "kirkshell-maximized:dx,dy,w,h,...": the size to come back to is w x h
static std::optional<Vector2D> restoreSize(const std::string& tag) {
    std::vector<double> nums;
    const char*         p   = tag.data() + RECORD_PREFIX.size();
    const char*         end = tag.data() + tag.size();
    while (p < end && nums.size() < 8) {
        double v      = 0;
        auto [ptr, e] = std::from_chars(p, end, v);
        if (e != std::errc())
            return std::nullopt;
        nums.push_back(v);
        p = ptr;
        if (p < end && *p == ',')
            p++;
    }
    if (nums.size() < 4 || nums[2] < 1 || nums[3] < 1)
        return std::nullopt;
    return Vector2D{nums[2], nums[3]};
}

static void unmaximizeForDrag(Layout::Supplementary::CDragStateController* drag) {
    const auto TARGET = drag->target();
    const auto WINDOW = TARGET ? TARGET->window() : nullptr;
    if (!WINDOW || !validMapped(WINDOW) || !TARGET->floating())
        return;

    const auto& TAGS = WINDOW->m_ruleApplicator->m_tagKeeper;
    if (!TAGS.isTagged(MAXIMIZED_TAG, true))
        return;

    std::string restoreTag;
    for (const auto& t : TAGS.getTags()) {
        if (t.starts_with(RECORD_PREFIX))
            restoreTag = t;
    }
    const auto SIZE = restoreTag.empty() ? std::nullopt : restoreSize(restoreTag);

    (void)Config::Actions::tag("-" + MAXIMIZED_TAG, WINDOW);
    if (!restoreTag.empty())
        (void)Config::Actions::tag("-" + restoreTag, WINDOW);
    tellMaximized(WINDOW, false);
    // (the panel's menu says "Maximize" again)
    (void)Config::Actions::event("kirkshell-maximized," + addressOf(WINDOW) + ",0");

    // A resize goes on from the maximized size
    if (drag->mode() != MBIND_MOVE || !SIZE)
        return;

    Vector2D size = *SIZE;
    if (const auto MON = WINDOW->m_monitor.lock(); MON) {
        const auto AREA = MON->logicalBoxMinusReserved();
        size            = size.clamp(Vector2D{1, 1}, Vector2D{std::max(1.0, AREA.w), std::max(1.0, AREA.h)});
    }

    // Under the pointer: the same way across the window, and as far down from
    // its top as before (on the title bar), unless that is past its new size.
    const CBox     BOX   = TARGET->position();
    const Vector2D MOUSE = g_pInputManager->getMouseCoordsInternal();
    const double   RELX  = BOX.w > 0 ? std::clamp((MOUSE.x - BOX.x) / BOX.w, 0.0, 1.0) : 0.5;
    double         down  = MOUSE.y - BOX.y;
    if (down >= size.y)
        down = size.y * (BOX.h > 0 ? std::clamp((MOUSE.y - BOX.y) / BOX.h, 0.0, 1.0) : 0.5);

    TARGET->setPositionGlobal(CBox{MOUSE.x - RELX * size.x, MOUSE.y - down, size.x, size.y});
    TARGET->warpPositionSize();
}

// Called as a drag starts, and again once the pointer has gone far enough to
// move the window (binds:drag_threshold); the drag goes from the window's
// size and place after it.
static bool hkUpdateDragWindow(Layout::Supplementary::CDragStateController* drag) {
    if (drag->dragThresholdReached())
        unmaximizeForDrag(drag);
    return ((FnUpdateDragWindow)g_dragHook->m_original)(drag);
}

static void hookDrags() {
    for (const auto& fn : HyprlandAPI::findFunctionsByName(PHANDLE, "updateDragWindow")) {
        if (!fn.demangled.contains("CDragStateController::updateDragWindow"))
            continue;
        g_dragHook = HyprlandAPI::createFunctionHook(PHANDLE, fn.address, (void*)&hkUpdateDragWindow);
        break;
    }
    if (!g_dragHook || !g_dragHook->hook()) {
        // Everything else still works; a maximized window is just dragged at its size.
        HyprlandAPI::addNotification(PHANDLE, "[kirkshell-minimize] could not follow window drags", CHyprColor{1.0, 0.6, 0.2, 1.0}, 5000);
        g_dragHook = nullptr;
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    const std::string HASH        = __hyprland_api_get_hash();
    const std::string CLIENT_HASH = __hyprland_api_get_client_hash();
    if (HASH != CLIENT_HASH)
        throw std::runtime_error("[kirkshell-minimize] built for another version of Hyprland");

    g_onOpen = Event::bus()->m_events.window.open.listen([](PHLWINDOW w) {
        watch(w);
        // asked to be maximized before it opened: Hyprland drops that, so pass it on
        // once the window is open
        const auto& PENDING = w->fullscreenPolicy().pendingClientRequest();
        if (PENDING.mode == Fullscreen::FSMODE_MAXIMIZED && maximizeLeftToKirkshell(w))
            g_openMaximized.emplace_back(w);
    });
    g_onOpenLate = Event::bus()->m_events.window.openLate.listen([](PHLWINDOW w) {
        const bool ASKED = std::ranges::any_of(g_openMaximized, [&](const auto& x) { return x.lock() == w; });
        std::erase_if(g_openMaximized, [&](const auto& x) { return x.expired() || x.lock() == w; });
        if (ASKED && validMapped(w))
            askKirkshell(w, true, true);
    });
    g_onDestroy = Event::bus()->m_events.window.destroy.listen([](PHLWINDOWREF w) {
        const auto GONE = w.lock();
        std::erase_if(g_watched, [&](const auto& x) { return x.window.expired() || (GONE && x.window.lock() == GONE); });
        std::erase_if(g_openMaximized, [&](const auto& x) { return x.expired() || (GONE && x.lock() == GONE); });
    });

    // windows that were open before the plugin was loaded (Wayland apps that
    // an earlier build told they weren't maximized are told they are again)
    for (const auto& w : Desktop::windowState()->windows()) {
        if (!validMapped(w))
            continue;
        watch(w);
        if (const auto TOPLEVEL = xdgToplevel(w); TOPLEVEL)
            TOPLEVEL->setMaximized(true);
    }

    HyprlandAPI::addLuaFunction(PHANDLE, "kirkshell", "set_maximized", ::luaSetMaximized);
    HyprlandAPI::addLuaFunction(PHANDLE, "kirkshell", "size_limits", ::luaSizeLimits);
    HyprlandAPI::addLuaFunction(PHANDLE, "kirkshell", "take_maximize_requests", ::luaTakeMaximizeRequests);
    HyprlandAPI::addLuaFunction(PHANDLE, "kirkshell", "managed", ::luaManaged);
    hookDrags();

    return {"kirkshell-minimize", "Lets apps minimize and maximize themselves, and maximized windows come back to their size when dragged", "Kirkshell", "2.3"};
}

// Unloaded (after an update, the new one is loaded next): nothing of this
// plugin may be left for Hyprland to call
APICALL EXPORT void PLUGIN_EXIT() {
    if (g_dragHook)
        HyprlandAPI::removeFunctionHook(PHANDLE, g_dragHook);
    g_dragHook = nullptr;
    g_onOpen.reset();
    g_onOpenLate.reset();
    g_onDestroy.reset();
    g_watched.clear();
    g_openMaximized.clear();
    for (const auto SEQ : g_reminders)
        g_pEventLoopManager->removeDoLater(SEQ);
    g_reminders.clear();
}
