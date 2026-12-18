import 'package:flutter/cupertino.dart';

import 'asset_icon.dart';
import 'native_glass_view.dart';
import 'types.dart';

/// A native iOS Liquid Glass button (`Button` with `.glass` / `.glassProminent` style).
///
/// Without [width] / [height] the button sizes itself to its native content.
/// Give an explicit size (e.g. `width: double.infinity` inside a bounded
/// parent) to stretch the glass.
///
/// The icon is either an SF Symbol ([systemImage], e.g. `'heart.fill'`) or an
/// image from the app's Flutter assets ([assetImage]). When both are given,
/// the asset wins.
class LiquidGlassButton extends StatefulWidget {
  const LiquidGlassButton({
    super.key,
    required this.onPressed,
    this.label,
    this.systemImage,
    this.assetImage,
    this.tintAssetImage = true,
    this.style = LiquidGlassButtonStyle.glass,
    this.tint,
    this.foregroundColor,
    this.shape = const LiquidGlassShape.capsule(),
    this.size = LiquidGlassControlSize.regular,
    this.iconSize,
    this.width,
    this.height,
  }) : assert(
         label != null || systemImage != null || assetImage != null,
         'Give the button a label or an icon.',
       );

  /// A circular, icon-only glass button.
  const LiquidGlassButton.icon({
    super.key,
    required this.onPressed,
    this.systemImage,
    this.assetImage,
    this.tintAssetImage = true,
    this.style = LiquidGlassButtonStyle.glass,
    this.tint,
    this.foregroundColor,
    this.size = LiquidGlassControlSize.regular,
    this.iconSize,
    double dimension = 48,
  }) : assert(
         systemImage != null || assetImage != null,
         'Give the button an icon: systemImage or assetImage.',
       ),
       label = null,
       shape = const LiquidGlassShape.circle(),
       width = dimension,
       height = dimension;

  /// Called on tap. The button is disabled when null.
  final VoidCallback? onPressed;

  final String? label;

  /// SF Symbols name shown before (or instead of) [label].
  final String? systemImage;

  /// Path of an image in the app's Flutter assets, e.g.
  /// `'assets/icons/plus.svg'`, shown instead of [systemImage].
  ///
  /// SVG, PNG, JPEG, HEIC and WebP work. The image is scaled to fit
  /// [iconSize].
  final String? assetImage;

  /// Whether the asset image is drawn as a template in the button's
  /// foreground color, using only its alpha channel. Set to false to keep a
  /// multicolored image's own colors.
  final bool tintAssetImage;

  final LiquidGlassButtonStyle style;

  /// Glass tint. For [LiquidGlassButtonStyle.prominent] it's the fill color.
  final Color? tint;

  /// Color of the label and icon.
  final Color? foregroundColor;

  final LiquidGlassShape shape;
  final LiquidGlassControlSize size;

  /// Point size of the SF Symbol, or the size the asset image is scaled to
  /// fit; null picks one that matches [size].
  final double? iconSize;
  final double? width;
  final double? height;

  @override
  State<LiquidGlassButton> createState() => _LiquidGlassButtonState();
}

class _LiquidGlassButtonState extends State<LiquidGlassButton>
    with NativeGlassViewMixin {
  @override
  String get viewType => 'button';

  @override
  Map<String, Object?> get creationParams => {
    'label': widget.label,
    'systemImage': widget.systemImage,
    'assetImage': widget.assetImage,
    'tintAssetImage': widget.tintAssetImage,
    'assetIconSize': assetIconSize,
    'style': widget.style.name,
    'tint': widget.tint?.toARGB32(),
    'foregroundColor': widget.foregroundColor?.toARGB32(),
    'enabled': widget.onPressed != null,
    'shape': widget.shape.kind,
    'cornerRadius': widget.shape.cornerRadius,
    'size': widget.size.name,
    'iconSize': widget.iconSize,
    'expandWidth': widget.width != null,
    'expandHeight': widget.height != null,
  };

  @override
  Iterable<String> get iconAssets => [?widget.assetImage];

  @override
  double get assetIconSize =>
      widget.iconSize ??
      switch (widget.size) {
        LiquidGlassControlSize.mini || LiquidGlassControlSize.small => 16,
        LiquidGlassControlSize.regular => 20,
        LiquidGlassControlSize.large || LiquidGlassControlSize.extraLarge => 22,
      };

  @override
  void handleEvent(String method, Object? arguments) {
    if (method == 'onPressed') widget.onPressed?.call();
  }

  Size get _estimatedSize {
    final height = switch (widget.size) {
      LiquidGlassControlSize.mini => 24.0,
      LiquidGlassControlSize.small => 30.0,
      LiquidGlassControlSize.regular => 36.0,
      LiquidGlassControlSize.large => 48.0,
      LiquidGlassControlSize.extraLarge => 56.0,
    };
    final text = (widget.label?.length ?? 0) * 9.0;
    final hasIcon = widget.systemImage != null || widget.assetImage != null;
    final icon = hasIcon ? 24.0 : 0.0;
    return Size(text + icon + 32, height);
  }

  @override
  Widget build(BuildContext context) {
    if (!isNativeGlassPlatform) return _fallback();

    final measured = intrinsicSize ?? _estimatedSize;
    return SizedBox(
      width: widget.width ?? measured.width,
      height: widget.height ?? measured.height,
      child: buildNativeView(),
    );
  }

  Widget _fallback() {
    final label = widget.label;
    // Off iOS there are no SF Symbols, so only asset icons are shown.
    final icon = switch (widget.assetImage) {
      final asset? => AssetIcon(
        asset,
        size: assetIconSize,
        tinted: widget.tintAssetImage,
      ),
      null => null,
    };
    final child = switch ((icon, label)) {
      (final icon?, final label?) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [icon, const SizedBox(width: 8), Text(label)],
      ),
      (null, final label?) => Text(label),
      (final icon, null) => icon ?? const Icon(CupertinoIcons.circle),
    };
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: widget.style == LiquidGlassButtonStyle.prominent
          ? CupertinoButton.filled(onPressed: widget.onPressed, child: child)
          : CupertinoButton.tinted(onPressed: widget.onPressed, child: child),
    );
  }
}
