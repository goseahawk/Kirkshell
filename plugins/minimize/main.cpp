// Lets apps minimize themselves.
//
// Hyprland 0.57 ignores the request an app sends when you click the minimize
// button it draws itself (Firefox, Chrome, GNOME apps and others that have
// no Kirkshell title bar). This plugin passes that request on as Hyprland's
// "window.minimize" event, which Kirkshell's settings (hypr/kirkshell/
// session.lua) turn into a minimize, as for a click on the panel.
//
// It works for Wayland and X11 (XWayland) apps alike: both kinds of window
// report the request through their backend's stateRequest signal.
//
// Built by bin/kirkshell-titlebars for the Hyprland installed, like the
// title bars.

#define WLR_USE_UNSTABLE

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowBackend.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/event/EventBus.hpp>

#include <algorithm>
#include <stdexcept>
#include <string>
#include <vector>

static HANDLE PHANDLE = nullptr;

// The windows listened to
struct SWatched {
    PHLWINDOWREF        window;
    CHyprSignalListener listener;
};
static std::vector<SWatched> g_watched;

static void watch(PHLWINDOW window) {
    if (!window)
        return;

    std::erase_if(g_watched, [](const auto& w) { return w.window.expired(); });
    if (std::ranges::any_of(g_watched, [&](const auto& w) { return w.window.lock() == window; }))
        return;

    PHLWINDOWREF ref = window;
    g_watched.push_back({ref, window->backend().m_events.stateRequest.listen([ref](const auto& request) {
                             const auto WINDOW = ref.lock();
                             if (!WINDOW || !request.minimized.has_value())
                                 return;
                             Event::bus()->m_events.window.minimize.emit(WINDOW, request.minimized.value());
                         })});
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

    static auto onOpen    = Event::bus()->m_events.window.open.listen([](PHLWINDOW w) { watch(w); });
    static auto onDestroy = Event::bus()->m_events.window.destroy.listen([](PHLWINDOWREF w) {
        const auto GONE = w.lock();
        std::erase_if(g_watched, [&](const auto& x) { return x.window.expired() || (GONE && x.window.lock() == GONE); });
    });

    // windows that were open before the plugin was loaded
    for (const auto& w : Desktop::windowState()->windows()) {
        if (validMapped(w))
            watch(w);
    }

    return {"kirkshell-minimize", "Lets apps minimize themselves from their own title bar buttons", "Kirkshell", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_watched.clear();
}
