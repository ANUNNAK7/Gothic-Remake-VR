// UEVR loads profile plugins before creating its XR instance. Activate this
// explicit layer only inside Gothic, using the Khronos loader's process-local
// settings. Keep the system runtime and other applications' layer lists intact.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <cwchar>

namespace {
constexpr wchar_t layer[] = L"XR_APILAYER_GOTHICVR_controller_actions";
constexpr DWORD capacity = 32768;
static wchar_t location[capacity], paths[capacity], layers[capacity];
static wchar_t shortLocation[capacity];

bool asciiPath(const wchar_t* text) {
    for (const wchar_t* p = text; *p; ++p) if (*p > 127) return false;
    return true;
}

bool append(wchar_t* list, const wchar_t* item) {
    size_t length = wcslen(item);
    for (const wchar_t* p = list; *p;) {
        const wchar_t* end = wcschr(p, L';');
        if (!end) end = p + wcslen(p);
        if (static_cast<size_t>(end - p) == length && !_wcsnicmp(p, item, length)) return true;
        p = *end ? end + 1 : end;
    }
    if (wcslen(list) + length + 2 > capacity) return false;
    if (*list) wcscat(list, L";");
    wcscat(list, item);
    return true;
}

void enableForGame(HMODULE self) {
    DWORD size = GetModuleFileNameW(nullptr, location, capacity);
    if (!size || size >= capacity) return;
    const wchar_t* exe = wcsrchr(location, L'\\');
    if (!exe || _wcsicmp(exe + 1, L"G1R-Win64-Shipping.exe")) return;
    size = GetModuleFileNameW(self, location, capacity);
    if (!size || size >= capacity) return;
    wchar_t* name = wcsrchr(location, L'\\');
    if (!name) return;
    *name = 0;
    wchar_t* plugins = wcsrchr(location, L'\\');
    if (!plugins || _wcsicmp(plugins + 1, L"plugins")) return;
    *plugins = 0;
    constexpr wchar_t suffix[] = L"\\openxr_layers\\GothicVRControllerActions.json";
    if (wcslen(location) + _countof(suffix) > capacity) return;
    wcscat(location, suffix);
    if (GetFileAttributesW(location) == INVALID_FILE_ATTRIBUTES) return;
    *wcsrchr(location, L'\\') = 0;
    // The pinned Windows 1.0.22 loader cannot open some UTF-8 manifest paths.
    // An undiscoverable explicitly requested layer would prevent XR startup.
    const wchar_t* directory = location;
    if (!asciiPath(directory) || wcschr(directory, L';')) {
        DWORD length = GetShortPathNameW(directory, shortLocation, capacity);
        if (!length || length >= capacity || !asciiPath(shortLocation) || wcschr(shortLocation, L';')) return;
        directory = shortLocation;
    }
    if (GetEnvironmentVariableW(L"XR_API_LAYER_PATH", paths, capacity) >= capacity ||
        GetEnvironmentVariableW(L"XR_ENABLE_API_LAYERS", layers, capacity) >= capacity) return;
    // An explicitly enabled layer may rely on registry discovery. An override
    // path would hide it. Leave that configuration alone and use base inputs.
    if (!*paths && *layers) return;
    if (!append(paths, directory) || !append(layers, layer)) return;
    if (SetEnvironmentVariableW(L"XR_API_LAYER_PATH", paths))
        SetEnvironmentVariableW(L"XR_ENABLE_API_LAYERS", layers);
}
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) enableForGame(self);
    return TRUE;
}
