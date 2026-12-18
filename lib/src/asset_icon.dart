import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Whether [asset] is an SVG file, judged by its extension.
bool isSvgAsset(String asset) => asset.toLowerCase().endsWith('.svg');

typedef _SvgIconKey = ({
  String asset,
  double size,
  double pixelRatio,
  AssetBundle bundle,
});

/// SVG assets rendered to PNG for the native views.
///
/// iOS has no public API to read an SVG file at runtime, so SVG icons are
/// drawn by Flutter at the exact pixel size they're shown at.
abstract final class SvgIconCache {
  /// Finished icons. Null marks an asset that couldn't be loaded.
  static final _icons = <_SvgIconKey, Uint8List?>{};
  static final _loading = <_SvgIconKey, Future<void>>{};

  /// The PNG icons of the SVG files among [assets], by asset name, or null if
  /// some of them aren't loaded yet. Assets that failed to load are left out.
  static Map<String, Uint8List>? lookup(
    Iterable<String> assets, {
    required double size,
    required double pixelRatio,
    required AssetBundle bundle,
  }) {
    final result = <String, Uint8List>{};
    for (final asset in assets.where(isSvgAsset)) {
      final key = (
        asset: asset,
        size: size,
        pixelRatio: pixelRatio,
        bundle: bundle,
      );
      if (!_icons.containsKey(key)) return null;
      if (_icons[key] case final png?) result[asset] = png;
    }
    return result;
  }

  /// Loads the SVG files among [assets]. Never fails: errors are reported to
  /// [FlutterError].
  static Future<void> load(
    Iterable<String> assets, {
    required double size,
    required double pixelRatio,
    required AssetBundle bundle,
  }) async {
    await Future.wait([
      for (final asset in assets.where(isSvgAsset).toSet())
        _load((
          asset: asset,
          size: size,
          pixelRatio: pixelRatio,
          bundle: bundle,
        )),
    ]);
  }

  static Future<void> _load(_SvgIconKey key) async {
    if (_icons.containsKey(key)) return;
    await (_loading[key] ??= _render(key));
  }

  static Future<void> _render(_SvgIconKey key) async {
    Uint8List? png;
    try {
      png = await _rasterize(key);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'liquid_glass_ios_widgets',
          context: ErrorDescription('while loading the SVG icon ${key.asset}'),
        ),
      );
    }
    _icons[key] = png;
    _loading.remove(key);
  }

  static Future<Uint8List> _rasterize(_SvgIconKey key) async {
    final info = await vg.loadPicture(
      SvgAssetLoader(key.asset, assetBundle: key.bundle),
      null,
    );
    ui.Picture? scaled;
    ui.Image? image;
    try {
      final source = info.size;
      if (source.isEmpty || !source.isFinite) {
        throw FormatException('The SVG has no valid size: $source');
      }
      final scale = key.size * key.pixelRatio / source.longestSide;
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..scale(scale)
        ..drawPicture(info.picture);
      scaled = recorder.endRecording();
      image = await scaled.toImage(
        math.max(1, (source.width * scale).round()),
        math.max(1, (source.height * scale).round()),
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image?.dispose();
      scaled?.dispose();
      info.picture.dispose();
    }
  }
}

/// An asset icon drawn by Flutter, for the non-iOS fallbacks.
class AssetIcon extends StatelessWidget {
  const AssetIcon(
    this.asset, {
    super.key,
    required this.size,
    required this.tinted,
    this.color,
  });

  final String asset;
  final double size;

  /// Whether to draw the icon in [color] instead of its own colors.
  final bool tinted;

  /// Defaults to the [IconTheme]'s color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? IconTheme.of(context).color;
    if (isSvgAsset(asset)) {
      return SvgPicture.asset(
        asset,
        width: size,
        height: size,
        colorFilter: tinted && color != null
            ? ColorFilter.mode(color, BlendMode.srcIn)
            : null,
      );
    }
    final image = AssetImage(asset);
    return tinted
        ? ImageIcon(image, size: size, color: color)
        : Image(image: image, width: size, height: size);
  }
}
