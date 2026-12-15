import QtQuick
import Caelestia.Config
import qs.services

// CGM trace for the last `hours`: one dot per reading over the shaded 3.9-10 mmol/L
// target band, coloured like the readout (low = error, high = tertiary).
Canvas {
    id: root

    property real hours: 6
    // Time ticks along the bottom and range labels on the right
    property bool showLabels: true
    property real dotSize: 3

    readonly property var points: Glucose.recent(hours)

    // Fixed floor so lows always look low; the top grows with the data
    readonly property real yMin: 36
    readonly property real yMax: Math.max(234, ...points.map(p => p.sgv + 18))

    readonly property color inRangeColour: Colours.palette.m3primary
    readonly property color lowColour: Colours.palette.m3error
    readonly property color highColour: Colours.palette.m3tertiary
    readonly property color bandColour: Colours.palette.m3primary
    readonly property color labelColour: Colours.palette.m3onSurfaceVariant
    readonly property color gridColour: Colours.palette.m3outlineVariant
    readonly property font labelFont: Tokens.font.body.small

    onPointsChanged: requestPaint()
    onYMaxChanged: requestPaint()
    onInRangeColourChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onHoursChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();

        const labelPx = Math.round(labelFont.pixelSize > 0 ? labelFont.pixelSize : labelFont.pointSize * 1.33);
        const right = showLabels ? labelPx * 2.4 : 0;
        const bottom = showLabels ? labelPx * 1.6 : 0;
        const w = width - right;
        const h = height - bottom;
        if (w <= 0 || h <= 0)
            return;

        const end = Glucose.now;
        const start = end - hours * 3600000;
        const x = t => (t - start) / (end - start) * w;
        const y = v => h - (Math.min(Math.max(v, yMin), yMax) - yMin) / (yMax - yMin) * h;

        // Target band and the low line
        ctx.globalAlpha = 0.12;
        ctx.fillStyle = bandColour;
        ctx.fillRect(0, y(180), w, y(70) - y(180));

        ctx.globalAlpha = 0.5;
        ctx.strokeStyle = lowColour;
        ctx.lineWidth = 1;
        ctx.setLineDash([4, 4]);
        ctx.beginPath();
        ctx.moveTo(0, Math.round(y(70)) + 0.5);
        ctx.lineTo(w, Math.round(y(70)) + 0.5);
        ctx.stroke();
        ctx.setLineDash([]);

        if (showLabels) {
            ctx.font = `${labelPx}px "${labelFont.family}"`;
            ctx.fillStyle = labelColour;
            ctx.globalAlpha = 0.8;

            // Range edges on the right
            ctx.textAlign = "left";
            ctx.textBaseline = "middle";
            for (const v of [70, 180])
                ctx.fillText(Glucose.format(v), w + labelPx * 0.4, y(v));

            // Hourly ticks, spread out further when the labels would collide
            const minGap = labelPx * 3.5;
            const stepHours = [1, 2, 3, 6, 12].find(s => w / (hours / s) >= minGap) ?? 24;
            const step = stepHours * 3600000;
            ctx.textAlign = "center";
            ctx.textBaseline = "top";
            for (let t = Math.ceil(start / step) * step; t <= end; t += step) {
                const d = new Date(t);
                ctx.globalAlpha = 0.25;
                ctx.fillStyle = gridColour;
                ctx.fillRect(Math.round(x(t)), 0, 1, h);
                ctx.globalAlpha = 0.8;
                ctx.fillStyle = labelColour;
                ctx.fillText(`${d.getHours().toString().padStart(2, "0")}:00`, Math.min(Math.max(x(t), labelPx), w - labelPx), h + labelPx * 0.3);
            }
        }

        // Readings
        ctx.globalAlpha = 1;
        const r = dotSize / 2;
        for (const p of points) {
            ctx.fillStyle = p.sgv < 70 ? lowColour : p.sgv > 180 ? highColour : inRangeColour;
            ctx.beginPath();
            ctx.arc(x(p.t), y(p.sgv), r, 0, Math.PI * 2);
            ctx.fill();
        }
    }
}
