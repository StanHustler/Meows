import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'state/notes_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';
import 'ui/widgets/windows_title_bar.dart';

class MeowsApp extends StatelessWidget {
  const MeowsApp({super.key, required this.controller});

  final NotesController controller;

  @override
  Widget build(BuildContext context) {
    return ShadcnApp(
      title: 'meows',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      themeMode: ThemeMode.light,
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh'), Locale('en')],
      home: AppThemeScope(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, child) {
            return AppWindowFrame(child: HomeShell(controller: controller));
          },
        ),
      ),
    );
  }
}
