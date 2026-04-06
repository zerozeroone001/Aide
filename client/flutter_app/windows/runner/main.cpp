#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>
#include <string>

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
  // Prefer integrated/low-power GPU on Windows to reduce EGL context-loss
  // probability on some driver stacks.
  project.set_gpu_preference(flutter::GpuPreference::LowPowerPreference);
  project.set_ui_thread_policy(flutter::UIThreadPolicy::RunOnPlatformThread);

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  const bool disableSafeRendering =
      std::find(command_line_arguments.begin(), command_line_arguments.end(),
                "--disable-safe-rendering") != command_line_arguments.end();
  if (!disableSafeRendering) {
    command_line_arguments.erase(
        std::remove_if(
            command_line_arguments.begin(), command_line_arguments.end(),
            [](const std::string &arg) {
              return arg.rfind("--enable-impeller=", 0) == 0 ||
                     arg == "--enable-software-rendering";
            }),
        command_line_arguments.end());
    command_line_arguments.push_back("--enable-impeller=false");
    command_line_arguments.push_back("--enable-software-rendering");
  }

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  window.SetMinSize(Win32Window::Size(1120, 700));
  if (!window.Create(L"flutter_app", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
