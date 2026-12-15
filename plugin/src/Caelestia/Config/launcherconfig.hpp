#pragma once

#include <qstring.h>
#include <qstringlist.h>
#include <qvariantlist.h>

#include "settings/objectnode.hpp"
#include "util/i18n.hpp"
#include "common.hpp"

namespace caelestia::shell::config {

using Qt::StringLiterals::operator""_s;
using settings::vmap;
using util::i18n::mark;
using util::i18n::markCtx;

class LauncherUseFuzzy : public settings::ObjectNode {
    CONFIG_NODE(LauncherUseFuzzy, settings::ObjectNode)

    CONFIG_PROPERTY(bool, apps, false)
    CONFIG_PROPERTY(bool, actions, false)
    CONFIG_PROPERTY(bool, schemes, false)
    CONFIG_PROPERTY(bool, variants, false)
    CONFIG_PROPERTY(bool, wallpapers, false)
};

class LauncherAction : public settings::ObjectNode {
    CONFIG_NODE(LauncherAction, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(QString, name, {})
    CONFIG_PROPERTY(QString, icon, {})
    CONFIG_PROPERTY(QString, description, {})
    CONFIG_PROPERTY(QStringList, command, {})
    CONFIG_PROPERTY(bool, dangerous, false)
};
CONFIG_LIST_TYPE(LauncherAction, LauncherActionList)

class LauncherWebEngine : public settings::ObjectNode {
    CONFIG_NODE(LauncherWebEngine, settings::ObjectNode)

    // Shadows the non-virtual Node::key(), which the settings code only calls on Node itself.
    // Renaming it would break existing launcher.webEngines configs.
    CONFIG_PROPERTY(QString, key, {}) // NOLINT(bugprone-derived-method-shadowing-base-method)
    CONFIG_PROPERTY(QString, name, {})
    CONFIG_PROPERTY(QString, icon, u"travel_explore"_s)
    // %s is replaced with the url-encoded query
    CONFIG_PROPERTY(QString, url, {})
};
CONFIG_LIST_TYPE(LauncherWebEngine, LauncherWebEngineList)

class LauncherFileSearch : public settings::ObjectNode {
    CONFIG_NODE(LauncherFileSearch, settings::ObjectNode)

    // fd | plocate
    CONFIG_PROPERTY(QString, backend, u"fd"_s)
    CONFIG_PROPERTY(QString, root, u"~"_s)
    CONFIG_PROPERTY(bool, hidden, false)
    CONFIG_PROPERTY(int, maxResults, 40)
};

class LauncherConfig : public settings::ObjectNode {
    CONFIG_NODE(LauncherConfig, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(bool, showOnHover, false)
    CONFIG_PROPERTY(int, maxShown, 7)
    CONFIG_PROPERTY(int, maxWallpapers, 9)
    CONFIG_GLOBAL_PROPERTY(QString, specialPrefix, u"@"_s)
    CONFIG_GLOBAL_PROPERTY(QString, actionPrefix, u">"_s)
    CONFIG_GLOBAL_PROPERTY(QString, filePrefix, u"/"_s)
    CONFIG_GLOBAL_PROPERTY(QString, webPrefix, u"?"_s)
    CONFIG_GLOBAL_PROPERTY(QString, commandPrefix, u"$"_s)
    CONFIG_GLOBAL_PROPERTY(bool, inlineConversion, true)
    CONFIG_GLOBAL_PROPERTY(QString, defaultWebEngine, u"g"_s)
    CONFIG_GLOBAL_LIST(LauncherWebEngineList, webEngines,
        DEFAULT_ARG({
            vmap({ { u"key"_s, u"g"_s }, { u"name"_s, u"Google"_s }, { u"icon"_s, u"travel_explore"_s },
                { u"url"_s, u"https://www.google.com/search?q=%s"_s } }),
            vmap({ { u"key"_s, u"d"_s }, { u"name"_s, u"DuckDuckGo"_s }, { u"icon"_s, u"search"_s },
                { u"url"_s, u"https://duckduckgo.com/?q=%s"_s } }),
            vmap({ { u"key"_s, u"yt"_s }, { u"name"_s, u"YouTube"_s }, { u"icon"_s, u"smart_display"_s },
                { u"url"_s, u"https://www.youtube.com/results?search_query=%s"_s } }),
            vmap({ { u"key"_s, u"w"_s }, { u"name"_s, u"Wikipedia"_s }, { u"icon"_s, u"menu_book"_s },
                { u"url"_s, u"https://en.wikipedia.org/w/index.php?search=%s"_s } }),
            vmap({ { u"key"_s, u"aw"_s }, { u"name"_s, u"Arch Wiki"_s }, { u"icon"_s, u"library_books"_s },
                { u"url"_s, u"https://wiki.archlinux.org/index.php?search=%s"_s } }),
            vmap({ { u"key"_s, u"aur"_s }, { u"name"_s, u"AUR"_s }, { u"icon"_s, u"package_2"_s },
                { u"url"_s, u"https://aur.archlinux.org/packages?K=%s"_s } }),
            vmap({ { u"key"_s, u"gh"_s }, { u"name"_s, u"GitHub"_s }, { u"icon"_s, u"code"_s },
                { u"url"_s, u"https://github.com/search?q=%s"_s } }),
        }))
    CONFIG_GLOBAL_PROPERTY(bool, enableDangerousActions, false)
    CONFIG_PROPERTY(int, dragThreshold, 50)
    CONFIG_GLOBAL_PROPERTY(bool, vimKeybinds, false)
    CONFIG_GLOBAL_PROPERTY(QStringList, favouriteApps, {})
    CONFIG_GLOBAL_PROPERTY(QStringList, hiddenApps, {})
    CONFIG_GLOBAL_SUBOBJECT(LauncherUseFuzzy, useFuzzy)
    CONFIG_GLOBAL_SUBOBJECT(LauncherFileSearch, fileSearch)
    CONFIG_GLOBAL_LIST(LauncherActionList, actions,
        DEFAULT_ARG({
            vmap({
                { u"name"_s, markCtx(u"Calculator"_s, u"launcher action"_s) },
                { u"icon"_s, u"calculate"_s },
                { u"description"_s, mark(u"Do simple maths equations (powered by Qalc)"_s) },
                { u"command"_s, QStringList{ u"autocomplete"_s, u"calc"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Scheme"_s, u"launcher action"_s) },
                { u"icon"_s, u"palette"_s },
                { u"description"_s, mark(u"Change the current colour scheme"_s) },
                { u"command"_s, QStringList{ u"autocomplete"_s, u"scheme"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Wallpaper"_s, u"launcher action"_s) },
                { u"icon"_s, u"image"_s },
                { u"description"_s, mark(u"Change the current wallpaper"_s) },
                { u"command"_s, QStringList{ u"autocomplete"_s, u"wallpaper"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Variant"_s, u"launcher action"_s) },
                { u"icon"_s, u"colors"_s },
                { u"description"_s, mark(u"Change the current scheme variant"_s) },
                { u"command"_s, QStringList{ u"autocomplete"_s, u"variant"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Random"_s, u"launcher action"_s) },
                { u"icon"_s, u"casino"_s },
                { u"description"_s, mark(u"Switch to a random wallpaper"_s) },
                { u"command"_s, QStringList{ u"caelestia"_s, u"wallpaper"_s, u"-r"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Light"_s, u"launcher action"_s) },
                { u"icon"_s, u"light_mode"_s },
                { u"description"_s, mark(u"Change the scheme to light mode"_s) },
                { u"command"_s, QStringList{ u"setMode"_s, u"light"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Dark"_s, u"launcher action"_s) },
                { u"icon"_s, u"dark_mode"_s },
                { u"description"_s, mark(u"Change the scheme to dark mode"_s) },
                { u"command"_s, QStringList{ u"setMode"_s, u"dark"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Shutdown"_s, u"launcher action"_s) },
                { u"icon"_s, u"power_settings_new"_s },
                { u"description"_s, mark(u"Shutdown the system"_s) },
                { u"command"_s, QStringList{ u"poweroff"_s } },
                { u"dangerous"_s, true },
            }),
            vmap({
                { u"name"_s, markCtx(u"Reboot"_s, u"launcher action"_s) },
                { u"icon"_s, u"cached"_s },
                { u"description"_s, mark(u"Reboot the system"_s) },
                { u"command"_s, QStringList{ u"reboot"_s } },
                { u"dangerous"_s, true },
            }),
            vmap({
                { u"name"_s, markCtx(u"Logout"_s, u"launcher action"_s) },
                { u"icon"_s, u"exit_to_app"_s },
                { u"description"_s, mark(u"Log out of the current session"_s) },
                { u"command"_s, QStringList{ u"logout"_s } },
                { u"dangerous"_s, true },
            }),
            vmap({
                { u"name"_s, markCtx(u"Lock"_s, u"launcher action"_s) },
                { u"icon"_s, u"lock"_s },
                { u"description"_s, mark(u"Lock the current session"_s) },
                { u"command"_s, QStringList{ u"loginctl"_s, u"lock-session"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Sleep"_s, u"launcher action"_s) },
                { u"icon"_s, u"bedtime"_s },
                { u"description"_s, mark(u"Suspend then hibernate"_s) },
                { u"command"_s, QStringList{ u"suspendThenHibernate"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Colour picker"_s, u"launcher action"_s) },
                { u"icon"_s, u"colorize"_s },
                { u"description"_s, mark(u"Pick a colour from the screen and copy it"_s) },
                { u"command"_s, QStringList{ u"caelestia"_s, u"shell"_s, u"colourpicker"_s, u"pick"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Todo"_s, u"launcher action"_s) },
                { u"icon"_s, u"add_task"_s },
                { u"description"_s, mark(u"Add a task to the dashboard planner"_s) },
                { u"command"_s, QStringList{ u"autocomplete"_s, u"todo"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Night light"_s, u"launcher action"_s) },
                { u"icon"_s, u"nightlight"_s },
                { u"description"_s, mark(u"Toggle the warm screen filter"_s) },
                { u"command"_s, QStringList{ u"caelestia"_s, u"shell"_s, u"nightlight"_s, u"toggle"_s } },
            }),
            vmap({
                { u"name"_s, markCtx(u"Settings"_s, u"launcher action"_s) },
                { u"icon"_s, u"settings"_s },
                { u"description"_s, mark(u"Configure the shell"_s) },
                { u"command"_s, QStringList{ u"caelestia"_s, u"shell"_s, u"nexus"_s, u"open"_s } },
            }),
        }))
};

} // namespace caelestia::shell::config
