import qs.components

SquircleRect {
    required property ScreenMap map

    height: Math.max(4, map.unit * 1.7)
    pill: "place"
}
