#include "iconprovider.hpp"

#include <qcoreapplication.h>
#include <qicon.h>
#include <qpainter.h>
#include <qpixmap.h>
#include <qthread.h>

namespace caelestia::shell {

namespace {

class IconResponse : public QQuickImageResponse {
    Q_OBJECT

public:
    IconResponse(const QString& id, const QSize& requestedSize) {
        // Live on the main thread so the queued render and the reader's deleteLater can't race
        moveToThread(QCoreApplication::instance()->thread());
        QMetaObject::invokeMethod(
            this,
            [this, id, requestedSize] {
                m_image = IconProvider::render(id, requestedSize);
                emit finished();
            },
            Qt::QueuedConnection);
    }

    [[nodiscard]] QQuickTextureFactory* textureFactory() const override {
        return QQuickTextureFactory::textureFactoryForImage(m_image);
    }

private:
    QImage m_image;
};

// Same checkerboard Quickshell draws, so a missing icon looks the same as before
QImage missingImage(const QSize& size) {
    const int width = std::max(2, size.width() + size.width() % 2);
    const int height = std::max(2, size.height() + size.height() % 2);

    QImage image(width, height, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::black);
    QPainter painter(&image);
    const QColor purple(0xd900d8);
    painter.fillRect(width / 2, 0, width / 2, height / 2, purple);
    painter.fillRect(0, height / 2, width / 2, height / 2, purple);
    return image;
}

} // namespace

QQuickImageResponse* IconProvider::requestImageResponse(const QString& id, const QSize& requestedSize) {
    return new IconResponse(id, requestedSize);
}

QImage IconProvider::render(const QString& id, const QSize& requestedSize) {
    Q_ASSERT(QThread::isMainThread());

    QString name = id;
    QString fallback;
    QString path;

    if (const auto pathIdx = id.indexOf(QStringLiteral("?path=")); pathIdx != -1) {
        name = id.first(pathIdx);
        path = QStringLiteral("/%1/%2").arg(id.sliced(pathIdx + 6), name.sliced(name.lastIndexOf(u'/') + 1));
    } else if (const auto fallbackIdx = id.indexOf(QStringLiteral("?fallback=")); fallbackIdx != -1) {
        name = id.first(fallbackIdx);
        fallback = id.sliced(fallbackIdx + 10);
    }

    auto icon = QIcon::fromTheme(name);
    if (icon.isNull() && !fallback.isEmpty())
        icon = QIcon::fromTheme(fallback);
    if (icon.isNull() && !path.isEmpty())
        icon = QIcon(QPixmap(path));

    auto size = requestedSize.isValid() ? requestedSize : QSize(100, 100);
    if (size.isEmpty())
        size = QSize(2, 2);

    const auto pixmap = icon.pixmap(size);
    return pixmap.isNull() ? missingImage(size) : pixmap.toImage();
}

} // namespace caelestia::shell

#include "iconprovider.moc"
