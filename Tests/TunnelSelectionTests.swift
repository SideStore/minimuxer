import XCTest
@testable import Minimuxer

final class TunnelSelectionTests: XCTestCase {
    private func tunnel(_ index: UInt16, peer: String, v6: [String] = []) throws -> TunnelNetInfo {
        func address(_ host: String) -> IPv4Info {
            IPv4Info(host: host, mask: "255.255.255.255", hostRaw: 0, maskRaw: .max)
        }
        return try TunnelNetInfo(
            name: "utun\(index)", interfaceIndex: index,
            interfaceAddresses: IPAddresses(v4: [address("192.0.2.1")], v6: v6),
            linkLayerDestinationIP: IP(v4: address(peer)), routes: RouteSnapshot(entries: [])
        )
    }

    func testOverrideRecoversAfterDiscoveryMiss() throws {
        let a = try tunnel(1, peer: "192.0.2.2")
        let b = try tunnel(2, peer: "192.0.2.3")
        for discovered in [nil, b] {
            XCTAssertEqual(DeviceConnectionManager.selectTunnel(
                discovered: discovered, reachableOverride: "192.0.2.2", interfaces: [a, b]
            ), a)
        }
    }

    func testNoTunnelInventedForMissingUnreachableOrAmbiguousPeer() throws {
        let a = try tunnel(1, peer: "192.0.2.2")
        let b = try tunnel(2, peer: "192.0.2.2")
        for peer in [nil, "192.0.2.1", "192.0.2.2", "192.0.2.3"] {
            XCTAssertNil(DeviceConnectionManager.selectTunnel(
                discovered: nil, reachableOverride: peer, interfaces: [a, b]
            ))
        }
        XCTAssertNil(DeviceConnectionManager.selectTunnel(
            discovered: nil, reachableOverride: "192.0.2.2", interfaces: []
        ))
        XCTAssertEqual(DeviceConnectionManager.selectTunnel(
            discovered: a, reachableOverride: nil, interfaces: [a]
        ), a)
    }

    func testOverridePreservesCurrentDualStackExclusion() throws {
        let dual = try tunnel(3, peer: "192.0.2.2", v6: ["2001:db8::1"])
        XCTAssertNil(DeviceConnectionManager.selectTunnel(
            discovered: nil, reachableOverride: "192.0.2.2", interfaces: [dual]
        ))
    }
}
