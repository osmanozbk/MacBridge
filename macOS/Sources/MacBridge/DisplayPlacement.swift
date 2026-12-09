import CoreGraphics
import Foundation

struct DisplayPlacement: Codable, Equatable {
    let anchor: String
    let x: Double
    let y: Double
    static let defaultsKey = "displayPlacement.v1"

    init?(anchor: String, origin: CGPoint, anchorOrigin: CGPoint) {
        let x = origin.x - anchorOrigin.x, y = origin.y - anchorOrigin.y
        guard Self.valid(x, y), !anchor.isEmpty else { return nil }
        self.anchor = anchor
        self.x = x
        self.y = y
    }

    func origin(relativeTo anchor: String, at point: CGPoint) -> CGPoint? {
        guard self.anchor == anchor, Self.valid(x, y), Self.valid(point.x + x, point.y + y) else { return nil }
        return CGPoint(x: point.x + x, y: point.y + y)
    }

    private static func valid(_ x: Double, _ y: Double) -> Bool {
        x.isFinite && y.isFinite && abs(x) <= 32768 && abs(y) <= 32768
    }
}
