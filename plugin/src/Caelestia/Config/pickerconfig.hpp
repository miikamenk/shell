#pragma once

#include "settings/objectnode.hpp"
#include "common.hpp"

namespace caelestia::shell::config {

class PickerConfig : public settings::ObjectNode {
    CONFIG_NODE(PickerConfig, settings::ObjectNode)

    CONFIG_PROPERTY(bool, enabled, true)
    CONFIG_PROPERTY(int, maxShown, 7)
    CONFIG_GLOBAL_PROPERTY(bool, imagePreviews, true)
    CONFIG_GLOBAL_PROPERTY(bool, closeOnCopy, true)
};

} // namespace caelestia::shell::config
