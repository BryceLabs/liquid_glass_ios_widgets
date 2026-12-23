import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

void main() {
  final mac = TargetPlatformVariant.only(TargetPlatform.macOS);

  testWidgets('Mac availability uses the registered native implementation', (
    tester,
  ) async {
    const channel = OptionalMethodChannel('liquid_glass_ios_widgets');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => throw MissingPluginException(),
    );
    expect(await MacLiquidGlass.isSupported(), isFalse);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'isLiquidGlassSupported');
      return true;
    });
    expect(await MacLiquidGlass.isSupported(), isTrue);
  }, variant: mac);

  testWidgets(
    'AppKit edits preserve UTF-16 selection and composition without echo',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      late MethodChannel channel;
      final received = <MethodCall>[];
      final changes = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          expect(
            call.arguments['viewType'],
            'liquid_glass_ios_widgets/macos/editor',
          );
          channel = MethodChannel(
            'liquid_glass_ios_widgets/view_${call.arguments["id"]}',
          );
          messenger.setMockMethodCallHandler(channel, (call) async {
            received.add(call);
            return null;
          });
        }
        return null;
      });
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            child: MacLiquidGlassField(
              placeholder: 'Text',
              dark: false,
              controller: controller,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> edit(int position, {bool composing = false}) async {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(
            MethodCall('edit', {
              'text': '🌱文',
              'start': position,
              'end': position,
              if (composing) 'composingStart': 2,
              if (composing) 'composingEnd': 3,
            }),
          ),
          null,
        );
        await tester.pump();
      }

      await edit(3, composing: true);
      expect(controller.value.composing, const TextRange(start: 2, end: 3));
      await edit(2);
      expect(controller.value.composing, TextRange.empty);
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
      expect(received.where((call) => call.method == 'edit'), isEmpty);
      expect(changes, ['🌱文']);
      controller.clear();
      await tester.pump();
      expect(received.single.method, 'edit');
      expect(received.single.arguments['text'], isEmpty);
      expect(changes, ['🌱文']);
      await tester.pumpWidget(const SizedBox());
      controller.text = 'Detached';
      expect(received, hasLength(1));
    },
    variant: mac,
  );
}
