#pragma once

#include <qquickimageprovider.h>

namespace caelestia::shell {

// Drop-in replacement for Quickshell's image://icon provider, accepting the same ids
// (name, name?fallback=other, name?path=dir). Quickshell's provider calls QIcon::fromTheme on the
// QQuickPixmapReader thread while the rest of the shell uses QIcon on the main thread. QIconLoader
// isn't thread-safe, and the race can leave a theme's lookup cache broken, so random app icons
// show up as image-missing for the whole session. This one queues every lookup onto the main thread.
class IconProvider : public QQuickAsyncImageProvider {
public:
    QQuickImageResponse* requestImageResponse(const QString& id, const QSize& requestedSize) override;

    // Must be called on the main thread
    [[nodiscard]] static QImage render(const QString& id, const QSize& requestedSize);
};

} // namespace caelestia::shell
