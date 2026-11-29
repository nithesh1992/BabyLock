import BabyLockCore
import CoreGraphics
import XCTest

final class DisplayResolverTests: XCTestCase {
    func testDisambiguateNumbersIdenticalDisplayNames() {
        let raw = [
            RawDisplayDescriptor(id: 1, name: "Built-in Retina Display", width: 1512, height: 982, isMain: true, isBuiltIn: true),
            RawDisplayDescriptor(id: 2, name: "Studio Display", width: 2560, height: 1440, isMain: false, isBuiltIn: false),
            RawDisplayDescriptor(id: 3, name: "Studio Display", width: 2560, height: 1440, isMain: false, isBuiltIn: false)
        ]

        let resolved = DisplayResolver.disambiguate(raw)
        XCTAssertEqual(resolved.map(\.displayName), [
            "Built-in Retina Display",
            "Studio Display (1)",
            "Studio Display (2)"
        ])
    }

    func testPreferredDisplayMatchesSavedHardwareIDFirst() {
        let displays = DisplayResolver.disambiguate([
            RawDisplayDescriptor(id: 10, name: "Studio Display", width: 2560, height: 1440, isMain: true, isBuiltIn: false),
            RawDisplayDescriptor(id: 20, name: "Studio Display", width: 2560, height: 1440, isMain: false, isBuiltIn: false)
        ])

        let picked = DisplayResolver.preferredDisplay(from: displays, savedID: 10, savedName: "Studio Display (2)")
        XCTAssertEqual(picked?.id, 10)
    }

    func testPreferredDisplayFallsBackToNameWhenIDMissing() {
        let displays = DisplayResolver.disambiguate([
            RawDisplayDescriptor(id: 1, name: "Built-in Retina Display", width: 1512, height: 982, isMain: true, isBuiltIn: true),
            RawDisplayDescriptor(id: 2, name: "LG UltraFine", width: 2560, height: 1440, isMain: false, isBuiltIn: false)
        ])

        let picked = DisplayResolver.preferredDisplay(from: displays, savedID: 999, savedName: "LG UltraFine")
        XCTAssertEqual(picked?.id, 2)
    }

    func testPreferredDisplayPrefersExternalMonitorByDefault() {
        let displays = DisplayResolver.disambiguate([
            RawDisplayDescriptor(id: 1, name: "Built-in Retina Display", width: 1512, height: 982, isMain: true, isBuiltIn: true),
            RawDisplayDescriptor(id: 2, name: "Dell U2723QE", width: 2560, height: 1440, isMain: false, isBuiltIn: false)
        ])

        let picked = DisplayResolver.preferredDisplay(from: displays, savedID: nil, savedName: nil)
        XCTAssertEqual(picked?.id, 2)
    }

    func testPreferredDisplayHandlesEmptyScreenListWithoutCrashing() {
        let picked = DisplayResolver.preferredDisplay(from: [], savedID: 1, savedName: "Built-in")
        XCTAssertNil(picked)
    }
}
