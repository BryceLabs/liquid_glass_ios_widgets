## Unreleased

- Add macOS AppKit glass buttons, a self-sizing editor, search fields and
  decorative material through Swift Package Manager and CocoaPods.
- Keep appearance, actions, shortcuts and text state configurable from Dart.

## 0.7.0

- SVG icons: `LiquidGlassTabItem.assetImage` and `selectedAssetImage` accept
  `.svg` files. They're rendered with `flutter_svg` at the exact size they're
  shown at.
- `LiquidGlassButton`, `LiquidGlassButton.icon` and `LiquidGlassSegment` can
  use Flutter assets as icons too (SVG, PNG, JPEG, HEIC, WebP): `assetImage`
  and `tintAssetImage`. The non-iOS fallbacks show them as well.
- Add `LiquidGlass.precacheSvgIcons` to load SVG icons ahead of time.
- `LiquidGlassButton.icon` no longer requires `systemImage`; give it a
  `systemImage` or an `assetImage`.
- New dependency: `flutter_svg`.

## 0.6.1

- Fixed `LiquidGlassContainer` with `onTap` not showing the native press
  effect. On iOS 26 the container is now a UIKit `UIGlassEffect`.
- Fixed the first glass button of the app turning into a rounded square while
  pressed, whatever its shape.
- Route transition snapshots keep the shadow and the press effect. Glass that
  closed its own page (e.g. a back button) used to turn into a square.

## 0.6.0

- Migrated to Flutter 3.44: requires Flutter 3.44+ and Dart 3.12+.
- The Swift package depends on Flutter's `FlutterFramework` package, as the
  Flutter 3.44 plugin template does.
- The example app uses Swift Package Manager only (CocoaPods removed), and
  its dependencies are upgraded.
- README explains how to set the iOS 15 deployment target in apps that use
  Swift Package Manager.

## 0.5.0

- Tabs can use images from the app's Flutter assets as icons:
  `LiquidGlassTabItem.assetImage` and `selectedAssetImage`. Resolution
  variants (`2.0x/`, `3.0x/`) are picked up, the image is scaled to fit
  `iconSize`, and it's tinted like an SF Symbol unless `tintAssetImage` is
  false. The non-iOS fallback shows asset icons too.
- `LiquidGlassTabItem.systemImage` is now optional (nullable); each item
  needs a `systemImage` or an `assetImage`.

## 0.4.0

- A tab's icon now animates when the tab is selected. The default is a bounce.
  Use `LiquidGlassTabItem.selectedEffect` with a `LiquidGlassTabIconEffect` to
  pick `wiggle`, `rotate`, `scale`, `pulse`, `breathe` or `none`.
- Changing a tab item's badge, label or icon no longer replays the selection
  animation. Existing items are now updated in place.

## 0.3.2

- Smoother route transitions: while a page is pushed over (or popped from) a
  page with Liquid Glass widgets, each native view is swapped for a snapshot
  of itself, so Flutter no longer re-composites platform views every frame.
  Covered pages keep no native views on screen at all.
- Measured sizes are remembered, so the same widget on a newly pushed page
  starts at its real size instead of jumping once measured.

## 0.3.1

- Native views now follow the Flutter theme's brightness instead of the iOS
  system appearance, so an in-app dark mode no longer leaves the tab bar and
  other components light.

## 0.3.0

- Add `LiquidGlassTabBar.iconSize` to set the point size of the tab SF Symbols.

## 0.2.0

- Add `LiquidGlass.isSupportLiquidGlass`, a synchronous check for Liquid Glass support.
- Add `LiquidGlassAdaptive`, which shows one widget when Liquid Glass is supported and another otherwise.

## 0.1.0

- Initial release: `LiquidGlassButton`, `LiquidGlassSwitch`, `LiquidGlassSlider`,
  `LiquidGlassSegmentedControl`, `LiquidGlassContainer`, `LiquidGlassTabBar`.
- Material / bordered fallbacks on iOS < 26, Cupertino fallbacks on other platforms.
- CocoaPods and Swift Package Manager support.
