import AppKit
import FlutterMacOS

public final class LiquidGlassMacosWidgetsPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "liquid_glass_ios_widgets", binaryMessenger: registrar.messenger
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "isLiquidGlassSupported" else {
        result(FlutterMethodNotImplemented)
        return
      }
      if #available(macOS 26.0, *) { result(true) } else { result(false) }
    }
    for kind in MacGlassFactory.Kind.allCases {
      let factory = MacGlassFactory(kind, messenger: registrar.messenger, host: registrar.view)
      registrar.register(factory, withId: "liquid_glass_ios_widgets/macos/" + kind.rawValue)
    }
  }
}

typealias Options = [String: Any]

extension Dictionary where Key == String, Value == Any {
  func color(_ key: String) -> NSColor? {
    guard let argb = (self[key] as? NSNumber)?.uint32Value else { return nil }
    return NSColor(
      srgbRed: CGFloat((argb >> 16) & 255) / 255,
      green: CGFloat((argb >> 8) & 255) / 255,
      blue: CGFloat(argb & 255) / 255,
      alpha: CGFloat(argb >> 24) / 255
    )
  }

  func points(_ key: String, _ fallback: CGFloat) -> CGFloat {
    (self[key] as? NSNumber).map { CGFloat(truncating: $0) } ?? fallback
  }
}

final class MacGlassFactory: NSObject, FlutterPlatformViewFactory {
  enum Kind: String, CaseIterable { case material, button, search, editor }
  let kind: Kind
  let messenger: FlutterBinaryMessenger
  weak var host: NSView?

  init(_ kind: Kind, messenger: FlutterBinaryMessenger, host: NSView?) {
    self.kind = kind
    self.messenger = messenger
    self.host = host
  }

  func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    let options = args as? Options ?? [:]
    let view: MacGlassControl
    switch kind {
    case .material: return MacGlassMaterial(options)
    case .button: view = MacGlassButton()
    case .editor: view = MacGlassEditor()
    case .search: view = MacGlassSearch()
    }
    let channel = FlutterMethodChannel(
      name: "liquid_glass_ios_widgets/view_\(viewId)", binaryMessenger: messenger
    )
    view.host = host
    view.channel = channel
    view.configure(options)
    channel.setMethodCallHandler { [weak view] call, result in
      guard let view else { result(nil); return }
      switch call.method {
      case "update": view.configure(call.arguments as? Options ?? [:])
      case "focus": view.setFocused(call.arguments as? Bool == true)
      case "edit": (view as? MacGlassField)?.setEditingValue(call.arguments as? Options ?? [:])
      default: result(FlutterMethodNotImplemented); return
      }
      result(nil)
    }
    return view
  }
}

/// Each control owns a channel for its lifetime. Reapplying appearance or
/// action state must never replace a live field editor.
class MacGlassControl: NSView {
  weak var host: NSView?
  var channel: FlutterMethodChannel?
  private var active = true
  private var focusWhenAttached = false

  deinit { channel?.setMethodCallHandler(nil) }

  func configure(_ options: Options) {
    appearance = NSAppearance(named: options["dark"] as? Bool == true ? .darkAqua : .aqua)
    active = options["active"] as? Bool != false
    if !active { setFocused(false) }
  }

  override func hitTest(_ point: NSPoint) -> NSView? {
    active ? super.hitTest(point) : nil
  }

  var focusTarget: NSView { self }
  var ownsFocus: Bool {
    guard let responder = window?.firstResponder as? NSView else { return false }
    return responder === focusTarget || responder.isDescendant(of: self)
  }

  func setFocused(_ focused: Bool) {
    focusWhenAttached = focused && active && window == nil
    guard let window else { return }
    if focused && active && !ownsFocus {
      window.makeFirstResponder(focusTarget)
    } else if !focused && ownsFocus {
      window.makeFirstResponder(host)
    }
  }

  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    if window != nil && focusWhenAttached { setFocused(true) }
  }

  func emit(_ method: String, _ arguments: Any? = nil) {
    channel?.invokeMethod(method, arguments: arguments)
  }
}
