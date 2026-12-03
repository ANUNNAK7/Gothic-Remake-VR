#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef struct lua_State lua_State;
#include "API.h"

static HANDLE repair_process;
static SRWLOCK repair_lock = SRWLOCK_INIT;
static HMODULE self;

BOOL WINAPI DllMain(HINSTANCE module, DWORD reason, LPVOID reserved) {
    if (reason == DLL_PROCESS_ATTACH) self = module;
    if (reason == DLL_PROCESS_DETACH && repair_process) CloseHandle(repair_process);
    return TRUE;
}

static void restart_cursor(const char *event, const char *token) {
    if (!event || strcmp(event, "GothicVR.RestartMenuCursor") != 0 || !token) return;
    size_t size = strlen(token);
    if (size == 0 || size > 48 || strspn(token, "0123456789-") != size) return;
    wchar_t path[1024], args[1200];
    DWORD n = GetModuleFileNameW(self, path, 1024);
    if (!n || n >= 1024) return;
    wchar_t *slash = wcsrchr(path, L'\\');
    if (!slash) return;
    *slash = 0;
    slash = wcsrchr(path, L'\\');  /* profile/plugins -> profile */
    if (!slash) return;
    *slash = 0;
    if (wcscat_s(path, 1024, L"\\tools\\menu-mouse\\GothicVRCursorRepair.exe") != 0) return;
    if (swprintf(args, 1200, L"\"%ls\" %hs", path, token) < 0) return;
    AcquireSRWLockExclusive(&repair_lock);
    if (repair_process && WaitForSingleObject(repair_process, 0) == WAIT_OBJECT_0) {
        CloseHandle(repair_process);
        repair_process = NULL;
    }
    if (!repair_process) {
        STARTUPINFOW si = {0};
        PROCESS_INFORMATION pi = {0};
        si.cb = sizeof(si);
        if (CreateProcessW(path, args, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, NULL, &si, &pi)) {
            repair_process = pi.hProcess;
            CloseHandle(pi.hThread);
        }
    }
    ReleaseSRWLockExclusive(&repair_lock);
}

__declspec(dllexport) void uevr_plugin_required_version(UEVR_PluginVersion *v) {
    v->major = UEVR_PLUGIN_VERSION_MAJOR;
    v->minor = UEVR_PLUGIN_VERSION_MINOR;
    v->patch = UEVR_PLUGIN_VERSION_PATCH;
}

__declspec(dllexport) bool uevr_plugin_initialize(const UEVR_PluginInitializeParam *p) {
    return p && p->callbacks && p->callbacks->on_custom_event && p->callbacks->on_custom_event(restart_cursor);
}
