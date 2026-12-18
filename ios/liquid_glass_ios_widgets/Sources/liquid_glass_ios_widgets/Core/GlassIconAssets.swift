import Flutter
import UIKit

/// Loads icons from the app's Flutter assets.
///
/// iOS can't read SVG files at runtime, so Dart renders them and sends PNGs
/// in `svgIcons`. Other images are read from the app bundle.
struct GlassIconAssets {
  private let pointSize: CGFloat
  private let svgIcons: [String: FlutterStandardTypedData]

  init(params: [String: Any]) {
    pointSize = params.double("assetIconSize").map { CGFloat($0) } ?? 25
    svgIcons = params["svgIcons"] as? [String: FlutterStandardTypedData] ?? [:]
  }

  /// The asset scaled to fit a `pointSize` square, or nil (with a log) if it
  /// can't be found or decoded.
  func image(named name: String, tinted: Bool) -> UIImage? {
    guard let source = load(name) else {
      NSLog("liquid_glass_ios_widgets: icon asset '%@' not found or not a supported image", name)
      return nil
    }
    let fit = min(pointSize / source.size.width, pointSize / source.size.height)
    let size = CGSize(width: source.size.width * fit, height: source.size.height * fit)
    let format = UIGraphicsImageRendererFormat.preferred()
    format.opaque = false
    let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
      source.draw(in: CGRect(origin: .zero, size: size))
    }
    return image.withRenderingMode(tinted ? .alwaysTemplate : .alwaysOriginal)
  }

  private func load(_ name: String) -> UIImage? {
    if let png = svgIcons[name] {
      return UIImage(data: png.data, scale: UIScreen.main.scale)
    }
    return loadFromBundle(name)
  }

  /// Picks the best resolution variant (`3.0x/`, `2.0x/`, then the file
  /// itself), the way Flutter does.
  private func loadFromBundle(_ name: String) -> UIImage? {
    let url = URL(fileURLWithPath: name)
    let directory = url.deletingLastPathComponent().relativePath
    let file = url.lastPathComponent
    let screenScale = Int(UIScreen.main.scale.rounded())
    var candidates: [(String, CGFloat)] = []
    for scale in stride(from: max(screenScale, 1), through: 2, by: -1) {
      let variant = directory == "." ? "\(scale).0x/\(file)" : "\(directory)/\(scale).0x/\(file)"
      candidates.append((variant, CGFloat(scale)))
    }
    candidates.append((name, 1))
    for (asset, scale) in candidates {
      let key = FlutterDartProject.lookupKey(forAsset: asset)
      guard let path = Bundle.main.path(forResource: key, ofType: nil),
            let data = FileManager.default.contents(atPath: path),
            let image = UIImage(data: data, scale: scale)
      else { continue }
      return image
    }
    return nil
  }
}
