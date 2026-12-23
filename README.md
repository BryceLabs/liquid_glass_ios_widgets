# liquid_glass_ios_widgets

Native iOS and macOS **Liquid Glass** components for Flutter.

This BryceLabs fork adds AppKit controls alongside the existing iOS widgets.

## macOS

Build with Xcode 26 or later and a deployment target of macOS 12 or later.
Call `await MacLiquidGlass.isSupported()` after initializing Flutter bindings.
It returns true on macOS 26 or later when this plugin is registered.
Only mount the Mac widgets on macOS. On older Macs, the material uses
an in-window visual effect and the buttons use standard AppKit styling.

| Widget | AppKit implementation |
| --- | --- |
| `MacLiquidGlassButton` | `NSButton` with a glass bezel, SF Symbol and optional title |
| `MacLiquidGlassField` | Plain `NSTextView` in an `NSGlassEffectView`, with optional inset action |
| `MacLiquidGlassField(search: true)` | `NSSearchField` with a native clear button |
| `MacLiquidGlassMaterial` | Decorative material that leaves hit testing to Flutter |

Pass a bounded width to fields and labeled buttons. Use the app's brightness
for `dark`. The controller and focus node belong to the calling widget.

```dart
MacLiquidGlassField(
  controller: controller,
  focusNode: focusNode,
  dark: dark,
  placeholder: 'Message',
  maxLines: 7,
  actionLabel: canSubmit ? 'Send' : null,
  onSubmitted: submit,
  commandKeys: {'f': openFind},
)
```

With `onSubmitted` set, Return submits and Shift-Return inserts a newline.
The editor reports its wrapped height and scrolls at `maxLines`. A null
`actionLabel` hides the button. Update `solidColor` and `borderColor` to
keep editing with an opaque field when accessibility preferences change.

## iOS

Each widget is backed by a real SwiftUI / UIKit view through a platform view
(`UiKitView`). You get the system look and behavior: refraction, the
glass thumb on sliders and switches, the press shimmer, and the floating tab bar.

| Widget | Native component |
| --- | --- |
| `LiquidGlassButton` / `LiquidGlassButton.icon` | SwiftUI `Button` + `.buttonStyle(.glass)` / `.glassProminent` |
| `LiquidGlassSwitch` | `UISwitch` |
| `LiquidGlassSlider` | SwiftUI `Slider` |
| `LiquidGlassSegmentedControl` | SwiftUI `Picker` + `.pickerStyle(.segmented)` |
| `LiquidGlassContainer` | UIKit `UIGlassEffect`, with a Flutter child on top |
| `LiquidGlassTabBar` | `UITabBar` |

## iOS requirements
- **Flutter 3.44+** (Dart 3.12+).
- Building requires **Xcode 26+** (iOS 26 SDK).
- The iOS deployment target must be **15.0** or higher.
- Real Liquid Glass renders on **iOS 26+**. On iOS 15–18 the same widgets use
  native materials and `.bordered` button styles.
- On non-iOS platforms (e.g. widget tests) the widgets render Cupertino
  fallbacks.

The plugin supports both Swift Package Manager (the default for new Flutter
apps) and CocoaPods. New Flutter apps target iOS 13, so raise the minimum iOS
version to 15.0:

- **Swift Package Manager:** open `ios/Runner.xcworkspace` in Xcode, select the
  Runner target and set *Minimum Deployments* to 15.0 (this sets
  `IPHONEOS_DEPLOYMENT_TARGET = 15.0` in `ios/Runner.xcodeproj/project.pbxproj`).
- **CocoaPods** (apps with an `ios/Podfile`): also set the platform there:

  ```ruby
  platform :ios, '15.0'
  ```

## iOS usage

```dart
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

LiquidGlassButton(
  label: 'Share',
  systemImage: 'square.and.arrow.up', // SF Symbols name
  onPressed: () {},
);

LiquidGlassButton.icon(
  systemImage: 'plus',
  style: LiquidGlassButtonStyle.prominent,
  tint: Colors.orange,
  onPressed: () {},
);

LiquidGlassSwitch(
  value: enabled,
  onChanged: (value) => setState(() => enabled = value),
);

LiquidGlassSlider(
  value: volume,
  onChanged: (value) => setState(() => volume = value),
);

LiquidGlassSegmentedControl(
  selectedIndex: index,
  onChanged: (i) => setState(() => index = i),
  segments: const [
    LiquidGlassSegment(label: 'Day'),
    LiquidGlassSegment(label: 'Week'),
    LiquidGlassSegment(systemImage: 'calendar'),
  ],
);

LiquidGlassContainer(
  shape: const LiquidGlassShape.rect(cornerRadius: 24),
  padding: const EdgeInsets.all(16),
  child: const Text('Flutter content on native glass'),
);
```

The tab bar is meant to float over content, so the glass has something to
refract:

```dart
Stack(
  children: [
    content,
    Positioned(
      left: 0,
      right: 0,
      bottom: MediaQuery.paddingOf(context).bottom,
      child: LiquidGlassTabBar(
        currentIndex: tab,
        onTap: (i) => setState(() => tab = i),
        items: const [
          LiquidGlassTabItem(label: 'Home', systemImage: 'house', selectedSystemImage: 'house.fill'),
          LiquidGlassTabItem(label: 'Search', systemImage: 'magnifyingglass'),
          LiquidGlassTabItem(
            label: 'Settings',
            systemImage: 'gearshape',
            selectedEffect: LiquidGlassTabIconEffect.rotate,
          ),
        ],
      ),
    ),
  ],
);
```

A tab's icon animates when it's selected. The default is a bounce; set
`selectedEffect` to `wiggle`, `rotate`, `scale`, `pulse`, `breathe` or `none`
for each item.

### Custom icons: SVG and images from your assets

Instead of an SF Symbol, tabs, buttons and segments can show an SVG or an image
from your Flutter assets:

```dart
LiquidGlassTabItem(
  label: 'Favorites',
  assetImage: 'assets/icons/heart.svg',
  selectedAssetImage: 'assets/icons/heart_fill.svg', // optional
),

LiquidGlassButton.icon(
  assetImage: 'assets/icons/plus.svg',
  onPressed: () {},
),

LiquidGlassSegment(assetImage: 'assets/icons/list.svg'),
```

- List the files under `flutter: assets:` in `pubspec.yaml`, as for any
  Flutter asset.
- SVG, PNG, JPEG, HEIC and WebP work. For the bitmap formats, add `2.0x/` and
  `3.0x/` variants next to the file so the icon stays sharp; SVG doesn't need
  them.
- SVG files are drawn with [`flutter_svg`](https://pub.dev/packages/flutter_svg),
  so its limitations apply.
- The image is scaled to fit `iconSize`. The default is 25 points in a tab bar
  and 16 to 22 in a button, depending on its `size`. Segments always use 18.
- By default only the image's alpha channel is used, and it's drawn in the
  component's own colors, like an SF Symbol. Set `tintAssetImage: false` to keep
  a multicolored image's own colors.
- A widget appears once its SVG icons are loaded, usually within a few
  milliseconds. To load them ahead of time, call
  `LiquidGlass.precacheSvgIcons(context, ['assets/icons/plus.svg'], size: 20)`
  with the size they're shown at.

`LiquidGlassContainer` takes any Flutter child, so use `SvgPicture` there.

### Checking for Liquid Glass support

`LiquidGlass.isSupportLiquidGlass` is a synchronous `bool`. It's `true` on
iOS 26+ and `false` on older iOS versions and other platforms, so you can use
it directly in `build`:

```dart
if (LiquidGlass.isSupportLiquidGlass) {
  // real Liquid Glass
}
```

`LiquidGlassAdaptive` shows its first widget when Liquid Glass is supported
and its second widget otherwise:

```dart
LiquidGlassAdaptive(
  glass: LiquidGlassButton(label: 'Save', onPressed: save),
  fallback: CupertinoButton.filled(onPressed: save, child: const Text('Save')),
);
```

`await LiquidGlass.isSupported()` asks the native side for the same
answer.

## How the iOS controls work

```
Flutter widget ──creationParams──▶ UiKitView ──▶ FlutterPlatformViewFactory
      ▲                                                  │
      │   MethodChannel "liquid_glass_ios_widgets/view_<id>"
      │     Dart → iOS: update(params)                   ▼
      └──── iOS → Dart: onPressed / onChanged / …   UIHostingController(SwiftUI view)
                        intrinsicSize                 or a UIKit control
```

- Each native view gets its own method channel. When the widget rebuilds with
  new parameters, the whole parameter map is sent with `update`.
- Widgets without an explicit size, such as buttons and the segmented
  control, are sized from the size the native side measures and reports
  (`intrinsicSize`).
- Controls are **controlled**: rebuild with the new value in `onChanged`. If
  you don't, the native control snaps back to the value you passed.

## iOS dark mode

Native views follow the **Flutter theme's** brightness
(`CupertinoTheme.brightnessOf(context)`, which inside a `MaterialApp` comes
from the Material theme), not the iOS system appearance. So an in-app
light/dark switch (`ThemeMode`) applies to the native components too.

## iOS limitations

- **Light theme on a dark system.** As of iOS 26, the Liquid Glass material
  follows the device's system appearance and can't be lightened per view, so
  with the system in dark mode and the app in a light theme, glass surfaces
  stay dark. The text and controls inside them follow the app theme. A dark
  app theme on a light system works fully.

- **Performance.** Every widget is a separate platform view. Dozens of them
  in a scrolling list cost more than plain Flutter widgets.
- **No morphing between widgets.** `GlassEffectContainer` merging and morphing
  only works inside a single SwiftUI hierarchy, so it can't happen between
  separate Flutter widgets.
- The glass refracts content Flutter draws *behind* the platform view. Content
  drawn *on top* of it (e.g. `LiquidGlassContainer.child`) is not refracted.
- Icons are SF Symbols names (`'heart.fill'`) or asset files, not Flutter
  `IconData`.

## Example

```bash
cd example && flutter run
```
