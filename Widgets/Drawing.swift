import UIKit

/// A finished widget: its picture, and each task on its own so it can be ticked.
struct Picture {
    struct Cell {
        let id: String
        let name: String
        let frame: CGRect
        let done: Bool
        let on: UIImage
        let off: UIImage
        /// How many tasks are done once this one is tapped, drawn to go over the count in the picture.
        let count: UIImage?
    }

    let background: [[Double]]
    let image: UIImage
    let cells: [Cell]
    /// Where the count is.
    let countArea: CGRect
    /// Whether a tap on a task opens the app, as chosen in Settings.
    let opens: Bool
}

/// Fills in the shapes engine.js describes. Every measurement and color is already worked out there.
enum Drawing {
    typealias Part = [String: Any]

    /// The space every widget is laid out on.
    static let space = CGSize(width: 364, height: 170)

    static func picture(_ all: [String: Any]) -> Picture? {
        guard let background = all["bg"] as? [[Double]], let parts = all["L"] as? [Part] else { return nil }
        let area = (all["count"] as? [Double]).map { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) } ?? .zero
        let cells = (all["cells"] as? [Part] ?? []).compactMap { cell -> Picture.Cell? in
            guard let id = cell["id"] as? String, let name = cell["name"] as? String,
                  let on = cell["on"] as? [Part], let off = cell["off"] as? [Part] else { return nil }
            let frame = CGRect(x: number(cell["x"]), y: number(cell["y"]), width: number(cell["w"]), height: number(cell["h"]))
            return .init(id: id, name: name, frame: frame, done: cell["now"] as? Bool ?? false,
                         on: image(on, frame), off: image(off, frame),
                         count: (cell["count"] as? [Part]).map { image($0, area) })
        }
        return Picture(background: background, image: image(parts, CGRect(origin: .zero, size: space)), cells: cells, countArea: area,
                       opens: all["opens"] as? Bool ?? false)
    }

    private static func image(_ parts: [Part], _ frame: CGRect) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: frame.size, format: format).image { page in
            page.cgContext.translateBy(x: -frame.minX, y: -frame.minY)
            draw(parts, page.cgContext)
        }
    }

    private static func draw(_ parts: [Part], _ page: CGContext) {
        for part in parts {
            page.saveGState()
            if let body = part["b"] as? [Part] {
                faded(body, part, page)
            } else if let letter = part["t"] as? String {
                text(letter, part)
            } else if let shape = part["d"] as? [Double] {
                fill(path(shape, number(part["x"]), number(part["y"]), number(part["k"])), part, page)
            }
            page.restoreGState()
        }
    }

    private static func fill(_ shape: CGPath, _ part: Part, _ page: CGContext) {
        if let edge = part["c"] as? [Double] {
            page.addPath(path(edge, 0, 0, 1))
            page.clip()
        }
        // The faint shadow one body casts on another. The clip above keeps it on that body.
        if let shadow = part["sh"] as? [Double] {
            page.setShadow(offset: .zero, blur: shadow[0], color: color(shadow[1...]))
        }
        if let color = part["f"] as? [Double] {
            page.setFillColor(self.color(color[...]))
            page.addPath(shape)
            page.fillPath()
        }
        if let color = part["s"] as? [Double] {
            page.setStrokeColor(self.color(color[...]))
            page.setLineWidth(number(part["w"]) * number(part["k"]))
            page.setLineCap(.round)
            page.setLineJoin(.round)
            page.addPath(shape)
            page.strokePath()
        }
        // From one height to another inside the shape, then a place, red, green, blue and alpha for each color.
        if let stops = part["g"] as? [Double] {
            let colors = stride(from: 2, to: stops.count, by: 5)
            let top = number(part["y"]) + number(part["k"]) * stops[0]
            let bottom = number(part["y"]) + number(part["k"]) * stops[1]
            page.addPath(shape)
            page.clip()
            blend(colors.map { color(stops[($0 + 1)...($0 + 4)]) }, colors.map { stops[$0] },
                  CGPoint(x: 0, y: top), CGPoint(x: 0, y: bottom), page)
        }
    }

    /// A group that dissolves along a line: the line's two ends, then a place and an opacity for each step between.
    private static func faded(_ body: [Part], _ part: Part, _ page: CGContext) {
        page.beginTransparencyLayer(auxiliaryInfo: nil)
        draw(body, page)
        if let fade = part["m"] as? [Double], fade.count > 5 {
            page.setBlendMode(.destinationIn)
            let steps = Array(stride(from: 4, to: fade.count - 1, by: 2))
            blend(steps.map { color([0, 0, 0, fade[$0 + 1]]) }, steps.map { fade[$0] },
                  CGPoint(x: fade[0], y: fade[1]), CGPoint(x: fade[2], y: fade[3]), page)
        }
        page.endTransparencyLayer()
    }

    private static func blend(_ colors: [CGColor], _ places: [Double], _ start: CGPoint, _ end: CGPoint, _ page: CGContext) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: places.map { CGFloat($0) })
        else { return }
        page.drawLinearGradient(gradient, start: start, end: end,
                                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    /// A letter the page's fonts don't have, such as an emoji.
    private static func text(_ letter: String, _ part: Part) {
        let font = UIFont.systemFont(ofSize: number(part["z"]), weight: .bold)
        let color = UIColor(cgColor: self.color((part["f"] as? [Double] ?? [1, 1, 1, 1])[...]))
        let corner = CGPoint(x: number(part["x"]), y: number(part["y"]) - font.ascender)
        (letter as NSString).draw(at: corner, withAttributes: [.font: font, .foregroundColor: color])
    }

    /// 0 moves, 1 draws a line, 2 a curve and 3 closes, each followed by its points.
    private static func path(_ shape: [Double], _ x: Double, _ y: Double, _ scale: Double) -> CGPath {
        let path = CGMutablePath()
        var i = 0
        func point() -> CGPoint {
            defer { i += 2 }
            return CGPoint(x: x + scale * shape[i], y: y + scale * shape[i + 1])
        }
        while i < shape.count {
            let kind = shape[i]
            i += 1
            switch kind {
            case 0: path.move(to: point())
            case 1: path.addLine(to: point())
            case 2:
                let first = point(), second = point()
                path.addCurve(to: point(), control1: first, control2: second)
            default: path.closeSubpath()
            }
        }
        return path
    }

    private static func color(_ parts: ArraySlice<Double>) -> CGColor {
        let i = parts.startIndex
        return CGColor(srgbRed: parts[i], green: parts[i + 1], blue: parts[i + 2], alpha: parts[i + 3])
    }

    private static func number(_ value: Any?) -> Double { (value as? NSNumber)?.doubleValue ?? 0 }
}
