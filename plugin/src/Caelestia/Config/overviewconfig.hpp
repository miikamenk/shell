#pragma once

#include <qstring.h>

#include "settings/objectnode.hpp"
#include "common.hpp"

namespace caelestia::shell::config {

using Qt::StringLiterals::operator""_s;

class OverviewConfig : public settings::ObjectNode {
    CONFIG_NODE(OverviewConfig, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, true)
    // detailed | balanced | compact | dense | custom; everything below only applies to custom
    CONFIG_PROPERTY(QString, preset, u"balanced"_s)
    CONFIG_PROPERTY(int, rows, 2)
    CONFIG_PROPERTY(int, columns, 3)
    // live | static | icons | minimal
    CONFIG_PROPERTY(QString, previewMode, u"live"_s)
    CONFIG_PROPERTY(bool, showWindowTitles, false)
    CONFIG_PROPERTY(bool, showWorkspaceNumbers, true)
    CONFIG_PROPERTY(bool, showEmpty, true)
    // Fraction of the screen width the grid may take up
    CONFIG_PROPERTY(qreal, maxWidth, 0.9)
};

} // namespace caelestia::shell::config
