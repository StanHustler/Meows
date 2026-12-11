import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'state/notes_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';

class MeowsApp extends StatelessWidget {
  const MeowsApp({super.key, required this.controller});

  final NotesController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'meows',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ListenableBuilder(
        listenable: controller,
        builder: (context, child) {
          return HomeShell(controller: controller);
        },
      ),
    );
  }
}
