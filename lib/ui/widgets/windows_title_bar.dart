import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:window_manager/window_manager.dart' as wm;

import '../dialogs/about_dialog.dart';
import '../dialogs/settings_dialog.dart';
import '../../theme/app_theme.dart';

const double kWindowsTitleBarHeight = 38;

/// Hides the native Windows caption so the application can draw its own
/// title bar, while keeping the window itself resizable through
/// [DragToResizeArea].
void configureWindowsChrome() {
  if (!Platform.isWindows) {
    return;
  }
  try {
    final window = wm.WindowManager.instance.getCurrent();
    if (window == null) {
      return;
    }
    window.titleBarStyle = wm.TitleBarStyle.hidden;
    window.isWindowControlButtonsVisible = false;
  } catch (_) {
    // Keep the system title bar if the native window API is unavailable.
  }
}

/// Adds the custom Windows title bar while leaving other platforms untouched.
class AppWindowFrame extends StatelessWidget {
  const AppWindowFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.windows) {
      return child;
    }
    return wm.DragToResizeArea(
      child: Column(
        children: [
          const WindowsTitleBar(),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class WindowsTitleBar extends StatefulWidget {
  const WindowsTitleBar({super.key});

  @override
  State<WindowsTitleBar> createState() => _WindowsTitleBarState();
}

class _WindowsTitleBarState extends State<WindowsTitleBar> {
  wm.Window? _window;
  wm.ListenerId? _listenerId;
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    _bindWindow();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _window == null) {
        _bindWindow();
      }
    });
  }

  void _bindWindow() {
    if (_window != null || _listenerId != null) {
      return;
    }
    try {
      final window = wm.WindowManager.instance.getCurrent();
      if (window == null) {
        return;
      }
      _window = window;
      _isMaximized = window.isMaximized;
      _listenerId = wm.WindowManager.instance.addListener(_handleWindowEvent);
    } catch (_) {
      // The custom title bar renders and can still host menu actions when the
      // native window API is not available (for example in widget tests).
    }
  }

  void _handleWindowEvent(wm.WindowEvent event) {
    if (event is! wm.WindowMaximizedEvent &&
        event is! wm.WindowRestoredEvent &&
        event is! wm.WindowResizedEvent) {
      return;
    }
    final maximized = _window?.isMaximized ?? false;
    if (mounted && maximized != _isMaximized) {
      setState(() => _isMaximized = maximized);
    }
  }

  void _toggleMaximize() {
    final window = _window;
    if (window == null) {
      return;
    }
    if (_isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
  }

  @override
  void dispose() {
    final listenerId = _listenerId;
    if (listenerId != null) {
      try {
        wm.WindowManager.instance.removeListener(listenerId);
      } catch (_) {
        // The native API may already be unavailable during teardown.
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final hasWindow = _window != null;

    return ColoredBox(
      key: const ValueKey('windows-titlebar-surface'),
      color: context.chromeColor,
      child: SizedBox(
        height: kWindowsTitleBarHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 4),
              child: Center(
                child: Menubar(
                  border: false,
                  children: [
                    MenuButton(
                      key: const ValueKey('titlebar-app-menu'),
                      subMenu: [
                        MenuButton(
                          key: const ValueKey('titlebar-app-settings'),
                          leading: const Icon(LucideIcons.settings),
                          onPressed: (_) => showSettingsDialog(context),
                          child: const Text('设置'),
                        ),
                      ],
                      child: const Text('应用'),
                    ),
                    MenuButton(
                      onPressed: (_) => showAboutDialog(context),
                      child: const Text('关于'),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: wm.DragToMoveArea(
                window: _window,
                child: const SizedBox.expand(),
              ),
            ),
            _CaptionButton(
              label: '最小化',
              child: wm.WindowCaptionButton.minimize(
                brightness: brightness,
                onPressed: hasWindow ? () => _window?.minimize() : null,
              ),
            ),
            _CaptionButton(
              label: _isMaximized ? '向下还原' : '最大化',
              child: _isMaximized
                  ? wm.WindowCaptionButton.unmaximize(
                      brightness: brightness,
                      onPressed: hasWindow ? _toggleMaximize : null,
                    )
                  : wm.WindowCaptionButton.maximize(
                      brightness: brightness,
                      onPressed: hasWindow ? _toggleMaximize : null,
                    ),
            ),
            _CaptionButton(
              label: '关闭',
              child: wm.WindowCaptionButton.close(
                brightness: brightness,
                onPressed: hasWindow ? () => _window?.close() : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptionButton extends StatelessWidget {
  const _CaptionButton({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(width: 46, height: kWindowsTitleBarHeight, child: child),
    );
  }
}
