import AppKit

class MacGlassField: MacGlassControl {
  private(set) var glass = MacGlassMaterial(content: NSView())
  var content: NSView { glass.content }
  private var focusColor = NSColor.keyboardFocusIndicatorColor
  private var borderColor: NSColor?
  private var focused = false
  private var commandKeys: [String] = []
  private var handlesEscape = false
  var updating = false

  override init(frame: NSRect) {
    super.init(frame: frame)
    addSubview(glass)
    glass.autoresizingMask = [.width, .height]
    wantsLayer = true
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

  override func configure(_ options: Options) {
    let oldAppearance = appearance?.name
    super.configure(options)
    // A mounted NSGlassEffectView can retain its dark backdrop after a
    // switch to Aqua. Refresh the material while reusing the content,
    // including the text view, its selection and its undo manager.
    if #available(macOS 26.0, *), let oldAppearance, oldAppearance != appearance?.name,
       window != nil, let effect = glass.material as? NSGlassEffectView {
      let restoreFocus = ownsFocus
      let fieldContent = content
      effect.contentView = nil
      let replacement = MacGlassMaterial(options, content: fieldContent)
      replacement.frame = bounds
      replacement.autoresizingMask = glass.autoresizingMask
      replaceSubview(glass, with: replacement)
      glass = replacement
      if restoreFocus { setFocused(true) }
    } else {
      glass.configure(options)
    }
    focusColor = options.color("focusColor") ?? .keyboardFocusIndicatorColor
    borderColor = options.color("borderColor")
    commandKeys = options["commandKeys"] as? [String] ?? []
    handlesEscape = options["handlesEscape"] as? Bool == true
    layer?.cornerRadius = glass.layer?.cornerRadius ?? 17
    updateBorder()
    if let value = options["value"] as? Options { setEditingValue(value) }
    needsLayout = true
  }

  func focusChanged(_ value: Bool) {
    guard value != focused else { return }
    focused = value
    updateBorder()
    emit("focus", value)
  }

  private func updateBorder() {
    layer?.borderWidth = focused ? 2 : (borderColor == nil ? 0 : 1)
    layer?.borderColor = (focused ? focusColor : borderColor)?.cgColor
  }

  override func hitTest(_ point: NSPoint) -> NSView? {
    guard let target = super.hitTest(point) else { return nil }
    // The glass insets are part of the field. Keep native hits on the
    // editor, scroll view and inset action (including its tracking area).
    if target === content || target === glass || target === glass.material || target === self {
      return focusTarget
    }
    return target
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if ownsFocus,
       event.modifierFlags.intersection([.command, .control, .option, .shift]) == .command,
       let key = event.charactersIgnoringModifiers?.lowercased(), commandKeys.contains(key) {
      emit("command", key)
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

  func handleEscape(_ selector: Selector) -> Bool {
    if handlesEscape && selector == #selector(NSResponder.cancelOperation(_:)) {
      emit("escape")
      return true
    }
    return false
  }

  func setEditingValue(_ value: Options) {}

  func publish(_ text: String, editor: NSTextView?) {
    guard !updating else { return }
    let range = editor?.selectedRange() ?? NSRange(location: text.utf16.count, length: 0)
    var result: Options = [
      "text": text, "start": range.location, "end": NSMaxRange(range),
    ]
    if let editor, editor.hasMarkedText() {
      let marked = editor.markedRange()
      result["composingStart"] = marked.location
      result["composingEnd"] = NSMaxRange(marked)
    }
    emit("edit", result)
  }

  func selection(_ value: Options, in text: String) -> NSRange {
    let length = text.utf16.count
    let start = value["start"] as? Int ?? -1
    let end = value["end"] as? Int ?? -1
    guard start >= 0, end >= start, end <= length else {
      return NSRange(location: length, length: 0)
    }
    return NSRange(location: start, length: end - start)
  }
}

private final class SearchInput: NSSearchField {
  var onFocus: (() -> Void)?

  override func becomeFirstResponder() -> Bool {
    let success = super.becomeFirstResponder()
    if success { onFocus?() }
    return success
  }
}

final class MacGlassSearch: MacGlassField, NSSearchFieldDelegate {
  private let field = SearchInput()

  override init(frame: NSRect) {
    super.init(frame: frame)
    // AppKit's borderless editor spans the entire search field, covering
    // the magnifier and intercepting clicks on Clear. Keep its native bezel
    // geometry and let the glass supply the background and focus border.
    field.controlSize = .large
    field.drawsBackground = false
    field.focusRingType = .none
    field.sendsSearchStringImmediately = true
    field.sendsWholeSearchString = false
    field.delegate = self
    field.target = self
    field.action = #selector(searchChanged)
    field.onFocus = { [weak self] in self?.focusChanged(true) }
    content.addSubview(field)
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

  override var focusTarget: NSView { field }

  override var ownsFocus: Bool {
    super.ownsFocus || (field.currentEditor() != nil && window?.firstResponder === field.currentEditor())
  }

  override func configure(_ options: Options) {
    super.configure(options)
    let placeholder = options["placeholder"] as? String ?? ""
    field.placeholderAttributedString = NSAttributedString(
      string: placeholder,
      attributes: [.foregroundColor: options.color("placeholderColor") ?? NSColor.placeholderTextColor]
    )
    field.setAccessibilityLabel(placeholder)
    field.font = .systemFont(ofSize: options.points("fontSize", 14))
    field.textColor = options.color("foreground") ?? .labelColor
  }

  override func layout() {
    super.layout()
    field.frame = bounds
  }

  override func setEditingValue(_ value: Options) {
    updating = true
    defer { updating = false }
    let text = value["text"] as? String ?? ""
    if field.stringValue != text { field.stringValue = text }
    if let editor = field.currentEditor() { editor.selectedRange = selection(value, in: text) }
  }

  @objc private func searchChanged() {
    publish(field.stringValue, editor: field.currentEditor() as? NSTextView)
  }

  func controlTextDidBeginEditing(_ notification: Notification) { focusChanged(true) }
  func controlTextDidEndEditing(_ notification: Notification) { focusChanged(false) }
  func controlTextDidChange(_ notification: Notification) { searchChanged() }

  func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
    !textView.hasMarkedText() && handleEscape(selector)
  }
}
