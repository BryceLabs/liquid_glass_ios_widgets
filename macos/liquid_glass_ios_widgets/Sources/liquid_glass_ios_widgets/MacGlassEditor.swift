import AppKit

private final class PlainTextView: NSTextView {
  var onFocus: ((Bool) -> Void)?

  override func becomeFirstResponder() -> Bool {
    let success = super.becomeFirstResponder()
    if success { onFocus?(true) }
    return success
  }

  override func resignFirstResponder() -> Bool {
    let success = super.resignFirstResponder()
    if success { onFocus?(false) }
    return success
  }
}

final class MacGlassEditor: MacGlassField, NSTextViewDelegate {
  private let editor = PlainTextView()
  private let viewport = NSScrollView()
  private let placeholder = NSTextField(labelWithString: "")
  private let action = NSButton()
  private let undo = UndoManager()
  private var maxLines = 5
  private var minimumHeight: CGFloat = 36
  private var lastHeight: CGFloat = 0
  private var submitOnReturn = false

  override init(frame: NSRect) {
    super.init(frame: frame)
    editor.isRichText = false
    editor.importsGraphics = false
    editor.drawsBackground = false
    editor.allowsUndo = true
    editor.isHorizontallyResizable = false
    editor.isVerticallyResizable = true
    editor.autoresizingMask = [.width]
    editor.textContainer?.widthTracksTextView = true
    editor.textContainer?.lineFragmentPadding = 0
    editor.textContainerInset = .zero
    editor.delegate = self
    editor.onFocus = { [weak self] in self?.focusChanged($0) }
    viewport.drawsBackground = false
    viewport.documentView = editor
    viewport.hasHorizontalScroller = false
    viewport.hasVerticalScroller = false
    viewport.automaticallyAdjustsContentInsets = false
    placeholder.lineBreakMode = .byTruncatingTail
    placeholder.setAccessibilityElement(false)
    content.addSubview(placeholder)
    content.addSubview(viewport)
    action.target = self
    action.action = #selector(submit)
    action.imagePosition = .imageOnly
    action.controlSize = .regular
    if #available(macOS 26.0, *) {
      action.bezelStyle = .glass
    } else {
      action.bezelStyle = .circular
    }
    content.addSubview(action)
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

  override var focusTarget: NSView { editor }

  override func configure(_ options: Options) {
    super.configure(options)
    maxLines = max(1, options["maxLines"] as? Int ?? 5)
    minimumHeight = options.points("minimumHeight", 36)
    submitOnReturn = options["submitOnReturn"] as? Bool == true
    let font = NSFont.systemFont(ofSize: options.points("fontSize", 14))
    if editor.font != font { editor.font = font }
    editor.textColor = options.color("foreground") ?? .labelColor
    editor.insertionPointColor = options.color("focusColor") ?? .textColor
    placeholder.font = font
    placeholder.stringValue = options["placeholder"] as? String ?? ""
    placeholder.textColor = options.color("placeholderColor") ?? .placeholderTextColor
    editor.setAccessibilityLabel(placeholder.stringValue)
    action.isHidden = options["showAction"] as? Bool != true
    let label = options["actionLabel"] as? String ?? ""
    action.toolTip = label
    action.setAccessibilityLabel(label)
    action.setGlassSymbol(
      options["actionSymbol"] as? String ?? "arrow.up", size: 14,
      weight: .bold, color: options.color("actionForeground")
    )
    action.bezelColor = options.color("actionTint")
  }

  override func setEditingValue(_ value: Options) {
    updating = true
    defer { updating = false }
    let text = value["text"] as? String ?? ""
    if editor.string != text {
      editor.string = text
      undo.removeAllActions()
    }
    let range = selection(value, in: text)
    if editor.selectedRange() != range { editor.setSelectedRange(range) }
    placeholder.isHidden = !text.isEmpty
    needsLayout = true
  }

  override func layout() {
    super.layout()
    guard bounds.width > 0, let manager = editor.layoutManager,
          let container = editor.textContainer, let font = editor.font else { return }
    let line = ceil(manager.defaultLineHeight(for: font))
    let inset = max(4, floor((minimumHeight - line) / 2))
    let width = max(1, bounds.width - 13 - (action.isHidden ? 13 : 36))
    let height = max(1, bounds.height - 2 * inset)
    let frame = NSRect(x: 13, y: inset, width: width, height: height)
    viewport.frame = frame
    placeholder.frame = NSRect(x: frame.minX, y: frame.maxY - line, width: width, height: line)
    action.frame = NSRect(x: bounds.width - 31, y: (minimumHeight - 26) / 2, width: 26, height: 26)
    editor.minSize = NSSize(width: 0, height: height)
    editor.setFrameSize(NSSize(width: width, height: max(height, editor.frame.height)))
    manager.ensureLayout(for: container)
    // A trailing newline adds an empty line outside the last glyph's used rect.
    let used = ceil(max(manager.usedRect(for: container).maxY, manager.extraLineFragmentRect.maxY))
    editor.setFrameSize(NSSize(width: width, height: max(height, used)))
    let target = max(minimumHeight, min(line * CGFloat(maxLines), used) + 2 * inset)
    if lastHeight != target {
      lastHeight = target
      emit("height", Double(target))
    }
    if ownsFocus { editor.scrollRangeToVisible(editor.selectedRange()) }
  }

  func undoManager(for view: NSTextView) -> UndoManager? { undo }

  func textDidChange(_ notification: Notification) {
    placeholder.isHidden = !editor.string.isEmpty
    publish(editor.string, editor: editor)
    needsLayout = true
  }

  func textViewDidChangeSelection(_ notification: Notification) {
    publish(editor.string, editor: editor)
  }

  @objc private func submit() {
    guard !editor.hasMarkedText() else { return }
    emit("submit")
  }

  func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
    guard !textView.hasMarkedText() else { return false }
    if selector == #selector(NSResponder.insertNewline(_:)), submitOnReturn,
       NSApp.currentEvent?.modifierFlags.contains(.shift) != true {
      submit()
      return true
    }
    return handleEscape(selector)
  }
}
