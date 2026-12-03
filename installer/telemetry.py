import ctypes as ct
import json
import os
from pathlib import Path
import sys
import time

sys.path.insert(0, str(Path(__file__).parent / "lib"))
import openvr

class Util(ct.Structure):
    _fields_ = [("gpu", ct.c_uint), ("memory", ct.c_uint)]

class Memory(ct.Structure):
    _fields_ = [(key, ct.c_ulonglong) for key in ("total", "free", "used")]

def gpu_reader():
    lib = ct.WinDLL("nvml.dll")
    if lib.nvmlInit_v2():
        raise RuntimeError("NVML initialization failed")
    device = ct.c_void_p()
    if lib.nvmlDeviceGetHandleByIndex_v2(0, ct.byref(device)):
        raise RuntimeError("GPU unavailable")
    def sample():
        u, m = Util(), Memory()
        values = {}
        if not lib.nvmlDeviceGetUtilizationRates(device, ct.byref(u)):
            values["gpu"] = u.gpu
        if not lib.nvmlDeviceGetMemoryInfo(device, ct.byref(m)):
            values.update(used=m.used / 2**30, total=m.total / 2**30)
        return values
    return sample

def scene_process(pid):
    if not pid:
        return ""
    kernel = ct.windll.kernel32
    kernel.OpenProcess.restype = ct.c_void_p
    handle = kernel.OpenProcess(0x1000, False, pid)
    if not handle:
        return ""
    try:
        size = ct.c_uint32(512)
        path = ct.create_unicode_buffer(size.value)
        if kernel.QueryFullProcessImageNameW(ct.c_void_p(handle), 0, path, ct.byref(size)):
            return Path(path.value).name.lower()
        return ""
    finally:
        kernel.CloseHandle(ct.c_void_p(handle))


def steamvr_sample(system):
    result = {}
    hz = system.getFloatTrackedDeviceProperty(0, openvr.Prop_DisplayFrequency_Float)
    if hz > 0:
        result["hmd_hz"] = hz
    seconds = system.getFloatTrackedDeviceProperty(0, openvr.Prop_SecondsFromVsyncToPhotons_Float)
    if seconds > 0:
        result["display"] = seconds * 1000
    compositor = openvr.VRCompositor()
    pid = compositor.getCurrentSceneFocusProcess()
    result["gothic_scene"] = scene_process(pid) == "g1r-win64-shipping.exe"
    frame = openvr.Compositor_FrameTiming()
    frame.m_nSize = ct.sizeof(frame)
    if result["gothic_scene"] and compositor.function_table.getFrameTiming(ct.byref(frame), 0):
        result.update(compositor=frame.m_flCompositorRenderGpuMs,
                      client_interval_ms=frame.m_flClientFrameIntervalMs, presents=frame.m_nNumFramePresents)
        if frame.m_flPreSubmitGpuMs + frame.m_flPostSubmitGpuMs > 0:
            result.update(scene_pre_gpu_ms=frame.m_flPreSubmitGpuMs, scene_post_gpu_ms=frame.m_flPostSubmitGpuMs)
    return result


def main():
    sample = gpu_reader()
    if "--test" in sys.argv:
        print(sample())
        return
    if "--once" in sys.argv:
        values = sample()
        try:
            system = openvr.init(openvr.VRApplication_Background)
            values.update(steamvr_sample(system))
        except openvr.OpenVRError as exc:
            values["steamvr"] = type(exc).__name__
        finally:
            openvr.shutdown()
        print(json.dumps(values))
        return
    mutex = ct.windll.kernel32.CreateMutexW(None, False, "Local\\GothicVR252FrameMonitor")
    if not mutex or ct.windll.kernel32.GetLastError() == 183:
        return
    folder = Path(os.environ["APPDATA"]) / "UnrealVRMod/G1R-Win64-Shipping/data"
    heartbeat = folder / "gothic_vr_monitor_alive.json"
    output = folder / "gothic_vr_metrics.json"
    system = None
    retry = 0
    last_active = time.monotonic()
    while time.monotonic() - last_active < 180:
        if heartbeat.exists() and time.time()-heartbeat.stat().st_mtime < 12:
            last_active = time.monotonic()
            values = sample()
            if system is None and time.monotonic() >= retry:
                retry = time.monotonic()+15
                try:
                    system = openvr.init(openvr.VRApplication_Background)
                except openvr.OpenVRError:
                    pass
            if system:
                try:
                    values.update(steamvr_sample(system))
                except Exception:
                    openvr.shutdown()
                    system = None
            values["timestamp"] = int(time.time())
            tmp = output.with_suffix(".tmp")
            try:
                tmp.write_text(json.dumps(values), encoding="utf-8")
                tmp.replace(output)
            except OSError:
                pass
        elif system:
            openvr.shutdown()
            system = None
        time.sleep(2)

if __name__ == "__main__":
    main()
