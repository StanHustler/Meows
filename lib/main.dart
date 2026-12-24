import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'app.dart';
import 'data/local_store.dart';
import 'state/notes_controller.dart';
import 'state/shortcut_controller.dart';
import 'theme/app_theme.dart';
import 'ui/widgets/windows_title_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureWindowsChrome();
  try {
    final store = await LocalStore.open();
    final controller = NotesController(store: store);
    await controller.initialize();
    final themeController = AppThemeController(
      store: AppThemeStore(store.root),
    );
    await themeController.load();
    final shortcutController = ShortcutController(
      store: ShortcutStore(store.root),
    );
    await shortcutController.load();
    runApp(
      MeowsApp(
        controller: controller,
        themeController: themeController,
        shortcutController: shortcutController,
      ),
    );
  } catch (error) {
    runApp(_StartupErrorApp(message: error.toString()));
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ShadcnApp(
      title: 'meows',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(brightness: Brightness.dark),
      themeMode: ThemeMode.system,
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh'), Locale('en')],
      home: AppThemeScope(
        child: AppWindowFrame(child: _StartupErrorView(message: message)),
      ),
    );
  }
}

class _StartupErrorView extends StatelessWidget {
  const _StartupErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Card(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.triangleAlert,
                  size: 24,
                  color: colors.destructive,
                ),
                const SizedBox(height: 16),
                const Text('无法打开本地笔记库').h4(),
                const SizedBox(height: 8),
                Text(message).small().muted(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
