#if os(iOS)
  import SnapshotTesting
  import SwiftUI
  import XCTest

  final class SwiftUISnapshotLayoutTests: XCTestCase {
    @MainActor
    func testSizeThatFitsUsesIdealSize() throws {
      guard #available(iOS 27, *) else { throw XCTSkip("Requires iOS 27") }
      let card = VStack {
        Text("Title")
        Button("Action") {}
      }
      .padding()

      let reference = UIHostingController(rootView: card.fixedSize())
      reference.safeAreaRegions = []
      let ideal = reference.sizeThatFits(in: .zero)
      var result: UIImage?
      Snapshotting<_, UIImage>.image(layout: .sizeThatFits).snapshot(card).run { result = $0 }
      let image = try XCTUnwrap(result)
      XCTAssertEqual(image.size.width, ideal.width, accuracy: 1 / image.scale)
      XCTAssertEqual(image.size.height, ideal.height, accuracy: 1 / image.scale)
    }

    @MainActor
    func testDeviceUsesHostSceneAndConfiguredGeometry() throws {
      guard #available(iOS 27, *) else { throw XCTSkip("Requires iOS 27") }
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        .filter { $0.activationState == .foregroundActive && $0.keyWindow != nil }
      guard scenes.count == 1, let scene = scenes.first else {
        throw XCTSkip("Requires a test host with one active window scene")
      }
      let keyWindow = scene.keyWindow
      var renderWindow: UIWindow?
      var renderScene: UIWindowScene?
      let view = NavigationStack {
        Form { Text("Row") }
          .navigationTitle("Title")
          .navigationBarTitleDisplayMode(.inline)
      }
      .background(
        WindowReader {
          renderWindow = $0
          renderScene = $0.windowScene
        }
      )
      let config = ViewImageConfig.iPhoneX
      var result: UIImage?
      Snapshotting<_, UIImage>.image(layout: .device(config: config))
        .snapshot(view).run { result = $0 }

      let window = try XCTUnwrap(renderWindow)
      XCTAssertTrue(renderScene === scene)
      XCTAssertNil(window.windowScene)
      XCTAssertFalse(window === keyWindow)
      XCTAssertTrue(scene.keyWindow === keyWindow)
      XCTAssertEqual(window.safeAreaInsets, config.safeArea)
      XCTAssertEqual(result?.size, config.size)
    }
  }

  private struct WindowReader: UIViewRepresentable {
    let read: (UIWindow) -> Void

    func makeUIView(context: Context) -> Reader {
      let view = Reader()
      view.read = read
      return view
    }

    func updateUIView(_ uiView: Reader, context: Context) {}

    final class Reader: UIView {
      var read: ((UIWindow) -> Void)?
      override func didMoveToWindow() {
        super.didMoveToWindow()
        if let window { read?(window) }
      }
    }
  }
#endif
