import AppKit

/// The content belongs to AppKit's glass hierarchy, including during resize.
/// A material without content is a non-interactive backing for Flutter.
final class MacGlassMaterial: NSView {
  let content: NSView
  let material: NSView
  private let decorative: Bool

  init(_ options: Options = [:], content: NSView? = nil) {
    self.content = content ?? NSView()
    decorative = content == nil
    if #available(macOS 26.0, *) {
      let glass = NSGlassEffectView()
      glass.style = .regular
      #if compiler(>=6.4)
      if #available(macOS 27.0, *) {
        glass.effectIsInteractive = !decorative
      }
      #endif
      glass.contentView = self.content
      material = glass
    } else {
      let effect = NSVisualEffectView()
      effect.material = .popover
      effect.blendingMode = .withinWindow
      effect.addSubview(self.content)
      material = effect
    }
    super.init(frame: .zero)
    setAccessibilityElement(false)
    wantsLayer = true
    layer?.masksToBounds = true
    addSubview(material)
    material.autoresizingMask = [.width, .height]
    self.content.autoresizingMask = [.width, .height]
    if decorative {
      appearance = NSAppearance(named: options["dark"] as? Bool == true ? .darkAqua : .aqua)
    }
    configure(options)
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

  override func layout() {
    super.layout()
    material.frame = bounds
    content.frame = material.bounds
  }

  override func hitTest(_ point: NSPoint) -> NSView? {
    decorative ? nil : super.hitTest(point)
  }

  func configure(_ options: Options) {
    let radius = options.points("radius", 17)
    layer?.cornerRadius = radius
    if #available(macOS 26.0, *), let glass = material as? NSGlassEffectView {
      glass.cornerRadius = radius
      glass.tintColor = options.color("tint")
    }
    content.wantsLayer = true
    content.layer?.backgroundColor = options.color("solidColor")?.cgColor
  }
}
