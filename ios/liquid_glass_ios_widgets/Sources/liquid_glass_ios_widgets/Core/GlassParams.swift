import Flutter
import SwiftUI
import UIKit

// MARK: - Reading parameters sent from Dart

extension Dictionary where Key == String, Value == Any {
  func string(_ key: String) -> String? {
    guard let value = self[key] as? String, !value.isEmpty else { return nil }
    return value
  }

  func bool(_ key: String) -> Bool? {
    (self[key] as? NSNumber)?.boolValue
  }

  func double(_ key: String) -> Double? {
    (self[key] as? NSNumber)?.doubleValue
  }

  func int(_ key: String) -> Int? {
    (self[key] as? NSNumber)?.intValue
  }

  /// Colors are sent from Dart as 32-bit ARGB integers.
  func color(_ key: String) -> Color? {
    uiColor(key).map { Color($0) }
  }

  func uiColor(_ key: String) -> UIColor? {
    guard let argb = (self[key] as? NSNumber)?.int64Value else { return nil }
    return UIColor(argb: argb)
  }

  func maps(_ key: String) -> [[String: Any]] {
    self[key] as? [[String: Any]] ?? []
  }
}

extension UIColor {
  convenience init(argb: Int64) {
    let value = UInt32(truncatingIfNeeded: argb)
    self.init(
      red: CGFloat((value >> 16) & 0xFF) / 255,
      green: CGFloat((value >> 8) & 0xFF) / 255,
      blue: CGFloat(value & 0xFF) / 255,
      alpha: CGFloat((value >> 24) & 0xFF) / 255
    )
  }
}

// MARK: - Shared value types

extension ControlSize {
  init(name: String?) {
    switch name {
    case "mini": self = .mini
    case "small": self = .small
    case "large": self = .large
    case "extraLarge":
      if #available(iOS 17.0, *) {
        self = .extraLarge
      } else {
        self = .large
      }
    default: self = .regular
    }
  }
}

/// A shape that can be described from Dart: `capsule`, `circle` or `rect`
/// (continuous rounded rectangle with `cornerRadius`).
struct GlassShape: Shape {
  var kind: String
  var cornerRadius: CGFloat

  init(kind: String?, cornerRadius: Double?) {
    self.kind = kind ?? "capsule"
    self.cornerRadius = CGFloat(cornerRadius ?? 16)
  }

  func path(in rect: CGRect) -> Path {
    switch kind {
    case "circle":
      return Circle().path(in: rect)
    case "rect":
      return RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).path(in: rect)
    default:
      return Capsule(style: .continuous).path(in: rect)
    }
  }
}

// MARK: - Liquid Glass with graceful fallback

extension View {
  /// A material that stands in for glass below iOS 26.
  func glassMaterial(variant: String?, tint: Color?, in shape: GlassShape) -> some View {
    background(
      shape
        .fill(variant == "clear" ? .ultraThinMaterial : .regularMaterial)
        .overlay(shape.fill(tint ?? .clear).opacity(0.35))
    )
  }

  /// `.glass` / `.glassProminent` on iOS 26+, `.bordered` / `.borderedProminent` below.
  @ViewBuilder
  func glassButtonStyle(prominent: Bool) -> some View {
    if #available(iOS 26.0, *) {
      if prominent {
        buttonStyle(.glassProminent)
      } else {
        buttonStyle(.glass)
      }
    } else {
      if prominent {
        buttonStyle(.borderedProminent)
      } else {
        buttonStyle(.bordered)
      }
    }
  }

  @ViewBuilder
  func optionalTint(_ color: Color?) -> some View {
    if let color {
      tint(color)
    } else {
      self
    }
  }

  @ViewBuilder
  func optionalForeground(_ color: Color?) -> some View {
    if let color {
      foregroundStyle(color)
    } else {
      self
    }
  }
}

// MARK: - Appearance

extension UIUserInterfaceStyle {
  /// The Flutter theme's brightness (`"light"` / `"dark"`), so native views
  /// match the app's theme even when it differs from the iOS appearance.
  init(brightness params: [String: Any]) {
    switch params.string("brightness") {
    case "dark": self = .dark
    case "light": self = .light
    default: self = .unspecified
    }
  }
}

extension ColorScheme {
  init?(_ style: UIUserInterfaceStyle) {
    switch style {
    case .dark: self = .dark
    case .light: self = .light
    default: return nil
    }
  }
}

extension UIView {
  /// Applies the Flutter theme's brightness to this view and its subviews.
  /// Trait overrides only propagate on layout, which Flutter doesn't trigger
  /// for a theme change, so layout is forced.
  func applyInterfaceStyle(from params: [String: Any]) {
    let style = UIUserInterfaceStyle(brightness: params)
    guard overrideUserInterfaceStyle != style else { return }
    overrideUserInterfaceStyle = style
    setNeedsLayout()
    layoutIfNeeded()
  }
}

// MARK: - Container and snapshots

/// The root of every platform view.
///
/// Native views go into [content], which extends `margin` points past every
/// edge of the container. Glass casts a shadow and swells while pressed, and
/// a snapshot of the container itself would cut both off at its bounds.
final class GlassContainerUIView: UIView {
  let content = UIView()
  private let margin: CGFloat = 32

  override init(frame: CGRect) {
    super.init(frame: frame)
    content.frame = bounds.insetBy(dx: -margin, dy: -margin)
    content.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(content)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  /// The bounds of the container in the coordinates of [content].
  var contentFrame: CGRect {
    CGRect(origin: CGPoint(x: margin, y: margin), size: bounds.size)
  }

  /// Renders the view as it currently appears on screen, glass included, as
  /// premultiplied RGBA pixels for Dart's `decodeImageFromPixels`.
  ///
  /// Dart shows the snapshot in place of the platform view during route
  /// transitions. Raw pixels skip PNG encoding and decoding.
  func snapshot() -> [String: Any]? {
    guard let window, bounds.width > 0, bounds.height > 0 else { return nil }
    let area = content.bounds
    let scale = window.traitCollection.displayScale
    let width = Int(ceil(area.width * scale))
    let height = Int(ceil(area.height * scale))
    var pixels = Data(count: width * height * 4)
    let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
          data: buffer.baseAddress,
          width: width,
          height: height,
          bitsPerComponent: 8,
          bytesPerRow: width * 4,
          space: colorSpace,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        )
      else { return false }
      // UIKit draws top-down, Core Graphics bitmaps are bottom-up.
      context.translateBy(x: 0, y: CGFloat(height))
      context.scaleBy(x: scale, y: -scale)
      UIGraphicsPushContext(context)
      defer { UIGraphicsPopContext() }
      return content.drawHierarchy(in: area, afterScreenUpdates: false)
    }
    guard drawn else { return nil }
    return [
      "width": width,
      "height": height,
      "margin": Double(margin),
      "pixels": FlutterStandardTypedData(bytes: pixels),
    ]
  }
}
