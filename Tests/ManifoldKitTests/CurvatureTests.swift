import XCTest
@testable import ManifoldKit

final class CurvatureTests: XCTestCase {
    func testDefaultMeshDoesNotCalculateCurvature() throws {
        let mesh = try XCTUnwrap(Solid.sphere(radius: 1, segments: 64).meshData())

        XCTAssertFalse(mesh.hasCurvature)
        XCTAssertTrue(mesh.gaussianCurvature.isEmpty)
        XCTAssertTrue(mesh.meanCurvature.isEmpty)
    }

    func testSphereCurvatureIsPositiveAndScalesWithRadius() throws {
        let unit = try XCTUnwrap(
            Solid.sphere(radius: 1, segments: 64).meshData(includingCurvature: true)
        )
        let double = try XCTUnwrap(
            Solid.sphere(radius: 2, segments: 64).meshData(includingCurvature: true)
        )

        XCTAssertTrue(unit.hasCurvature)
        XCTAssertTrue(unit.gaussianCurvature.allSatisfy { $0.isFinite && $0 > 0 })
        XCTAssertTrue(unit.meanCurvature.allSatisfy { $0.isFinite && $0 > 0 })
        XCTAssertEqual(
            average(unit.gaussianCurvature) / average(double.gaussianCurvature),
            4,
            accuracy: 0.08
        )
        XCTAssertEqual(
            average(unit.meanCurvature) / average(double.meanCurvature),
            2,
            accuracy: 0.05
        )
    }

    func testTorusContainsPositiveAndNegativeGaussianCurvature() throws {
        let mesh = try XCTUnwrap(
            Solid.torus(
                majorRadius: 1,
                minorRadius: 0.32,
                toroidalSegments: 72,
                poloidalSegments: 32
            ).meshData(includingCurvature: true)
        )

        XCTAssertTrue(mesh.hasCurvature)
        XCTAssertLessThan(try XCTUnwrap(mesh.gaussianCurvature.min()), 0)
        XCTAssertGreaterThan(try XCTUnwrap(mesh.gaussianCurvature.max()), 0)
    }

    func testRefinedCylinderProvidesRegularSamplesAwayFromSharpRims() throws {
        let mesh = try XCTUnwrap(
            Solid.cylinder(height: 1.7, radius: 0.72, segments: 64)
                .meshData(includingCurvature: true, curvatureRefinement: 3)
        )

        XCTAssertTrue(mesh.hasDihedralAngles)
        XCTAssertGreaterThan(mesh.vertexCount, 128)

        let regularGaussian = mesh.gaussianCurvature.indices.compactMap { index in
            mesh.maxDihedralAngles[index] < 45 ? mesh.gaussianCurvature[index] : nil
        }
        let singularCount = mesh.maxDihedralAngles.filter { $0 >= 45 }.count

        XCTAssertFalse(regularGaussian.isEmpty)
        XCTAssertGreaterThan(singularCount, 0)
        XCTAssertLessThan(average(regularGaussian.map(abs)), 0.05)
    }

    func testSmoothRefinementPreservesAnalyticCurvature() throws {
        let sphere = try XCTUnwrap(
            Solid.sphere(radius: 1, segments: 64)
                .meshData(includingCurvature: true, curvatureRefinement: 3)
        )
        XCTAssertEqual(average(sphere.gaussianCurvature), 1, accuracy: 0.08)
        XCTAssertTrue(sphere.gaussianCurvature.allSatisfy { $0 > 0 })

        let torus = try XCTUnwrap(
            Solid.torus(
                majorRadius: 1,
                minorRadius: 0.32,
                toroidalSegments: 72,
                poloidalSegments: 24
            ).meshData(includingCurvature: true, curvatureRefinement: 3)
        )
        XCTAssertEqual(try XCTUnwrap(torus.gaussianCurvature.min()), -4.596, accuracy: 0.35)
        XCTAssertEqual(try XCTUnwrap(torus.gaussianCurvature.max()), 2.367, accuracy: 0.20)
    }

    private func average(_ values: [Float]) -> Float {
        values.reduce(0, +) / Float(values.count)
    }
}
