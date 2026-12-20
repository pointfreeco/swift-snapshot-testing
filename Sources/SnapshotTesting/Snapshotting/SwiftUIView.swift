#if canImport(SwiftUI)
  import Foundation
  import SwiftUI

  /// The size constraint for a snapshot (similar to `PreviewLayout`).
  public enum SwiftUISnapshotLayout {
    #if os(iOS) || os(tvOS)
      /// Center the view in a device container described by`config`.
      case device(config: ViewImageConfig)
    #endif
    /// Center the view in a fixed size container.
    case fixed(width: CGFloat, height: CGFloat)
    /// Fit the view to the ideal size that fits its content.
    case sizeThatFits
  }

  #if os(iOS) || os(tvOS)
    @available(iOS 13.0, tvOS 13.0, *)
    extension Snapshotting where Value: SwiftUI.View, Format == UIImage {

      /// A snapshot strategy for comparing SwiftUI Views based on pixel equality.
      public static var image: Snapshotting {
        return .image()
      }

      /// A snapshot strategy for comparing SwiftUI Views based on pixel equality.
      ///
      /// - Parameters:
      ///   - drawHierarchyInKeyWindow: Utilize the simulator's key window in order to render
      ///     `UIAppearance` and `UIVisualEffect`s. This option requires a host application for your
      ///     tests and will _not_ work for framework test targets.
      ///   - precision: The percentage of pixels that must match.
      ///   - perceptualPrecision: The percentage a pixel must match the source pixel to be considered a
      ///     match. 98-99% mimics
      ///     [the precision](http://zschuessler.github.io/DeltaE/learn/#toc-defining-delta-e) of the
      ///     human eye.
      ///   - layout: A view layout override.
      ///   - traits: A trait collection override.
      public static func image(
        drawHierarchyInKeyWindow: Bool = false,
        precision: Float = 1,
        perceptualPrecision: Float = 1,
        layout: SwiftUISnapshotLayout = .sizeThatFits,
        traits: UITraitCollection = .init()
      )
        -> Snapshotting
      {
        let config: ViewImageConfig

        switch layout {
        #if os(iOS) || os(tvOS)
          case let .device(config: deviceConfig):
            config = deviceConfig
        #endif
        case .sizeThatFits:
          config = .init(safeArea: .zero, size: nil, traits: traits)
        case let .fixed(width: width, height: height):
          let size = CGSize(width: width, height: height)
          config = .init(safeArea: .zero, size: size, traits: traits)
        }

        return SimplySnapshotting.image(
          precision: precision, perceptualPrecision: perceptualPrecision, scale: traits.displayScale
        ).asyncPullback { view in
          var config = config

          let hostingController = UIHostingController(rootView: view)
          if config.size == nil {
            if config.safeArea == .zero {
              if #available(iOS 16.4, tvOS 16.4, *) {
                hostingController.safeAreaRegions = []
              } else {
                hostingController._disableSafeArea = true
              }
            }

            #if os(iOS)
              // A zero proposal can compress a padded stack down to just its padding on iOS 27.
              if #available(iOS 27, *), case .sizeThatFits = layout {
                let ideal = hostingController.view.intrinsicContentSize
                if ideal.width > 0, ideal.height > 0 {
                  config.size = ideal
                }
              }
            #endif
            if config.size == nil {
              config.size = hostingController.sizeThatFits(in: .zero)
            }
          }

          var windowScene: UIWindowScene?
          #if os(iOS)
            // NavigationStack uses the scene to lay out its navigation bar on iOS 27.
            // Avoid picking an arbitrary scene when the test host has multiple active windows.
            if #available(iOS 27, *), case .device = layout, !drawHierarchyInKeyWindow,
              let scenes = UIApplication.sharedIfAvailable?.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .filter({ $0.activationState == .foregroundActive && $0.keyWindow != nil }),
              scenes.count == 1
            {
              windowScene = scenes.first
            }
          #endif
          return snapshotView(
            config: config,
            drawHierarchyInKeyWindow: drawHierarchyInKeyWindow,
            traits: traits,
            view: hostingController.view,
            viewController: hostingController,
            windowScene: windowScene
          )
        }
      }
    }
  #endif
#endif
