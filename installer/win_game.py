import ctypes
from ctypes import wintypes
from pathlib import Path


def module_names(pid):
    """Read the loaded module names in the selected x64 game process."""
    class Module(ctypes.Structure):
        _fields_ = [
            ("size", wintypes.DWORD), ("id", wintypes.DWORD), ("pid", wintypes.DWORD),
            ("global_refs", wintypes.DWORD), ("process_refs", wintypes.DWORD),
            ("base", ctypes.c_void_p), ("bytes", wintypes.DWORD), ("handle", wintypes.HMODULE),
            ("name", wintypes.WCHAR * 256), ("path", wintypes.WCHAR * 260),
        ]
    api = ctypes.WinDLL("kernel32", use_last_error=True)
    api.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
    snapshot = api.CreateToolhelp32Snapshot(0x08 | 0x10, pid)
    if snapshot == ctypes.c_void_p(-1).value:
        return set()
    try:
        entry = Module()
        entry.size = ctypes.sizeof(entry)
        handle = wintypes.HANDLE(snapshot)
        ok = api.Module32FirstW(handle, ctypes.byref(entry))
        names = set()
        while ok:
            names.add(entry.name.casefold())
            ok = api.Module32NextW(handle, ctypes.byref(entry))
        return names
    finally:
        api.CloseHandle(wintypes.HANDLE(snapshot))


def processes(executable):
    """Return (pid, image path) for accessible instances of this executable."""
    class Entry(ctypes.Structure):
        _fields_ = [
            ("size", wintypes.DWORD), ("usage", wintypes.DWORD),
            ("pid", wintypes.DWORD), ("heap", ctypes.c_size_t),
            ("module", wintypes.DWORD), ("threads", wintypes.DWORD),
            ("parent", wintypes.DWORD), ("priority", wintypes.LONG),
            ("flags", wintypes.DWORD), ("name", wintypes.WCHAR * 260),
        ]
    api = ctypes.WinDLL("kernel32", use_last_error=True)
    api.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
    api.OpenProcess.restype = wintypes.HANDLE
    snap = api.CreateToolhelp32Snapshot(2, 0)
    if snap == ctypes.c_void_p(-1).value:
        raise ctypes.WinError(ctypes.get_last_error())
    result = []
    try:
        entry = Entry()
        entry.size = ctypes.sizeof(entry)
        ok = api.Process32FirstW(wintypes.HANDLE(snap), ctypes.byref(entry))
        while ok:
            if entry.name.casefold() == executable.casefold():
                proc = api.OpenProcess(0x1000, False, entry.pid)
                path = None
                if proc:
                    try:
                        buf = ctypes.create_unicode_buffer(32768)
                        count = wintypes.DWORD(len(buf))
                        if api.QueryFullProcessImageNameW(wintypes.HANDLE(proc), 0, buf, ctypes.byref(count)):
                            path = Path(buf.value)
                    finally:
                        api.CloseHandle(wintypes.HANDLE(proc))
                result.append((entry.pid, path))
            ok = api.Process32NextW(wintypes.HANDLE(snap), ctypes.byref(entry))
    finally:
        api.CloseHandle(wintypes.HANDLE(snap))
    return result
