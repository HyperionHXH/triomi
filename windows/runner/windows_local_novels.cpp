#include "windows_local_novels.h"

#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <algorithm>
#include <cwctype>
#include <filesystem>
#include <memory>
#include <string>
#include <utility>
#include <variant>
#include <vector>

namespace {
using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Microsoft::WRL::ComPtr;

HWND owner = nullptr;
bool drop_enabled = false;
std::unique_ptr<flutter::MethodChannel<EncodableValue>> drop_channel;

std::string Utf8(const std::wstring& value) {
  if (value.empty()) return {};
  const int size = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS,
      value.data(), static_cast<int>(value.size()), nullptr, 0, nullptr, nullptr);
  if (size <= 0) return {};
  std::string text(static_cast<size_t>(size), '\0');
  WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, value.data(),
      static_cast<int>(value.size()), text.data(), size, nullptr, nullptr);
  return text;
}

bool SupportedNovel(const std::wstring& path) {
  auto ext = std::filesystem::path(path).extension().wstring();
  std::transform(ext.begin(), ext.end(), ext.begin(),
                 [](wchar_t c) { return static_cast<wchar_t>(towlower(c)); });
  return ext == L".txt" || ext == L".epub";
}

// Builds the {path, name} list for TXT and EPUB files.
EncodableValue NovelList(const std::vector<std::wstring>& paths) {
  EncodableList list;
  for (const auto& path : paths) {
    if (path.empty() || !SupportedNovel(path)) continue;
    list.push_back(EncodableValue(EncodableMap{
        {EncodableValue("path"), EncodableValue(Utf8(path))},
        {EncodableValue("name"),
         EncodableValue(Utf8(std::filesystem::path(path).filename().wstring()))},
    }));
  }
  return EncodableValue(std::move(list));
}

const bool* EnabledFlag(const EncodableValue* args) {
  const auto* map = args ? std::get_if<EncodableMap>(args) : nullptr;
  if (!map) return nullptr;
  const auto entry = map->find(EncodableValue("enabled"));
  if (entry == map->end()) return nullptr;
  return std::get_if<bool>(&entry->second);
}

// Multi-select dialog returning original Unicode paths; never copies the files.
HRESULT PickNovels(HWND parent, std::vector<std::wstring>* paths) {
  ComPtr<IFileOpenDialog> dialog;
  HRESULT hr = CoCreateInstance(CLSID_FileOpenDialog, nullptr,
      CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&dialog));
  FILEOPENDIALOGOPTIONS options = 0;
  if (SUCCEEDED(hr)) hr = dialog->GetOptions(&options);
  if (SUCCEEDED(hr)) {
    hr = dialog->SetOptions(options | FOS_FORCEFILESYSTEM | FOS_FILEMUSTEXIST |
        FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR | FOS_ALLOWMULTISELECT);
  }
  const COMDLG_FILTERSPEC filters[] = {
      {L"Novels (TXT / EPUB)", L"*.txt;*.epub"}};
  if (SUCCEEDED(hr)) hr = dialog->SetFileTypes(1, filters);
  if (SUCCEEDED(hr)) hr = dialog->Show(parent);
  if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) return hr;
  ComPtr<IShellItemArray> items;
  if (SUCCEEDED(hr)) hr = dialog->GetResults(items.GetAddressOf());
  DWORD count = 0;
  if (SUCCEEDED(hr)) hr = items->GetCount(&count);
  for (DWORD i = 0; SUCCEEDED(hr) && i < count; ++i) {
    ComPtr<IShellItem> item;
    hr = items->GetItemAt(i, item.GetAddressOf());
    if (FAILED(hr)) break;
    PWSTR raw = nullptr;
    hr = item->GetDisplayName(SIGDN_FILESYSPATH, &raw);
    if (FAILED(hr) || !raw) {
      CoTaskMemFree(raw);
      if (SUCCEEDED(hr)) hr = E_FAIL;
      break;
    }
    paths->push_back(raw);
    CoTaskMemFree(raw);
  }
  return hr;
}
}  // namespace

void InitializeWindowsLocalNovels(HWND window,
                                  flutter::BinaryMessenger* messenger) {
  owner = window;
  drop_enabled = false;
  drop_channel = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "triomi/local-novel-drops",
      &flutter::StandardMethodCodec::GetInstance());
}

bool HandleWindowsLocalNovelAction(
    HWND window, const std::string& method, const EncodableValue* args,
    flutter::MethodResult<EncodableValue>* result) {
  if (method == "setLocalNovelDropEnabled") {
    const bool* enabled = EnabledFlag(args);
    if (!enabled) {
      result->Error("invalid_args", "enabled flag is required");
      return true;
    }
    if (window && IsWindow(window)) {
      DragAcceptFiles(window, *enabled ? TRUE : FALSE);
      drop_enabled = *enabled;
    } else {
      drop_enabled = false;
    }
    result->Success(EncodableValue(drop_enabled));
    return true;
  }
  if (method == "pickLocalNovels") {
    try {
      std::vector<std::wstring> paths;
      const HRESULT hr = PickNovels(window, &paths);
      if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
        result->Success(EncodableValue(EncodableList{}));
        return true;
      }
      if (FAILED(hr)) {
        result->Error("picker_failed", "Cannot read Windows dialog selection");
        return true;
      }
      result->Success(NovelList(paths));
    } catch (const std::exception& error) {
      result->Error("picker_failed", error.what());
    }
    return true;
  }
  return false;
}

bool WindowsLocalNovelsOnMessage(HWND window, UINT message, WPARAM wparam,
                                 LPARAM /*lparam*/) {
  if (message != WM_DROPFILES) return false;
  if (!owner || window != owner) return false;
  const auto drop = reinterpret_cast<HDROP>(wparam);
  if (!drop) return true;
  std::vector<std::wstring> paths;
  if (drop_enabled && drop_channel) {
    const UINT count = DragQueryFileW(drop, 0xFFFFFFFF, nullptr, 0);
    for (UINT i = 0; i < count; ++i) {
      const UINT length = DragQueryFileW(drop, i, nullptr, 0);
      if (!length) continue;
      std::wstring path(static_cast<size_t>(length) + 1, L'\0');
      const UINT copied = DragQueryFileW(drop, i, path.data(), length + 1);
      if (!copied) continue;
      path.resize(copied);
      paths.push_back(std::move(path));
    }
  }
  // Release the native drop handle in every case so Windows does not leak it.
  DragFinish(drop);
  if (!paths.empty() && drop_channel) {
    auto list = NovelList(paths);
    if (!std::get<EncodableList>(list).empty()) {
      drop_channel->InvokeMethod(
          "localNovelDropped",
          std::make_unique<EncodableValue>(std::move(list)));
    }
  }
  return true;
}

void CloseWindowsLocalNovels() {
  if (owner && IsWindow(owner)) DragAcceptFiles(owner, FALSE);
  drop_enabled = false;
  drop_channel.reset();
  owner = nullptr;
}
