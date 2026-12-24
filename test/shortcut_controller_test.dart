import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/state/shortcut_controller.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-shortcut-store-');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('default bindings are bindable and do not overlap', () {
    final chords = <ShortcutChord>[];
    for (final action in ShortcutAction.values) {
      final chord = action.defaultChord;
      expect(chord.isBindable, isTrue, reason: action.name);
      expect(chords.any(chord.overlaps), isFalse, reason: action.name);
      chords.add(chord);
    }
  });

  test('default bindings show readable keycaps', () {
    expect(ShortcutAction.toggleSidebar.defaultChord.labels, ['Alt', 'E']);
    expect(ShortcutAction.openSettings.defaultChord.labels, ['Alt', ',']);
    expect(ShortcutAction.sendNote.defaultChord.labels, ['Ctrl', 'Enter']);
    expect(ShortcutAction.strikethrough.defaultChord.labels, [
      'Ctrl',
      'Shift',
      'X',
    ]);
  });

  test('persists and restores overrides', () async {
    final controller = ShortcutController(store: ShortcutStore(tempDir));
    const chord = ShortcutChord(
      key: LogicalKeyboardKey.keyB,
      control: true,
      alt: true,
    );
    await controller.setBinding(ShortcutAction.toggleSidebar, chord);

    final restored = ShortcutController(store: ShortcutStore(tempDir));
    await restored.load();
    expect(restored.bindingFor(ShortcutAction.toggleSidebar), chord);
    expect(restored.isDefault(ShortcutAction.toggleSidebar), isFalse);
    expect(restored.isDefault(ShortcutAction.openSettings), isTrue);
  });

  test('ignores malformed shortcut files', () async {
    final file = File('${tempDir.path}${Platform.pathSeparator}shortcuts.json');
    await file.writeAsString('{"bindings": {"bold": {"key": "nope"}}}');
    final controller = ShortcutController(store: ShortcutStore(tempDir));
    await controller.load();
    expect(controller.isDefault(ShortcutAction.bold), isTrue);
  });

  test('detects conflicts, including the numpad enter alias', () {
    final controller = ShortcutController();
    expect(
      controller.conflictFor(ShortcutAction.italic.defaultChord),
      ShortcutAction.italic,
    );
    expect(
      controller.conflictFor(
        ShortcutAction.italic.defaultChord,
        except: ShortcutAction.italic,
      ),
      isNull,
    );
    final numpadEnter = ShortcutChord(
      key: LogicalKeyboardKey.numpadEnter,
      control: true,
    );
    expect(controller.conflictFor(numpadEnter), ShortcutAction.sendNote);
  });
}
