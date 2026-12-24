import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'state/notes_controller.dart';
import 'state/shortcut_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';
import 'ui/widgets/windows_title_bar.dart';

class MeowsApp extends StatefulWidget {
  const MeowsApp({
    super.key,
    required this.controller,
    this.themeController,
    this.shortcutController,
  });

  final NotesController controller;

  /// Optional appearance controller. When omitted the app owns a default
  /// in-memory controller, which is convenient for tests.
  final AppThemeController? themeController;

  /// Optional shortcuts controller. When omitted the app owns a default
  /// in-memory controller, which is convenient for tests.
  final ShortcutController? shortcutController;

  @override
  State<MeowsApp> createState() => _MeowsAppState();
}

class _MeowsAppState extends State<MeowsApp> {
  late final AppThemeController _themeController =
      widget.themeController ?? AppThemeController();
  late final ShortcutController _shortcutController =
      widget.shortcutController ?? ShortcutController();

  @override
  void dispose() {
    if (widget.themeController == null) {
      _themeController.dispose();
    }
    if (widget.shortcutController == null) {
      _shortcutController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) {
        return ShadcnApp(
          title: 'meows',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          darkTheme: buildAppTheme(brightness: Brightness.dark),
          themeMode: _themeController.mode,
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [FlutterQuillLocalizations.delegate],
          home: AppThemeScope(
            child: AppAppearanceScope(
              controller: _themeController,
              child: ShortcutScope(
                controller: _shortcutController,
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (context, child) {
                    return AppWindowFrame(
                      child: HomeShell(controller: widget.controller),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
