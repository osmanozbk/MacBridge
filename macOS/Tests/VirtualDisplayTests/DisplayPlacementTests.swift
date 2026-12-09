import CoreGraphics
import Foundation
import Testing
@testable import MacBridge

struct DisplayPlacementTests {
    @Test func preservesAboveAndNegativeOffsetsAcrossCoordinateChanges() throws {
        let placement = try #require(DisplayPlacement(anchor: "built-in", origin: CGPoint(x: -120, y: -1080), anchorOrigin: .zero))
        let data = try JSONEncoder().encode(placement)
        let restored = try JSONDecoder().decode(DisplayPlacement.self, from: data)
        #expect(restored.origin(relativeTo: "built-in", at: CGPoint(x: 200, y: 100)) == CGPoint(x: 80, y: -980))
        #expect(restored.origin(relativeTo: "another-monitor", at: .zero) == nil)
    }

    @Test func rejectsMalformedAndUnboundedPlacements() throws {
        #expect(DisplayPlacement(anchor: "", origin: .zero, anchorOrigin: .zero) == nil)
        for x in [Double.nan, .infinity, -.infinity, 32769, -32769] {
            #expect(DisplayPlacement(anchor: "built-in", origin: CGPoint(x: x, y: 0), anchorOrigin: .zero) == nil)
        }
        let decoded = try JSONDecoder().decode(DisplayPlacement.self, from: Data(#"{"anchor":"built-in","x":1e100,"y":0}"#.utf8))
        #expect(decoded.origin(relativeTo: "built-in", at: .zero) == nil)
        let edge = try #require(DisplayPlacement(anchor: "built-in", origin: CGPoint(x: 32768, y: 0), anchorOrigin: .zero))
        #expect(edge.origin(relativeTo: "built-in", at: CGPoint(x: 1, y: 0)) == nil)
    }
}
