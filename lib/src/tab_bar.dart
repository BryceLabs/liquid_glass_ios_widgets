import 'package:flutter/cupertino.dart';

import 'asset_icon.dart';
import 'native_glass_view.dart';
import 'types.dart';

/// One item of a [LiquidGlassTabBar].
///
/// The icon is either an SF Symbol ([systemImage]) or an image from the app's
/// Flutter assets ([assetImage]). When both are given, the asset wins.
class LiquidGlassTabItem {
  const LiquidGlassTabItem({
    required this.label,
    this.systemImage,
    this.selectedSystemImage,
    this.assetImage,
    this.selectedAssetImage,
    this.tintAssetImage = true,
    this.badge,
    this.selectedEffect = LiquidGlassTabIconEffect.bounce,
  }) : assert(
         systemImage != null || assetImage != null,
         'Give the tab an icon: systemImage or assetImage.',
       );

  final String label;

  /// SF Symbols name, e.g. `'house'`.
  final String? systemImage;

  /// SF Symbols name used when selected, e.g. `'house.fill'`.
  final String? selectedSystemImage;

  /// Path of an image in the app's Flutter assets, e.g.
  /// `'assets/icons/home.png'`, as listed under `flutter: assets:` in
  /// `pubspec.yaml`. Package assets use `'packages/<package>/<path>'`.
  ///
  /// SVG, PNG, JPEG, HEIC and WebP work. For the bitmap formats, resolution
  /// variants in `2.0x/` and `3.0x/` folders next to the file are picked up
  /// like in Flutter; SVG is always sharp. The image is scaled to fit the tab icon size
  /// ([LiquidGlassTabBar.iconSize], or 25 points).
  final String? assetImage;

  /// Asset image used when selected; defaults to [assetImage].
  final String? selectedAssetImage;

  /// Whether the asset image is drawn as a template in the tab bar's colors
  /// ([LiquidGlassTabBar.activeColor] and
  /// [LiquidGlassTabBar.inactiveColor]), using only its alpha channel.
  /// Set to false to keep a multicolored image's own colors.
  final bool tintAssetImage;

  /// Badge text; null hides the badge.
  final String? badge;

  /// Animation the icon plays when this tab becomes selected.
  final LiquidGlassTabIconEffect selectedEffect;

  Map<String, Object?> toMap() => {
    'label': label,
    'systemImage': systemImage,
    'selectedSystemImage': selectedSystemImage,
    'assetImage': assetImage,
    'selectedAssetImage': selectedAssetImage,
    'tintAssetImage': tintAssetImage,
    'badge': badge,
    'selectedEffect': selectedEffect.name,
  };
}

/// A native iOS tab bar (`UITabBar`), which uses Liquid Glass on iOS 26.
///
/// Typically placed at the bottom of a [Stack] over scrolling content so the
/// glass has something to refract. Controlled: rebuild with the new
/// [currentIndex] from [onTap].
class LiquidGlassTabBar extends StatefulWidget {
  const LiquidGlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.activeColor,
    this.inactiveColor,
    this.iconSize,
  }) : assert(items.length > 1);

  final List<LiquidGlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color? activeColor;
  final Color? inactiveColor;

  /// Point size of the SF Symbols, and the size asset images are scaled to
  /// fit; null keeps the system default (25 points for asset images).
  final double? iconSize;

  @override
  State<LiquidGlassTabBar> createState() => _LiquidGlassTabBarState();
}

class _LiquidGlassTabBarState extends State<LiquidGlassTabBar>
    with NativeGlassViewMixin {
  /// Apple's recommended size for custom tab bar icons.
  static const _defaultAssetIconSize = 25.0;

  @override
  String get viewType => 'tab_bar';

  @override
  Map<String, Object?> get creationParams => {
    'items': [for (final item in widget.items) item.toMap()],
    'selectedIndex': widget.currentIndex,
    'tint': widget.activeColor?.toARGB32(),
    'unselectedTint': widget.inactiveColor?.toARGB32(),
    'iconSize': widget.iconSize,
    'assetIconSize': assetIconSize,
  };

  @override
  Iterable<String> get iconAssets => [
    for (final item in widget.items) ...[
      ?item.assetImage,
      ?item.selectedAssetImage,
    ],
  ];

  @override
  double get assetIconSize => widget.iconSize ?? _defaultAssetIconSize;

  @override
  void handleEvent(String method, Object? arguments) {
    if (method == 'onTap') {
      widget.onTap(arguments! as int);
      resyncAfterFrame();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isNativeGlassPlatform) {
      final iconSize = widget.iconSize ?? 30;
      return CupertinoTabBar(
        currentIndex: widget.currentIndex,
        onTap: widget.onTap,
        activeColor: widget.activeColor,
        inactiveColor: widget.inactiveColor ?? CupertinoColors.inactiveGray,
        iconSize: iconSize,
        items: [
          for (final item in widget.items)
            BottomNavigationBarItem(
              icon: _fallbackIcon(item, item.assetImage, iconSize),
              activeIcon: _fallbackIcon(
                item,
                item.selectedAssetImage ?? item.assetImage,
                iconSize,
              ),
              label: item.label,
            ),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      height: intrinsicSize?.height ?? 62,
      child: buildNativeView(),
    );
  }

  /// Off iOS there are no SF Symbols, so only asset icons are shown.
  static Widget _fallbackIcon(
    LiquidGlassTabItem item,
    String? asset,
    double size,
  ) {
    if (asset == null) return const Icon(CupertinoIcons.circle);
    return AssetIcon(asset, size: size, tinted: item.tintAssetImage);
  }
}
