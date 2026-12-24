import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

/// A key combination that triggers a [ShortcutAction].
@immutable
class ShortcutChord {
  const ShortcutChord({
    required this.key,
    this.aliases = const [],
    this.control = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });

  final LogicalKeyboardKey key;

  /// Extra keys that trigger the same chord, such as the numpad enter key for
  /// the main enter key.
  final List<LogicalKeyboardKey> aliases;

  final bool control;
  final bool alt;
  final bool shift;
  final bool meta;

  bool get hasModifier => control || alt || shift || meta;

  bool matchesKey(LogicalKeyboardKey pressed) =>
      pressed == key || aliases.contains(pressed);

  bool sameModifiers(ShortcutChord other) =>
      control == other.control &&
      alt == other.alt &&
      shift == other.shift &&
      meta == other.meta;

  /// Whether both chords would fire for at least one key press.
  bool overlaps(ShortcutChord other) =>
      sameModifiers(other) &&
      (matchesKey(other.key) ||
          other.aliases.any(matchesKey) ||
          aliases.any(other.matchesKey));

  /// Whether the chord is safe to use as an application shortcut.
  ///
  /// Plain characters would swallow text input, so at least one modifier is
  /// required unless the key is a function key such as F1.
  bool get isBindable => hasModifier || _functionKeys.contains(key);

  /// Keycap labels in display order, for example `['Ctrl', 'Shift', 'X']`.
  List<String> get labels => [
    if (control) 'Ctrl',
    if (alt) 'Alt',
    if (shift) 'Shift',
    if (meta) 'Win',
    _labelFor(key),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutChord &&
          other.key == key &&
          other.control == control &&
          other.alt == alt &&
          other.shift == shift &&
          other.meta == meta;

  @override
  int get hashCode => Object.hash(key, control, alt, shift, meta);

  Map<String, Object> toJson() => {
    'key': key.keyId,
    'ctrl': control,
    'alt': alt,
    'shift': shift,
    'meta': meta,
  };

  static ShortcutChord? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final keyId = raw['key'];
    if (keyId is! int) {
      return null;
    }
    final key = LogicalKeyboardKey.findKeyByKeyId(keyId);
    if (key == null) {
      return null;
    }
    final chord = ShortcutChord(
      key: key,
      control: raw['ctrl'] == true,
      alt: raw['alt'] == true,
      shift: raw['shift'] == true,
      meta: raw['meta'] == true,
    );
    return chord.isBindable ? chord : null;
  }
}

final Set<LogicalKeyboardKey> _functionKeys = {
  LogicalKeyboardKey.f1,
  LogicalKeyboardKey.f2,
  LogicalKeyboardKey.f3,
  LogicalKeyboardKey.f4,
  LogicalKeyboardKey.f5,
  LogicalKeyboardKey.f6,
  LogicalKeyboardKey.f7,
  LogicalKeyboardKey.f8,
  LogicalKeyboardKey.f9,
  LogicalKeyboardKey.f10,
  LogicalKeyboardKey.f11,
  LogicalKeyboardKey.f12,
};

String _labelFor(LogicalKeyboardKey key) {
  final label = key.keyLabel;
  if (label.isNotEmpty) {
    return label;
  }
  return 'Key 0x${key.keyId.toRadixString(16)}';
}

/// Sections of the shortcuts settings pane.
enum ShortcutGroup {
  chrome('界面控制'),
  editor('笔记输入');

  const ShortcutGroup(this.label);

  final String label;
}

/// Application actions that can be bound to a keyboard shortcut.
enum ShortcutAction {
  toggleSidebar(
    label: '切换侧边栏',
    group: ShortcutGroup.chrome,
    defaultChord: ShortcutChord(key: LogicalKeyboardKey.keyE, alt: true),
  ),
  openSettings(
    label: '打开设置',
    group: ShortcutGroup.chrome,
    defaultChord: ShortcutChord(key: LogicalKeyboardKey.comma, alt: true),
  ),
  sendNote(
    label: '发送笔记',
    group: ShortcutGroup.editor,
    defaultChord: ShortcutChord(
      key: LogicalKeyboardKey.enter,
      aliases: [LogicalKeyboardKey.numpadEnter],
      control: true,
    ),
  ),
  bold(
    label: '加粗',
    group: ShortcutGroup.editor,
    defaultChord: ShortcutChord(key: LogicalKeyboardKey.keyB, control: true),
  ),
  italic(
    label: '斜体',
    group: ShortcutGroup.editor,
    defaultChord: ShortcutChord(key: LogicalKeyboardKey.keyI, control: true),
  ),
  link(
    label: '链接',
    group: ShortcutGroup.editor,
    defaultChord: ShortcutChord(key: LogicalKeyboardKey.keyK, control: true),
  ),
  inlineCode(
    label: '行内代码',
    group: ShortcutGroup.editor,
    defaultChord: ShortcutChord(
      key: LogicalKeyboardKey.backquote,
      control: true,
    ),
  ),
  strikethrough(
    label: '删除线',
    group: ShortcutGroup.editor,
    defaultChord: ShortcutChord(
      key: LogicalKeyboardKey.keyX,
      control: true,
      shift: true,
    ),
  );

  const ShortcutAction({
    required this.label,
    required this.group,
    required this.defaultChord,
  });

  final String label;
  final ShortcutGroup group;
  final ShortcutChord defaultChord;
}

/// Holds the active shortcut bindings and keeps them in sync with settings.
class ShortcutController extends ChangeNotifier {
  ShortcutController({
    this.store,
    Map<ShortcutAction, ShortcutChord>? overrides,
  }) : _bindings = {
         for (final action in ShortcutAction.values)
           action: overrides?[action] ?? action.defaultChord,
       };

  final ShortcutStore? store;
  final Map<ShortcutAction, ShortcutChord> _bindings;

  ShortcutChord bindingFor(ShortcutAction action) =>
      _bindings[action] ?? action.defaultChord;

  bool isDefault(ShortcutAction action) =>
      bindingFor(action) == action.defaultChord;

  /// Returns the action bound to [event], if any.
  ///
  /// Modifiers must match exactly so that, for example, Ctrl+B does not also
  /// fire for Ctrl+Shift+B.
  ShortcutAction? actionFor(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return null;
    }
    final keyboard = HardwareKeyboard.instance;
    final pressed = ShortcutChord(
      key: event.logicalKey,
      control: keyboard.isControlPressed,
      alt: keyboard.isAltPressed,
      shift: keyboard.isShiftPressed,
      meta: keyboard.isMetaPressed,
    );
    for (final action in ShortcutAction.values) {
      if (bindingFor(action).overlaps(pressed)) {
        return action;
      }
    }
    return null;
  }

  /// The action already bound to [chord], excluding [except].
  ShortcutAction? conflictFor(ShortcutChord chord, {ShortcutAction? except}) {
    for (final action in ShortcutAction.values) {
      if (action == except) {
        continue;
      }
      if (bindingFor(action).overlaps(chord)) {
        return action;
      }
    }
    return null;
  }

  /// Restores any bindings saved by [store].
  Future<void> load() async {
    final stored = await store?.load();
    if (stored == null || stored.isEmpty) {
      return;
    }
    var changed = false;
    for (final entry in stored.entries) {
      if (bindingFor(entry.key) == entry.value) {
        continue;
      }
      _bindings[entry.key] = entry.value;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  Future<void> setBinding(ShortcutAction action, ShortcutChord chord) async {
    if (bindingFor(action) == chord) {
      return;
    }
    _bindings[action] = chord;
    notifyListeners();
    await _persist();
  }

  Future<void> resetBinding(ShortcutAction action) =>
      setBinding(action, action.defaultChord);

  Future<void> _persist() async {
    await store?.save({
      for (final action in ShortcutAction.values) action: bindingFor(action),
    });
  }
}

/// Persists shortcut bindings in a small file beside the notes store.
///
/// It is intentionally separate from the notes data so changing a shortcut
/// can never touch the user's library.
class ShortcutStore {
  ShortcutStore(this.root);

  final Directory root;

  File get file => File(p.join(root.path, 'shortcuts.json'));

  Future<Map<ShortcutAction, ShortcutChord>> load() async {
    final bindings = <ShortcutAction, ShortcutChord>{};
    try {
      if (!await file.exists()) {
        return bindings;
      }
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map) {
        return bindings;
      }
      final stored = raw['bindings'];
      if (stored is! Map) {
        return bindings;
      }
      for (final action in ShortcutAction.values) {
        final chord = ShortcutChord.fromJson(stored[action.name]);
        if (chord != null) {
          bindings[action] = chord;
        }
      }
    } catch (_) {
      // A malformed or unreadable preference must never block startup.
    }
    return bindings;
  }

  Future<void> save(Map<ShortcutAction, ShortcutChord> bindings) async {
    try {
      await file.parent.create(recursive: true);
      await file.writeAsString(
        jsonEncode({
          'bindings': {
            for (final entry in bindings.entries)
              entry.key.name: entry.value.toJson(),
          },
        }),
      );
    } catch (_) {
      // Failing to remember a shortcut is harmless for this session.
    }
  }
}

/// Makes the [ShortcutController] available to the home subtree.
class ShortcutScope extends InheritedNotifier<ShortcutController> {
  const ShortcutScope({
    super.key,
    required ShortcutController controller,
    required super.child,
  }) : super(notifier: controller);

  static ShortcutController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShortcutScope>()?.notifier;
}
