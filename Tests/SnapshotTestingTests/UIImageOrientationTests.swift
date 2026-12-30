#if os(iOS) || os(tvOS)
  import SnapshotTesting
  import UIKit
  import XCTest

  final class UIImageOrientationTests: XCTestCase {
    func testOrientationIsOptIn() throws {
      let image = makeImage(size: CGSize(width: 8, height: 8))
      let pixels = try XCTUnwrap(image.cgImage)
      let strategy = Snapshotting<UIImage, UIImage>.image(considerImageOrientation: true)
      let ignoringOrientation = Diffing<UIImage>.image(considerImageOrientation: false)
      let orientations: [UIImage.Orientation] = [
        .down, .left, .right, .upMirrored, .downMirrored, .leftMirrored, .rightMirrored,
      ]

      for orientation in orientations {
        let other = UIImage(cgImage: pixels, scale: image.scale, orientation: orientation)
        XCTAssertNil(Diffing<UIImage>.image.diffV2(image, other), "\(orientation)")
        XCTAssertNil(ignoringOrientation.diffV2(image, other), "\(orientation)")
        XCTAssertNotNil(strategy.diffing.diffV2(image, other), "\(orientation)")
      }
    }

    func testRotatedImageRoundTrip() throws {
      let image = makeImage(size: CGSize(width: 8, height: 12))
      let rotated = UIImage(
        cgImage: try XCTUnwrap(image.cgImage), scale: image.scale, orientation: .right
      )
      let diffing = Diffing<UIImage>.image(scale: image.scale, considerImageOrientation: true)
      let reference = diffing.fromData(diffing.toData(rotated))
      // Draw the expected clockwise rotation directly, without orientation metadata.
      let expected = makeImage(
        size: CGSize(width: 12, height: 8), mark: CGRect(x: 7, y: 1, width: 3, height: 2)
      )

      XCTAssertEqual(reference.imageOrientation, .up)
      XCTAssertEqual(reference.scale, image.scale)
      XCTAssertEqual(reference.size, expected.size)
      XCTAssertNil(diffing.diffV2(expected, reference))
      XCTAssertNil(diffing.diffV2(reference, rotated))
      XCTAssertNil(diffing.diffV2(rotated, reference))
    }

    private func makeImage(
      size: CGSize, mark: CGRect = CGRect(x: 1, y: 2, width: 2, height: 3)
    ) -> UIImage {
      let format = UIGraphicsImageRendererFormat()
      format.scale = 2
      return UIGraphicsImageRenderer(size: size, format: format).image { context in
        // An asymmetric mark moves under every rotation and reflection.
        UIColor.black.setFill()
        context.fill(mark)
      }
    }
  }
#endif
