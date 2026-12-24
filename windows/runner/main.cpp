#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  const int screen_width = ::GetSystemMetrics(SM_CXSCREEN);
  const int screen_height = ::GetSystemMetrics(SM_CYSCREEN);
  const int available_width = screen_width > 80 ? screen_width - 80 : screen_width;
  const int available_height =
      screen_height > 80 ? screen_height - 80 : screen_height;
  const int window_width = available_width < 1360 ? available_width : 1360;
  const int window_height = available_height < 880 ? available_height : 880;
  Win32Window::Point origin(
      (screen_width - window_width) / 2 > 0
          ? (screen_width - window_width) / 2
          : 0,
      (screen_height - window_height) / 2 > 0
          ? (screen_height - window_height) / 2
          : 0);
  Win32Window::Size size(window_width, window_height);
  if (!window.Create(L"meows", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    // TranslateMessage turns Alt+<key> into WM_SYSCHAR, which the engine
    // forwards to DefWindowProc, and Windows answers with a "ding" whenever
    // no menu mnemonic matches. The app binds Alt combinations as shortcuts,
    // so leave them untranslated: the engine still receives the key down and
    // key up events (the same path used by Ctrl shortcuts). Alt+Space stays
    // translated so the system menu keeps working.
    if (msg.message != WM_SYSKEYDOWN || msg.wParam == VK_SPACE) {
      ::TranslateMessage(&msg);
    }
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
