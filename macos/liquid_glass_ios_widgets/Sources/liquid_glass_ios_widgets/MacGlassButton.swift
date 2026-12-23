import AppKit

extension NSButton {
  // AppKit only honors contentTintColor on borderless buttons. Apply the
  // requested color to the SF Symbol itself and leave the glass bezel native.
  func setGlassSymbol(_ name: String, size: CGFloat, weight: NSFont.Weight, color: NSColor?) {
    var config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
    if let color { config = config.applying(.init(paletteColors: [color])) }
    symbolConfiguration = config
    image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
  }
}

final class MacGlassButton: MacGlassControl {
  let button = NSButton()

  override init(frame: NSRect) {
    super.init(frame: frame)
    button.target = self
    button.action = #selector(activate)
    button.autoresizingMask = [.width, .height]
    button.setButtonType(.momentaryPushIn)
    addSubview(button)
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

  override var focusTarget: NSView { button }

  override func configure(_ options: Options) {
    super.configure(options)
    let label = options["label"] as? String ?? ""
    let symbol = options["symbol"] as? String ?? ""
    let text = options["showLabel"] as? Bool == true
    button.isEnabled = options["enabled"] as? Bool == true
    button.controlSize = .large
    button.imageHugsTitle = true
    if #available(macOS 26.0, *) {
      button.bezelStyle = .glass
    } else {
      button.bezelStyle = .rounded
    }
    let foreground = options.color("foreground")
    if text, let foreground {
      button.attributedTitle = NSAttributedString(
        string: label, attributes: [.foregroundColor: foreground, .font: NSFont.systemFont(ofSize: 14)]
      )
    } else {
      button.title = text ? label : ""
    }
    button.toolTip = text ? nil : label
    button.setAccessibilityLabel(label)
    button.imagePosition = text ? .imageLeading : .imageOnly
    button.setGlassSymbol(
      symbol, size: options.points("symbolSize", 15), weight: .medium, color: foreground
    )
    button.bezelColor = options.color("tint")
  }

  @objc private func activate() { emit("press") }
}
