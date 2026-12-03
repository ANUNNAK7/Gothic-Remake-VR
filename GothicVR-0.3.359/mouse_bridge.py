"""Menu-only mouse bridge. No OpenVR, injection, or graphics dependencies."""
import ctypes as c
from ctypes import wintypes as w
import json, os, sys, time
from pathlib import Path

def valid_packet(data):
    return (isinstance(data,dict) and data.get('active') is True and isinstance(data.get('u'),(int,float))
            and isinstance(data.get('v'),(int,float)) and 0<=data['u']<=1 and 0<=data['v']<=1)

class MenuPackets:
    def __init__(self):
        self.packet={}
        self.last_seq=None
        self.received=float('-inf')

    def read(self,path,now):
        # Lua replaces the file contents every UI frame. A partial read is not
        # a released trigger. A complete close packet still takes effect at once.
        try:
            if time.time()-path.stat().st_mtime<.25:
                data=json.loads(path.read_text(encoding='utf-8'))
                if isinstance(data,dict) and isinstance(data.get('seq'),int) and data['seq']!=self.last_seq:
                    self.packet=data
                    self.last_seq=data['seq']
                    self.received=now
        except (OSError, ValueError):
            pass
        return self.packet if now-self.received<.25 else {}

def open_cursor_owner(kernel):
    pid=os.environ.get('GOTHICVR_CURSOR_OWNER_PID')
    started=os.environ.get('GOTHICVR_CURSOR_OWNER_START')
    if pid is None and started is None:
        return None
    if not (pid and pid.isdecimal() and started and started.isdecimal()):
        raise ValueError('Invalid cursor owner')
    # A real handle stays bound to the same process even if Windows reuses the PID.
    handle=kernel.OpenProcess(0x00100000 | 0x1000,False,int(pid))
    if not handle:
        raise c.WinError(c.get_last_error())
    try:
        times=[w.FILETIME() for _ in range(4)]
        kernel.GetProcessTimes.argtypes=[w.HANDLE]+[c.POINTER(w.FILETIME)]*4
        if not kernel.GetProcessTimes(handle,*(c.byref(value) for value in times)):
            raise c.WinError(c.get_last_error())
        created=times[0].dwHighDateTime << 32 | times[0].dwLowDateTime
        if created!=int(started):
            raise RuntimeError('Cursor owner has changed')
        return handle
    except BaseException:
        kernel.CloseHandle(handle)
        raise

def main(path):
    user=c.WinDLL('user32',use_last_error=True);kernel=c.WinDLL('kernel32',use_last_error=True)
    user.SetProcessDPIAware()
    user.GetForegroundWindow.restype=w.HWND
    user.GetWindowThreadProcessId.argtypes=[w.HWND,c.POINTER(w.DWORD)]
    user.GetClientRect.argtypes=[w.HWND,c.POINTER(w.RECT)]
    user.ClientToScreen.argtypes=[w.HWND,c.POINTER(w.POINT)]
    user.SetCursorPos.argtypes=[c.c_int,c.c_int];user.SetCursorPos.restype=w.BOOL
    user.keybd_event.argtypes=[w.BYTE,w.BYTE,w.DWORD,c.c_size_t]
    kernel.OpenProcess.argtypes=[w.DWORD,w.BOOL,w.DWORD];kernel.OpenProcess.restype=w.HANDLE
    kernel.QueryFullProcessImageNameW.argtypes=[w.HANDLE,w.DWORD,w.LPWSTR,c.POINTER(w.DWORD)]
    kernel.CloseHandle.argtypes=[w.HANDLE]
    # Singleton prevents duplicate button events when restarting the launcher.
    kernel.CreateMutexW.argtypes=[c.c_void_p,w.BOOL,w.LPCWSTR];kernel.CreateMutexW.restype=w.HANDLE
    mutex=kernel.CreateMutexW(None,False,'Local\\GothicVR_MenuMouse')
    if not mutex: raise c.WinError(c.get_last_error())
    if c.get_last_error()==183:
        kernel.CloseHandle(mutex)
        return
    kernel.CreateEventW.argtypes=[c.c_void_p,w.BOOL,w.BOOL,w.LPCWSTR]
    kernel.CreateEventW.restype=w.HANDLE
    stop=kernel.CreateEventW(None,False,False,'Local\\GothicVR_MenuMouse_Stop')
    if not stop:
        error=c.get_last_error()
        kernel.CloseHandle(mutex)
        raise c.WinError(error)
    kernel.WaitForMultipleObjects.argtypes=[w.DWORD,c.POINTER(w.HANDLE),w.BOOL,w.DWORD]
    kernel.WaitForMultipleObjects.restype=w.DWORD
    packets=MenuPackets()
    down=False;assign_down=False;last_cursor=None;cached_pid=None;game=False;checked=0;last_wheel_seq=None
    status_path=path.with_name('gothic_vr_mouse_bridge_status.json');report_at=0;move_ok=None
    reported_game=None
    owner=None
    try:
        owner=open_cursor_owner(kernel)
        signals=(w.HANDLE*2)(stop,owner)
        count=2 if owner else 1
        while True:
            now=time.monotonic();packet=packets.read(path,now)
            hwnd=user.GetForegroundWindow();pid=w.DWORD();user.GetWindowThreadProcessId(hwnd,c.byref(pid))
            if pid.value!=cached_pid or now-checked>1:
                cached_pid=pid.value;checked=now;game=False
                handle=kernel.OpenProcess(0x1000,False,pid.value)
                if handle:
                    buf=c.create_unicode_buffer(32768);size=w.DWORD(len(buf))
                    if kernel.QueryFullProcessImageNameW(handle,0,buf,c.byref(size)):
                        game=Path(buf.value).name.lower()=='g1r-win64-shipping.exe'
                    kernel.CloseHandle(handle)
            active=game and valid_packet(packet)
            wanted=active and packet.get('down') is True
            if active:
                rect=w.RECT();point=w.POINT()
                if user.GetClientRect(hwnd,c.byref(rect)) and user.ClientToScreen(hwnd,c.byref(point)) and rect.right>0 and rect.bottom>0:
                    cursor=(point.x+round(packet['u']*(rect.right-1)),point.y+round(packet['v']*(rect.bottom-1)))
                    if last_cursor!=cursor:
                        move_ok=bool(user.SetCursorPos(*cursor))
                        if move_ok:
                            user.mouse_event(0x0001,0,0,0,0)
                            last_cursor=cursor
                else: wanted=False
            else: last_cursor=None
            if wanted!=down:
                user.mouse_event(0x0002 if wanted else 0x0004,0,0,0,0);down=wanted
            assign=game and packet.get('menu') is True and packet.get('assign') is True
            if assign!=assign_down:
                user.keybd_event(0x42,0x30,0 if assign else 2,0)
                assign_down=assign
            wheel_seq=packet.get('wheel_seq')
            if active and wheel_seq!=last_wheel_seq and packet.get('wheel_delta') in (-1,1):
                user.mouse_event(0x0800,0,0,int(packet['wheel_delta'])*120,0)
            if isinstance(wheel_seq,int): last_wheel_seq=wheel_seq
            if now>=report_at or game!=reported_game:
                report_at=now+2
                report={'version':'0.3.327','pid':os.getpid(),'time':time.time(),'foreground_game':game,'foreground_pid':pid.value,
                        'packet_active':packet.get('active',False),'packet_seq':packet.get('seq'),
                        'fresh':bool(packet),'moving':active,'move_ok':move_ok,'down':down,'assign_down':assign_down}
                try:
                    temporary=status_path.with_suffix('.tmp')
                    temporary.write_text(json.dumps(report),encoding='utf-8');temporary.replace(status_path)
                    reported_game=game
                except OSError:
                    # Antivirus or the Lua reader can briefly hold the file open.
                    reported_game=game;report_at=now+.25
            result=kernel.WaitForMultipleObjects(count,signals,False,11)
            if result<count: break
            if result!=258: raise c.WinError(c.get_last_error())
    finally:
        if down:user.mouse_event(0x0004,0,0,0,0)
        if assign_down:user.keybd_event(0x42,0x30,2,0)
        if owner:kernel.CloseHandle(owner)
        kernel.CloseHandle(stop)
        kernel.CloseHandle(mutex)

if __name__=='__main__':main(Path(sys.argv[1]))
