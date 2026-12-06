import ctypes
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from win_game import module_names, processes
from player_text import text


def game_is_running(game):
    return any(path and path.resolve() == game for _, path in processes(game.name))


def game_instances(game):
    bootstrap = game.parents[3] / game.name
    matches = []
    for pid, path in processes(game.name):
        if path and path.resolve() == game:
            matches.append(pid)
        elif not path or path.resolve() != bootstrap:
            raise RuntimeError(text("session"))
    if len(matches) > 1:
        raise RuntimeError(text("duplicate"))
    return matches


def wait_for_input(game, timeout):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        for pid in game_instances(game):
            names = module_names(pid)
            if "uevrbackend.dll" in names:
                return True
            if "xinput1_4.dll" in names and pid in game_instances(game):
                return False
        time.sleep(1)
    raise RuntimeError(text("xinput"))


def mouse_running():
    # The developer shortcut and the tester launcher share this helper.
    kernel = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel.OpenMutexW.argtypes = [ctypes.c_uint32, ctypes.c_int, ctypes.c_wchar_p]
    kernel.OpenMutexW.restype = ctypes.c_void_p
    handle = kernel.OpenMutexW(0x00100000, False, "Local\\GothicVR_MenuMouse")
    if handle:
        kernel.CloseHandle(ctypes.c_void_p(handle))
        return True
    return ctypes.get_last_error() == 5


def play():
    base = Path(__file__).resolve().parent
    cfg = json.loads((base / "installation.json").read_text(encoding="utf-8"))
    os.environ.setdefault("GOTHICVR_UI_LANGUAGE", cfg.get("language", "en"))
    game = (Path(cfg["game"]) / "G1R/Binaries/Win64/G1R-Win64-Shipping.exe").resolve()
    injector = base / "UEVR/UEVRInjector.exe"
    if not game.is_file() or not injector.is_file():
        raise RuntimeError(text("moved"))
    api = ctypes.WinDLL("kernel32", use_last_error=True)
    api.CreateMutexW.restype = ctypes.c_void_p
    handle = api.CreateMutexW(None, False, "Local\\GothicVRLauncher")
    if not handle:
        raise ctypes.WinError(ctypes.get_last_error())
    if ctypes.get_last_error() == 183:
        api.CloseHandle(ctypes.c_void_p(handle))
        return
    children = []
    mouse = None
    try:
        game_instances(game)
        if not processes(game.name):
            os.startfile("steam://rungameid/1297900")
        if not wait_for_input(game, 300):
            env = os.environ.copy()
            dotnet = base / "dotnet"
            if (dotnet / "dotnet.exe").is_file():
                env.update(DOTNET_ROOT=str(dotnet), DOTNET_ROOT_X64=str(dotnet), DOTNET_MULTILEVEL_LOOKUP="0")
            resolved = subprocess.run([str(base / "GothicVRRuntime.exe"), "--prepare", str(injector)],
                                      capture_output=True, encoding="utf-8", errors="replace",
                                      creationflags=subprocess.CREATE_NO_WINDOW)
            if resolved.returncode:
                raise RuntimeError(resolved.stderr.strip() or text("runtime_fail"))
            injector = Path(resolved.stdout.strip())
            frontend = subprocess.Popen([str(injector), "--attach=" + game.name], cwd=injector.parent, env=env)
            children.append(frontend)
        python = base / "python/pythonw.exe"
        data = Path(os.environ["APPDATA"]) / "UnrealVRMod/G1R-Win64-Shipping/data"
        mouse_args = [str(python), "-B", str(data.parent / "tools/menu-mouse/mouse_bridge.pyc"),
                      str(data / "gothic_vr_mouse.json")]
        children.append(subprocess.Popen([str(python), "-B", str(base / "monitor/telemetry.pyc")], cwd=base))
        # The mod selection screen and the actual game may be separate processes.
        last_seen = time.monotonic()
        while True:
            if game_is_running(game):
                last_seen = time.monotonic()
                if (mouse is None or mouse.poll() is not None) and not mouse_running():
                    mouse = subprocess.Popen(mouse_args, cwd=base)
            elif time.monotonic() - last_seen >= 60:
                break
            time.sleep(4)
    finally:
        if mouse is not None and mouse.poll() is None:
            mouse.terminate()
        for child in children:
            if child.poll() is None:
                child.terminate()
        api.CloseHandle(ctypes.c_void_p(handle))


if __name__ == "__main__":
    try:
        play()
    except Exception as exc:
        ctypes.windll.user32.MessageBoxW(0, str(exc), "GothicVR", 16)
