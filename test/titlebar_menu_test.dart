import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/ui/dialogs/settings_dialog.dart';
import 'package:meows/ui/widgets/windows_title_bar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-titlebar-test-');
    controller = NotesController(store: _InMemoryLocalStore(tempDir));
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets('the title bar 应用 menu opens settings from its dropdown', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    try {
      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      final titleBar = find.byType(WindowsTitleBar);
      expect(titleBar, findsOneWidget);
      final appMenu = find.descendant(of: titleBar, matching: find.text('应用'));
      final aboutMenu = find.descendant(
        of: titleBar,
        matching: find.text('关于'),
      );
      expect(appMenu, findsOneWidget);
      expect(aboutMenu, findsOneWidget);
      expect(
        tester.getTopLeft(appMenu).dx,
        lessThan(tester.getTopLeft(aboutMenu).dx),
      );

      await tester.tap(appMenu);
      await pumpTransition(tester);
      expect(find.text('设置'), findsOneWidget);
      expect(find.widgetWithText(MenuButton, '设置'), findsOneWidget);

      await tester.tap(find.text('设置'));
      await pumpTransition(tester);
      expect(find.byType(SettingsDialog), findsOneWidget);
      expect(find.text('主题'), findsOneWidget);
      expect(find.byKey(const ValueKey('titlebar-app-settings')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('settings-close-button')));
      await pumpTransition(tester);
      expect(find.byType(SettingsDialog), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
