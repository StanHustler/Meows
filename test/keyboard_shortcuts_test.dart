import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/state/shortcut_controller.dart';
import 'package:meows/ui/dialogs/settings_dialog.dart';
import 'package:meows/ui/sidebar.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-shortcut-test-');
    controller = NotesController(store: _InMemoryLocalStore(tempDir));
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  void useView(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> pressAltShortcut(
    WidgetTester tester,
    LogicalKeyboardKey key,
  ) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyDownEvent(key);
    await tester.sendKeyUpEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  void testDesktopWidgets(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(description, (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await body(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testDesktopWidgets('Alt+E toggles sidebar and Alt+, opens settings', (
    tester,
  ) async {
    useView(tester, const Size(1280, 900));
    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);
    expect(find.byType(Sidebar), findsOneWidget);

    await pressAltShortcut(tester, LogicalKeyboardKey.keyE);
    expect(find.byType(Sidebar), findsNothing);

    await pressAltShortcut(tester, LogicalKeyboardKey.keyE);
    expect(find.byType(Sidebar), findsOneWidget);

    await pressAltShortcut(tester, LogicalKeyboardKey.comma);
    await pumpTransition(tester);
    expect(find.byType(SettingsDialog), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-nav-shortcuts')));
    await tester.pump();
    expect(find.text('界面控制'), findsOneWidget);
    expect(find.text('切换侧边栏'), findsOneWidget);
    expect(find.text('打开设置'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('界面控制')).dy,
      lessThan(tester.getTopLeft(find.text('笔记输入')).dy),
    );
    expect(find.text('Alt'), findsNWidgets(2));
    expect(find.text('E'), findsOneWidget);
    expect(find.text(','), findsOneWidget);

    // Opening settings again while it is already visible does not stack a
    // second dialog.
    await pressAltShortcut(tester, LogicalKeyboardKey.comma);
    expect(find.byType(SettingsDialog), findsOneWidget);
  });

  testDesktopWidgets('Alt+E toggles the compact navigation drawer', (
    tester,
  ) async {
    useView(tester, const Size(760, 820));
    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);
    expect(find.byType(Sidebar), findsNothing);

    await pressAltShortcut(tester, LogicalKeyboardKey.keyE);
    expect(find.byType(Sidebar), findsOneWidget);

    await pressAltShortcut(tester, LogicalKeyboardKey.keyE);
    expect(find.byType(Sidebar), findsNothing);
  });

  testDesktopWidgets('rebinds a shortcut through the settings dialog', (
    tester,
  ) async {
    final shortcuts = ShortcutController();
    useView(tester, const Size(1280, 900));
    await tester.pumpWidget(
      MeowsApp(controller: controller, shortcutController: shortcuts),
    );
    await pumpUi(tester);

    await pressAltShortcut(tester, LogicalKeyboardKey.comma);
    await pumpTransition(tester);
    await tester.tap(find.byKey(const ValueKey('settings-nav-shortcuts')));
    await tester.pump();

    final row = find.byKey(const ValueKey('shortcut-row-toggleSidebar'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pump();
    expect(find.text('按下新的快捷键…'), findsOneWidget);

    // A chord without a modifier is rejected.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.text('需同时按下 Ctrl、Alt、Shift 或 Win'), findsOneWidget);
    expect(
      shortcuts.bindingFor(ShortcutAction.toggleSidebar),
      ShortcutAction.toggleSidebar.defaultChord,
    );

    // A chord already used by another action is rejected.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(find.text('与「加粗」冲突'), findsOneWidget);
    expect(
      shortcuts.bindingFor(ShortcutAction.toggleSidebar),
      ShortcutAction.toggleSidebar.defaultChord,
    );

    // A free chord is recorded.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    const custom = ShortcutChord(
      key: LogicalKeyboardKey.keyB,
      control: true,
      alt: true,
    );
    expect(shortcuts.bindingFor(ShortcutAction.toggleSidebar), custom);
    expect(find.text('按下新的快捷键…'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('settings-close-button')));
    await pumpTransition(tester);
    expect(find.byType(Sidebar), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(find.byType(Sidebar), findsNothing);

    // Reopening settings shows the custom binding and can restore the default.
    await pressAltShortcut(tester, LogicalKeyboardKey.comma);
    await pumpTransition(tester);
    await tester.tap(find.byKey(const ValueKey('settings-nav-shortcuts')));
    await tester.pump();
    final reset = find.byKey(const ValueKey('shortcut-reset-toggleSidebar'));
    expect(reset, findsOneWidget);
    await tester.tap(reset);
    await tester.pump();
    expect(
      shortcuts.bindingFor(ShortcutAction.toggleSidebar),
      ShortcutAction.toggleSidebar.defaultChord,
    );
    expect(
      find.byKey(const ValueKey('shortcut-reset-toggleSidebar')),
      findsNothing,
    );
  });

  testDesktopWidgets('Esc cancels recording without closing settings', (
    tester,
  ) async {
    final shortcuts = ShortcutController();
    useView(tester, const Size(1280, 900));
    await tester.pumpWidget(
      MeowsApp(controller: controller, shortcutController: shortcuts),
    );
    await pumpUi(tester);

    await pressAltShortcut(tester, LogicalKeyboardKey.comma);
    await pumpTransition(tester);
    await tester.tap(find.byKey(const ValueKey('settings-nav-shortcuts')));
    await tester.pump();

    final row = find.byKey(const ValueKey('shortcut-row-italic'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pump();
    expect(find.text('按下新的快捷键…'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text('按下新的快捷键…'), findsNothing);
    expect(find.byType(SettingsDialog), findsOneWidget);
    expect(
      shortcuts.bindingFor(ShortcutAction.italic),
      ShortcutAction.italic.defaultChord,
    );
  });
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
