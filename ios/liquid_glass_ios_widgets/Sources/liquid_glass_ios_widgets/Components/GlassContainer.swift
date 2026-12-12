import SwiftUI
import UIKit

final class GlassContainerModel: GlassViewModel {
  @Published var variant: String?
  @Published var tint: Color?
  @Published var interactive = false
  @Published var shape = GlassShape(kind: nil, cornerRadius: nil)

  init(params: [String: Any]) {
    update(with: params)
  }

  /// Dart sizes the container by its Flutter child.
  var reportsIntrinsicSize: Bool { false }

  func update(with params: [String: Any]) {
    variant = params.string("variant")
    tint = params.color("tint")
    interactive = params.bool("interactive") ?? false
    shape = GlassShape(kind: params.string("shape"), cornerRadius: params.double("cornerRadius"))
  }
}

/// A bare Liquid Glass surface. Flutter draws the container's child on top.
struct GlassContainerView: View {
  @ObservedObject var model: GlassContainerModel
  let events: GlassEventEmitter

  var body: some View {
    if #available(iOS 26.0, *) {
      if model.shape.kind == "circle" {
        surface
          .aspectRatio(1, contentMode: .fit)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        surface
      }
    } else {
      Color.clear
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(model.shape)
        .glassMaterial(variant: model.variant, tint: model.tint, in: model.shape)
        .onTapGesture {
          if model.interactive {
            events.send("onTap")
          }
        }
    }
  }

  @available(iOS 26.0, *)
  private var surface: some View {
    GlassSurface(
      variant: model.variant,
      tint: model.tint,
      shape: model.shape,
      onTap: model.interactive ? { events.send("onTap") } : nil
    )
  }
}

/// UIKit glass that reacts to touches while [onTap] is set.
///
/// SwiftUI's `.glassEffect(.regular.interactive())` ignores touches when it has
/// no content of its own, and here the content is drawn by Flutter.
@available(iOS 26.0, *)
private struct GlassSurface: UIViewRepresentable {
  let variant: String?
  let tint: Color?
  let shape: GlassShape
  let onTap: (() -> Void)?

  func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  func makeUIView(context: Context) -> UIVisualEffectView {
    let view = UIVisualEffectView()
    view.addGestureRecognizer(
      UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped))
    )
    return view
  }

  func updateUIView(_ view: UIVisualEffectView, context: Context) {
    context.coordinator.onTap = onTap

    let effect = UIGlassEffect(style: variant == "clear" ? .clear : .regular)
    effect.tintColor = tint.map { UIColor($0) }
    effect.isInteractive = onTap != nil
    view.effect = effect
    view.cornerConfiguration =
      shape.kind == "rect" ? .corners(radius: .fixed(shape.cornerRadius)) : .capsule()
  }

  final class Coordinator: NSObject {
    var onTap: (() -> Void)?

    @objc func tapped() {
      onTap?()
    }
  }
}
