import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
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
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
