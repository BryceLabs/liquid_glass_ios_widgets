import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _prefix = 'liquid_glass_ios_widgets';

/// Availability of the macOS controls, independent of the iOS widget family.
abstract final class MacLiquidGlass {
  static Future<bool> isSupported() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.macOS) return false;
    const channel = OptionalMethodChannel(_prefix);
    return await channel.invokeMethod<bool>('isLiquidGlassSupported') ?? false;
  }
}

/// A non-interactive material behind Flutter content. Uses a within-window
/// visual effect on macOS versions before 26.
class MacLiquidGlassMaterial extends StatelessWidget {
  const MacLiquidGlassMaterial({
    super.key,
    required this.dark,
    required this.radius,
    this.tint,
  });

  final bool dark;
  final double radius;
  final Color? tint;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    child: ExcludeSemantics(
      child: AppKitView(
        key: ValueKey((dark, radius, tint)),
        viewType: '$_prefix/macos/material',
        hitTestBehavior: PlatformViewHitTestBehavior.transparent,
        creationParamsCodec: const StandardMessageCodec(),
        creationParams: {
          'radius': radius,
          'dark': dark,
          if (tint != null) 'tint': tint!.toARGB32(),
        },
      ),
    ),
  );
}

/// A native AppKit button. Provide a bounded width when showing the label.
class MacLiquidGlassButton extends StatelessWidget {
  const MacLiquidGlassButton({
    super.key,
    required this.dark,
    required this.label,
    required this.symbol,
    required this.onPressed,
    this.showLabel = false,
    this.tint,
    this.foreground,
    this.symbolSize = 15,
    this.height = 34,
  });

  final bool dark;
  final String label;
  final String symbol;
  final VoidCallback? onPressed;
  final bool showLabel;
  final Color? tint;
  final Color? foreground;
  final double symbolSize;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: showLabel ? double.infinity : height,
    child: _Control(
      kind: 'button',
      config: {
        'dark': dark,
        'enabled': onPressed != null,
        'label': label,
        'symbol': symbol,
        'showLabel': showLabel,
        'symbolSize': symbolSize,
        'tint': tint?.toARGB32(),
        'foreground': foreground?.toARGB32(),
      },
      onAction: onPressed,
    ),
  );
}

/// An AppKit plain text editor or search field inside an NSGlassEffectView.
/// The host retains ownership of the supplied controller and focus node.
/// Return submits when [onSubmitted] is set. Shift-Return inserts a newline.
class MacLiquidGlassField extends StatelessWidget {
  const MacLiquidGlassField({
    super.key,
    required this.placeholder,
    required this.dark,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.search = false,
    this.maxLines = 5,
    this.minimumHeight = 36,
    this.fontSize = 14,
    this.foreground,
    this.placeholderColor,
    this.focusColor,
    this.solidColor,
    this.borderColor,
    this.actionLabel,
    this.actionSymbol = 'arrow.up',
    this.actionTint,
    this.actionForeground,
    this.onChanged,
    this.onSubmitted,
    this.onEscape,
    this.commandKeys = const {},
  }) : assert(maxLines > 0),
       assert(actionLabel == null || (!search && onSubmitted != null));

  final String placeholder;
  final bool dark;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool search;
  final int maxLines;
  final double minimumHeight;
  final double fontSize;
  final Color? foreground;
  final Color? placeholderColor;
  final Color? focusColor;
  final Color? solidColor;
  final Color? borderColor;

  /// A null label hides the embedded action without changing Return handling.
  final String? actionLabel;
  final String actionSymbol;
  final Color? actionTint;
  final Color? actionForeground;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final VoidCallback? onEscape;

  /// Lowercase characters handled with Command while this field has focus.
  final Map<String, VoidCallback> commandKeys;

  @override
  Widget build(BuildContext context) => _Control(
    key: ValueKey(search),
    kind: search ? 'search' : 'editor',
    controller: controller,
    focusNode: focusNode,
    autofocus: autofocus,
    onChanged: onChanged,
    onAction: onSubmitted,
    onEscape: onEscape,
    commandKeys: commandKeys,
    config: {
      'dark': dark,
      'placeholder': placeholder,
      'maxLines': maxLines,
      'minimumHeight': minimumHeight,
      'radius': minimumHeight / 2,
      'fontSize': fontSize,
      'foreground': foreground?.toARGB32(),
      'placeholderColor': placeholderColor?.toARGB32(),
      'focusColor': focusColor?.toARGB32(),
      'solidColor': solidColor?.toARGB32(),
      'borderColor': borderColor?.toARGB32(),
      'submitOnReturn': onSubmitted != null,
      'showAction': actionLabel != null,
      'actionLabel': actionLabel,
      'actionSymbol': actionSymbol,
      'actionTint': actionTint?.toARGB32(),
      'actionForeground': actionForeground?.toARGB32(),
      'handlesEscape': onEscape != null,
      'commandKeys': commandKeys.keys.toList(),
    },
  );
}

class _Control extends StatefulWidget {
  const _Control({
    super.key,
    required this.kind,
    required this.config,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.onChanged,
    this.onAction,
    this.onEscape,
    this.commandKeys = const {},
  });

  final String kind;
  final Map<String, Object?> config;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onAction;
  final VoidCallback? onEscape;
  final Map<String, VoidCallback> commandKeys;

  // AppKit can retain the previous bezel color on mounted search fields and
  // buttons. Refresh just those views, keeping the Flutter focus and query.
  // The multiline editor stays attached for selection, IME and undo.
  Key? get bezelKey => kind == 'editor' ? null : ValueKey(config['dark']);

  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState extends State<_Control> {
  MethodChannel? _channel;
  late final FocusNode _localFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _localFocus;
  Map<String, Object?>? _config;
  late TextEditingValue _value;
  double? _height;
  bool _active = true;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _value = widget.controller?.value ?? TextEditingValue.empty;
    widget.controller?.addListener(_controllerChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _active = ModalRoute.isCurrentOf(context) ?? true;
    _syncConfig();
  }

  @override
  void didUpdateWidget(_Control oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bezelKey != widget.bezelKey) _disconnect();
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_controllerChanged);
      widget.controller?.addListener(_controllerChanged);
      _controllerChanged();
    }
    _syncConfig();
  }

  void _syncConfig() {
    final config = {...widget.config, 'active': _active};
    if (const DeepCollectionEquality().equals(config, _config)) return;
    _config = config;
    unawaited(_channel?.invokeMethod<void>('update', config));
  }

  Map<String, Object> get _editingValue => {
    'text': _value.text,
    'start': _value.selection.start,
    'end': _value.selection.end,
  };

  void _controllerChanged() {
    final value = widget.controller?.value;
    if (value == null || _value == value) return;
    _value = value;
    unawaited(_channel?.invokeMethod<void>('edit', _editingValue));
  }

  void _focusChanged(bool value) {
    if (_focused == value) return;
    _focused = value;
    unawaited(_channel?.invokeMethod<void>('focus', value));
  }

  void _created(int id) {
    final channel = MethodChannel('$_prefix/view_$id');
    _channel = channel;
    channel.setMethodCallHandler(_receive);
    if (_focus.hasFocus) unawaited(channel.invokeMethod<void>('focus', true));
  }

  Future<void> _receive(MethodCall call) async {
    if (!mounted) return;
    switch (call.method) {
      case 'focus':
        _focused = call.arguments as bool;
        if (_focused && _active) {
          _focus.requestFocus();
        } else if (_focus.hasFocus) {
          _focus.unfocus();
        }
      case 'edit':
        final data = call.arguments as Map;
        final text = data['text'] as String;
        final changed = text != _value.text;
        _value = TextEditingValue(
          text: text,
          selection: TextSelection(
            baseOffset: data['start'] as int,
            extentOffset: data['end'] as int,
          ),
          composing: TextRange(
            start: data['composingStart'] as int? ?? -1,
            end: data['composingEnd'] as int? ?? -1,
          ),
        );
        widget.controller?.value = _value;
        if (changed) widget.onChanged?.call(text);
      case 'height':
        final height = (call.arguments as num).toDouble();
        if (_height != height) setState(() => _height = height);
      case 'press' || 'submit':
        if (_active) widget.onAction?.call();
      case 'command':
        if (_active) widget.commandKeys[call.arguments]?.call();
      case 'escape':
        if (_active) widget.onEscape?.call();
    }
  }

  void _disconnect() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_controllerChanged);
    _disconnect();
    _localFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isButton = widget.kind == 'button';
    return SizedBox(
      height: isButton
          ? null
          : _height ?? widget.config['minimumHeight'] as double,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: _active && (!isButton || widget.onAction != null),
        autofocus: widget.autofocus,
        onFocusChange: _focusChanged,
        includeSemantics: false,
        child: ExcludeFocus(
          child: AppKitView(
            key: widget.bezelKey,
            viewType: '$_prefix/macos/${widget.kind}',
            creationParamsCodec: const StandardMessageCodec(),
            creationParams: {
              ...?_config,
              if (!isButton) 'value': _editingValue,
            },
            onPlatformViewCreated: _created,
          ),
        ),
      ),
    );
  }
}
