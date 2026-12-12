#pragma once

#include <windows.h>

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_result.h>

#include <string>

// Main (foreground) window only. Owns the multi-select novel picker and the
// WM_DROPFILES forwarding that is scoped to the active local-novel shelf.
void InitializeWindowsLocalNovels(HWND owner,
                                  flutter::BinaryMessenger* messenger);

// Handles `pickLocalNovels` and `setLocalNovelDropEnabled` from triomi/platform.
// Returns false without touching result for methods owned by another host.
bool HandleWindowsLocalNovelAction(
    HWND owner, const std::string& method,
    const flutter::EncodableValue* args,
    flutter::MethodResult<flutter::EncodableValue>* result);

// Consumes WM_DROPFILES only for this module's owner window, always releasing
// the native HDROP handle even when drops are currently disabled.
bool WindowsLocalNovelsOnMessage(HWND window, UINT message, WPARAM wparam,
                                 LPARAM lparam);

// Disables drops and releases the outbound channel. Same UI thread as init.
void CloseWindowsLocalNovels();
