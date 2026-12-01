#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "openspeak_native.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Single instance: a second launch (e.g. from the taskbar while the window
  // sits in the tray) asks the running instance to show itself and exits.
  auto command_line_arguments = GetCommandLineArguments();
  const bool restarting = std::find(command_line_arguments.begin(),
                                    command_line_arguments.end(), "--restart") !=
                          command_line_arguments.end();
  HANDLE instance_mutex = ::CreateMutexW(nullptr, TRUE, L"Local\\OpenSpeak.SingleInstance");
  if (!instance_mutex) return EXIT_FAILURE;
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    // The GPU restart button launches its successor before exiting. Wait
    // for ownership, including when Dart's exit() abandons the mutex.
    DWORD wait = restarting ? ::WaitForSingleObject(instance_mutex, 10000) : WAIT_TIMEOUT;
    if (wait != WAIT_OBJECT_0 && wait != WAIT_ABANDONED) {
      if (HWND existing = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW", L"OpenSpeak")) {
        DWORD pid = 0;
        ::GetWindowThreadProcessId(existing, &pid);
        ::AllowSetForegroundWindow(pid);
        ::PostMessageW(existing, OpenSpeakNative::kActivateMessage, 0, 0);
      }
      ::CloseHandle(instance_mutex);
      return EXIT_SUCCESS;
    }
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1000, 700);
  if (!window.Create(L"OpenSpeak", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  ::ReleaseMutex(instance_mutex);
  ::CloseHandle(instance_mutex);
  return EXIT_SUCCESS;
}
