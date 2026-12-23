import XCTest
import ManifoldKit

final class MeshImportTests: XCTestCase {
    private let positions: [SIMD3<Float>] = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]]
    private let indices: [UInt32] = [0, 2, 1, 0, 1, 3, 1, 2, 3, 0, 3, 2]

    func testClosedMeshBecomesSolid() throws {
        let solid = try XCTUnwrap(Solid(positions: positions, indices: indices))
        XCTAssertTrue(solid.isValid)
        XCTAssertEqual(solid.triangleCount, 4)
        XCTAssertEqual(solid.volume, 1.0 / 6, accuracy: 1e-6)
        // The result is an ordinary solid: booleans apply to it.
        XCTAssertEqual((solid ^ .cube(size: [4, 4, 4])).volume, 1.0 / 6, accuracy: 1e-6)
    }

    func testRejectsMeshesThatBoundNoSolid() {
        XCTAssertNil(Solid(positions: positions, indices: Array(indices.dropLast(3))), "open")
        XCTAssertNil(Solid(positions: positions, indices: [0, 1, 2] + indices.dropFirst(3)), "misoriented")
        XCTAssertNil(Solid(positions: positions, indices: indices.dropLast() + [9]), "index out of range")
        XCTAssertNil(Solid(positions: positions, indices: [0, 1]), "partial triangle")
        XCTAssertNil(Solid(positions: [], indices: []), "empty")
    }
}
