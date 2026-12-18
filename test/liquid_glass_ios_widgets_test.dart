import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 12">'
    '<rect width="24" height="12"/></svg>';

/// Serves [_svg] for every asset except those named `missing`.
class _SvgBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.contains('missing')) throw FlutterError('No asset $key');
    return ByteData.sublistView(Uint8List.fromList(_svg.codeUnits));
  }
}

/// Lets SVG icons load, which needs real async work.
Future<void> _loadSvgs(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump();
}

final _iOS = TargetPlatformVariant.only(TargetPlatform.iOS);
final _android = TargetPlatformVariant.only(TargetPlatform.android);

Widget _wrap(Widget child) => CupertinoApp(home: Center(child: child));

Map<String, Object?> _nativeParams(WidgetTester tester) =>
    tester.widget<UiKitView>(find.byType(UiKitView)).creationParams!
        as Map<String, Object?>;

void main() {
  group('on iOS', () {
    testWidgets('button creates a native view with its parameters', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          LiquidGlassButton(
            label: 'Go',
            systemImage: 'star',
            style: LiquidGlassButtonStyle.prominent,
            tint: const Color(0xFF112233),
            onPressed: () {},
          ),
        ),
      );

      final view = tester.widget<UiKitView>(find.byType(UiKitView));
      expect(view.viewType, 'liquid_glass_ios_widgets/button');
      final params = _nativeParams(tester);
      expect(params['label'], 'Go');
      expect(params['systemImage'], 'star');
      expect(params['style'], 'prominent');
      expect(params['tint'], 0xFF112233);
      expect(params['enabled'], isTrue);
      expect(params['expandWidth'], isFalse);
    }, variant: _iOS);

    testWidgets('icon button is a fixed-size circle', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const LiquidGlassButton.icon(
            systemImage: 'plus',
            dimension: 56,
            onPressed: null,
          ),
        ),
      );

      expect(tester.getSize(find.byType(UiKitView)), const Size(56, 56));
      final params = _nativeParams(tester);
      expect(params['shape'], 'circle');
      expect(params['enabled'], isFalse);
    }, variant: _iOS);

    testWidgets('native views get the Flutter theme brightness', (
      tester,
    ) async {
      Widget app(Brightness brightness) => CupertinoApp(
        theme: CupertinoThemeData(brightness: brightness),
        home: Center(
          child: LiquidGlassButton(label: 'Go', onPressed: () {}),
        ),
      );

      await tester.pumpWidget(app(Brightness.dark));
      expect(_nativeParams(tester)['brightness'], 'dark');

      // A new key forces a new native view with fresh creation params.
      await tester.pumpWidget(
        KeyedSubtree(key: UniqueKey(), child: app(Brightness.light)),
      );
      expect(_nativeParams(tester)['brightness'], 'light');
    }, variant: _iOS);

    testWidgets('slider converts divisions to a step', (tester) async {
      await tester.pumpWidget(
        _wrap(
          LiquidGlassSlider(
            value: 5,
            min: 0,
            max: 10,
            divisions: 4,
            onChanged: (_) {},
          ),
        ),
      );

      expect(_nativeParams(tester)['step'], 2.5);
    }, variant: _iOS);

    testWidgets('native view is swapped for a snapshot while covered', (
      tester,
    ) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['id'] as int;
          messenger.setMockMethodCallHandler(
            MethodChannel('liquid_glass_ios_widgets/view_$id'),
            (call) async {
              calls.add(call.method);
              if (call.method != 'snapshot') return null;
              return {
                'width': 1,
                'height': 1,
                'margin': 32.0,
                'pixels': Uint8List.fromList([0, 0, 0, 255]),
              };
            },
          );
        }
        return null;
      });

      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        CupertinoApp(
          navigatorKey: navigator,
          home: Center(
            child: LiquidGlassButton(label: 'Go', onPressed: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RawImage), findsNothing);

      await tester.runAsync(() async {
        navigator.currentState!.push(
          CupertinoPageRoute<void>(builder: (_) => const SizedBox()),
        );
        await tester.pump();
        // Let the snapshot reply and the pixel decode complete.
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(calls, contains('snapshot'));
      expect(find.byType(RawImage, skipOffstage: false), findsOneWidget);
      // The snapshot includes the glass's shadow around the native view.
      final view = find.byType(UiKitView, skipOffstage: false);
      expect(
        tester.getSize(find.byType(RawImage, skipOffstage: false)),
        tester.getSize(view) + const Offset(64, 64),
      );

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byType(RawImage), findsNothing);
      expect(find.byType(UiKitView), findsOneWidget);
    }, variant: _iOS);

    testWidgets('tab bar sends asset icons', (tester) async {
      await tester.pumpWidget(
        _wrap(
          LiquidGlassTabBar(
            currentIndex: 0,
            onTap: (_) {},
            items: const [
              LiquidGlassTabItem(label: 'Home', systemImage: 'house'),
              LiquidGlassTabItem(
                label: 'Saved',
                assetImage: 'assets/heart.png',
                selectedAssetImage: 'assets/heart_fill.png',
                tintAssetImage: false,
              ),
            ],
          ),
        ),
      );

      final items = (_nativeParams(tester)['items']! as List)
          .cast<Map<String, Object?>>();
      expect(items[0]['systemImage'], 'house');
      expect(items[0]['assetImage'], isNull);
      expect(items[1]['systemImage'], isNull);
      expect(items[1]['assetImage'], 'assets/heart.png');
      expect(items[1]['selectedAssetImage'], 'assets/heart_fill.png');
      expect(items[1]['tintAssetImage'], isFalse);
    }, variant: _iOS);

    testWidgets('SVG icons are sent as images of the right size', (
      tester,
    ) async {
      final bundle = _SvgBundle();
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: bundle,
          child: _wrap(
            LiquidGlassButton.icon(
              assetImage: 'assets/plus.svg',
              iconSize: 20,
              onPressed: () {},
            ),
          ),
        ),
      );
      // The native view waits for its icon, at its final size.
      expect(find.byType(UiKitView), findsNothing);
      expect(
        tester.getSize(find.byType(LiquidGlassButton)),
        const Size(48, 48),
      );

      await _loadSvgs(tester);
      final params = _nativeParams(tester);
      expect(params['assetImage'], 'assets/plus.svg');
      expect(params['assetIconSize'], 20);
      final png = (params['svgIcons']! as Map)['assets/plus.svg'] as Uint8List;
      final image = (await tester.runAsync(() => decodeImageFromList(png)))!;
      final pixels = (20 * tester.view.devicePixelRatio).round();
      expect((image.width, image.height), (pixels, pixels ~/ 2));
    }, variant: _iOS);

    testWidgets('a precached SVG icon shows immediately', (tester) async {
      final bundle = _SvgBundle();
      Widget app(Widget child) =>
          DefaultAssetBundle(bundle: bundle, child: _wrap(child));

      await tester.pumpWidget(app(const SizedBox()));
      final context = tester.element(find.byType(Center));
      await tester.runAsync(
        () => LiquidGlass.precacheSvgIcons(context, [
          'assets/list.svg',
          'assets/photo.png',
        ], size: 18),
      );
      await tester.pumpWidget(
        app(
          LiquidGlassSegmentedControl(
            selectedIndex: 0,
            onChanged: (_) {},
            segments: const [
              LiquidGlassSegment(assetImage: 'assets/list.svg'),
              LiquidGlassSegment(assetImage: 'assets/photo.png'),
            ],
          ),
        ),
      );

      final icons = _nativeParams(tester)['svgIcons']! as Map;
      expect(icons.keys, ['assets/list.svg']);
    }, variant: _iOS);

    testWidgets('a new SVG icon is sent to the existing native view', (
      tester,
    ) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final updates = <Map<Object?, Object?>>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['id'] as int;
          messenger.setMockMethodCallHandler(
            MethodChannel('liquid_glass_ios_widgets/view_$id'),
            (call) async {
              if (call.method == 'update') updates.add(call.arguments as Map);
              return null;
            },
          );
        }
        return null;
      });
      final bundle = _SvgBundle();
      Widget app(String? asset) => DefaultAssetBundle(
        bundle: bundle,
        child: _wrap(
          LiquidGlassButton(label: 'Go', assetImage: asset, onPressed: () {}),
        ),
      );

      await tester.pumpWidget(app(null));
      await tester.pumpAndSettle();
      updates.clear();
      await tester.pumpWidget(app('assets/new.svg'));
      // Not sent without its icon, and the native view stays.
      expect(updates, isEmpty);
      expect(find.byType(UiKitView), findsOneWidget);

      await _loadSvgs(tester);
      expect(updates, hasLength(1));
      expect(updates.single['svgIcons'], contains('assets/new.svg'));
    }, variant: _iOS);

    testWidgets('an SVG that fails to load is reported', (tester) async {
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _SvgBundle(),
          child: _wrap(
            LiquidGlassButton(
              label: 'Go',
              assetImage: 'assets/missing.svg',
              onPressed: () {},
            ),
          ),
        ),
      );
      await _loadSvgs(tester);

      expect(tester.takeException(), isA<FlutterError>());
      // The button still shows, with its label only.
      expect(find.byType(UiKitView), findsOneWidget);
      expect(_nativeParams(tester).containsKey('svgIcons'), isFalse);
    }, variant: _iOS);
  });

  test('a tab item needs an icon', () {
    expect(
      () => LiquidGlassTabItem(label: 'Empty'),
      throwsA(isA<AssertionError>()),
    );
  });

  group('on other platforms', () {
    testWidgets('widgets fall back to Cupertino', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LiquidGlassSwitch(value: true, onChanged: (_) {}),
              LiquidGlassButton(label: 'Go', onPressed: () {}),
            ],
          ),
        ),
      );

      expect(find.byType(UiKitView), findsNothing);
      expect(find.byType(CupertinoSwitch), findsOneWidget);
      expect(find.byType(CupertinoButton), findsOneWidget);
    }, variant: _android);

    testWidgets('fallbacks show SVG icons', (tester) async {
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _SvgBundle(),
          child: _wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LiquidGlassButton(
                  label: 'Go',
                  assetImage: 'assets/go.svg',
                  onPressed: () {},
                ),
                LiquidGlassSegmentedControl(
                  selectedIndex: 0,
                  onChanged: (_) {},
                  segments: const [
                    LiquidGlassSegment(assetImage: 'assets/list.svg'),
                    LiquidGlassSegment(label: 'Map'),
                  ],
                ),
                LiquidGlassTabBar(
                  currentIndex: 0,
                  onTap: (_) {},
                  items: const [
                    LiquidGlassTabItem(
                      label: 'Home',
                      assetImage: 'assets/home.svg',
                    ),
                    LiquidGlassTabItem(label: 'Map', systemImage: 'map'),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await _loadSvgs(tester);

      expect(find.byType(SvgPicture), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    }, variant: _android);

    testWidgets('isSupported is false', (tester) async {
      expect(LiquidGlass.isSupportLiquidGlass, isFalse);
      expect(await LiquidGlass.isSupported(), isFalse);
    }, variant: _android);
  });

  group('LiquidGlassAdaptive', () {
    tearDown(() => LiquidGlass.debugIsSupportLiquidGlassOverride = null);

    const adaptive = LiquidGlassAdaptive(
      glass: Text('glass'),
      fallback: Text('fallback'),
    );

    testWidgets('shows glass when supported', (tester) async {
      LiquidGlass.debugIsSupportLiquidGlassOverride = true;
      await tester.pumpWidget(_wrap(adaptive));

      expect(find.text('glass'), findsOneWidget);
      expect(find.text('fallback'), findsNothing);
    });

    testWidgets('shows fallback when not supported', (tester) async {
      LiquidGlass.debugIsSupportLiquidGlassOverride = false;
      await tester.pumpWidget(_wrap(adaptive));

      expect(find.text('fallback'), findsOneWidget);
      expect(find.text('glass'), findsNothing);
    });
  });

  test('parses the iOS major version', () {
    expect(LiquidGlass.iosMajorVersion('Version 26.0 (Build 23A341)'), 26);
    expect(LiquidGlass.iosMajorVersion('Version 18.6.2 (Build 22G100)'), 18);
    expect(LiquidGlass.iosMajorVersion('26.1'), 26);
    expect(LiquidGlass.iosMajorVersion('unknown'), isNull);
  });
}
