import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// How the sidebar activity widget is shown.
enum CalendarDisplayMode {
  /// Hide the sidebar calendar widget.
  off,

  /// Show the month calendar.
  calendar,

  /// Show the monthly note-activity heatmap.
  heatmap,
}

/// The persisted appearance preferences.
@immutable
class AppearancePreferences {
  const AppearancePreferences({
    this.themeMode = ThemeMode.light,
    this.calendarMode = CalendarDisplayMode.calendar,
    this.showDataPanel = true,
  });

  final ThemeMode themeMode;
  final CalendarDisplayMode calendarMode;
  final bool showDataPanel;

  AppearancePreferences copyWith({
    ThemeMode? themeMode,
    CalendarDisplayMode? calendarMode,
    bool? showDataPanel,
  }) {
    return AppearancePreferences(
      themeMode: themeMode ?? this.themeMode,
      calendarMode: calendarMode ?? this.calendarMode,
      showDataPanel: showDataPanel ?? this.showDataPanel,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppearancePreferences &&
          other.themeMode == themeMode &&
          other.calendarMode == calendarMode &&
          other.showDataPanel == showDataPanel;

  @override
  int get hashCode => Object.hash(themeMode, calendarMode, showDataPanel);
}

/// The user's appearance preference.
///
/// The selected [ThemeMode] drives both the light/dark [ThemeData] and the
/// platform-brightness branch of [ThemeMode.system]. [calendarMode] selects
/// what the sidebar shows above the notes list.
class AppThemeController extends ChangeNotifier {
  AppThemeController({
    ThemeMode initialMode = ThemeMode.light,
    CalendarDisplayMode initialCalendarMode = CalendarDisplayMode.calendar,
    bool initialShowDataPanel = true,
    this.store,
  }) : _mode = initialMode,
       _calendarMode = initialCalendarMode,
       _showDataPanel = initialShowDataPanel;

  final AppThemeStore? store;
  ThemeMode _mode;
  CalendarDisplayMode _calendarMode;
  bool _showDataPanel;

  ThemeMode get mode => _mode;

  CalendarDisplayMode get calendarMode => _calendarMode;

  bool get showDataPanel => _showDataPanel;

  /// Restores the stored preferences, if any exist.
  Future<void> load() async {
    final stored = await store?.load();
    if (stored == null) {
      return;
    }
    var changed = false;
    if (stored.themeMode != _mode) {
      _mode = stored.themeMode;
      changed = true;
    }
    if (stored.calendarMode != _calendarMode) {
      _calendarMode = stored.calendarMode;
      changed = true;
    }
    if (stored.showDataPanel != _showDataPanel) {
      _showDataPanel = stored.showDataPanel;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) {
      return;
    }
    _mode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> setCalendarMode(CalendarDisplayMode mode) async {
    if (mode == _calendarMode) {
      return;
    }
    _calendarMode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> setShowDataPanel(bool value) async {
    if (value == _showDataPanel) {
      return;
    }
    _showDataPanel = value;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    await store?.save(
      AppearancePreferences(
        themeMode: _mode,
        calendarMode: _calendarMode,
        showDataPanel: _showDataPanel,
      ),
    );
  }
}

/// Persists the appearance preference in a small file beside the notes store.
///
/// It is intentionally separate from the notes data so changing the theme or
/// calendar display can never touch the user's library.
class AppThemeStore {
  AppThemeStore(this.root);

  final Directory root;

  File get file => File(p.join(root.path, 'appearance.json'));

  Future<AppearancePreferences> load() async {
    var preferences = const AppearancePreferences();
    try {
      if (!await file.exists()) {
        return preferences;
      }
      final raw = jsonDecode(await file.readAsString());
      if (raw is Map) {
        for (final mode in ThemeMode.values) {
          if (mode.name == raw['themeMode']) {
            preferences = preferences.copyWith(themeMode: mode);
          }
        }
        for (final mode in CalendarDisplayMode.values) {
          if (mode.name == raw['calendarMode']) {
            preferences = preferences.copyWith(calendarMode: mode);
          }
        }
        if (raw['showDataPanel'] is bool) {
          preferences = preferences.copyWith(
            showDataPanel: raw['showDataPanel'] as bool,
          );
        }
      }
    } catch (_) {
      // A malformed or unreadable preference must never block startup.
    }
    return preferences;
  }

  Future<void> save(AppearancePreferences preferences) async {
    try {
      await file.parent.create(recursive: true);
      await file.writeAsString(
        jsonEncode({
          'themeMode': preferences.themeMode.name,
          'calendarMode': preferences.calendarMode.name,
          'showDataPanel': preferences.showDataPanel,
        }),
      );
    } catch (_) {
      // Failing to remember the preference is harmless for this session.
    }
  }
}

/// Makes the [AppThemeController] available to the home subtree.
class AppAppearanceScope extends InheritedNotifier<AppThemeController> {
  const AppAppearanceScope({
    super.key,
    required AppThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppThemeController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppAppearanceScope>()
      ?.notifier;
}
