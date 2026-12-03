using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Management;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;

static class CursorRepair {
    static readonly string tools = AppDomain.CurrentDomain.BaseDirectory;
    static readonly string data = Path.GetFullPath(Path.Combine(tools, @"..\..\data"));
    static readonly string packet = Path.Combine(data, "gothic_vr_mouse.json");
    static readonly string report = Path.Combine(data, "gothic_vr_mouse_bridge_status.json");
    static readonly JavaScriptSerializer json = new JavaScriptSerializer();

    [DllImport("shell32.dll", CharSet=CharSet.Unicode)]
    static extern IntPtr CommandLineToArgvW(string line, out int count);
    [DllImport("kernel32.dll")] static extern IntPtr LocalFree(IntPtr value);
    [DllImport("user32.dll")] static extern void mouse_event(uint flags, int x, int y, uint d, UIntPtr extra);
    [DllImport("user32.dll")] static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);

    static bool SamePath(string a, string b) {
        return Path.IsPathRooted(a) && string.Equals(Path.GetFullPath(a), Path.GetFullPath(b), StringComparison.OrdinalIgnoreCase);
    }
    static bool OurArguments(string line) {
        int n;
        IntPtr ptr = CommandLineToArgvW(line, out n);
        if (ptr == IntPtr.Zero) return false;
        try {
            if (n != 3 && n != 4) return false;
            string[] argv = new string[n];
            for (int i=0; i<n; i++) argv[i]=Marshal.PtrToStringUni(Marshal.ReadIntPtr(ptr,i*IntPtr.Size));
            return (n==3 || argv[1]=="-B") && SamePath(argv[n-1],packet)
                && (SamePath(argv[n-2],Path.Combine(tools,"mouse_bridge.pyc"))
                    || SamePath(argv[n-2],Path.Combine(tools,"mouse_bridge.py")));
        } finally { LocalFree(ptr); }
    }
    static List<Process> Workers() {
        var result=new List<Process>();
        int session=Process.GetCurrentProcess().SessionId;
        using(var query=new ManagementObjectSearcher("SELECT ProcessId,CommandLine,CreationDate FROM Win32_Process WHERE SessionId="
            +session+" AND (Name='pythonw.exe' OR Name='python.exe')"))
        using(var items=query.Get()) foreach(ManagementObject item in items) using(item) {
            string line=item["CommandLine"] as string;
            if (string.IsNullOrEmpty(line) || !OurArguments(line)) continue;
            Process process=null;
            try {
                process=Process.GetProcessById(Convert.ToInt32(item["ProcessId"]));
                var pinned=process.Handle;
                var creation=ManagementDateTimeConverter.ToDateTime((string)item["CreationDate"]);
                if (Math.Abs((creation.ToUniversalTime()-process.StartTime.ToUniversalTime()).TotalMilliseconds)<1) {
                    result.Add(process); process=null;
                }
            } catch(ArgumentException) {} catch(InvalidOperationException) {}
            finally { if(process!=null) process.Dispose(); }
        }
        return result;
    }
    static Dictionary<string,object> Status() {
        try { return json.Deserialize<Dictionary<string,object>>(File.ReadAllText(report)); }
        catch(IOException) {} catch(ArgumentException) {}
        return new Dictionary<string,object>();
    }
    static bool Held(Dictionary<string,object> status,string key) {
        object value;
        return status.TryGetValue(key,out value) && object.Equals(value,true);
    }
    static int Restart(Process owner) {
        string local=Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        string versionFile=Path.Combine(tools,"runtime.version");
        string version=File.Exists(versionFile) ? File.ReadAllText(versionFile).Trim() : "0.3.291";
        if (!Regex.IsMatch(version,@"\A[0-9]+\.[0-9]+\.[0-9]+\z")) throw new InvalidDataException("Invalid cursor runtime version.");
        string python=Path.Combine(local,"GothicVR",version,@"python\pythonw.exe");
        string script=Path.Combine(tools,"mouse_bridge.pyc");
        if (!File.Exists(python) || !File.Exists(script)) throw new FileNotFoundException("Reinstall the GothicVR cursor files.");
        var old=Workers();
        try {
            if (old.Count>0) {
                try { using(var stop=EventWaitHandle.OpenExisting(@"Local\GothicVR_MenuMouse_Stop")) stop.Set(); }
                catch(WaitHandleCannotBeOpenedException) {}
                foreach(var process in old) {
                    if (process.WaitForExit(1500)) continue;
                    // Compatibility with the original helper and recovery from a stalled loop.
                    var status=Status();
                    try { process.Kill(); } catch(InvalidOperationException) { if (!process.HasExited) throw; }
                    if (!process.WaitForExit(2000)) throw new IOException("The previous helper did not exit.");
                    object reportedPid;
                    bool ours=status.TryGetValue("pid",out reportedPid)
                        ? Convert.ToInt32(reportedPid)==process.Id
                        : (DateTime.UtcNow-File.GetLastWriteTimeUtc(report)).TotalSeconds<5;
                    if (ours && Held(status,"down")) mouse_event(4,0,0,0,UIntPtr.Zero);
                    if (ours && Held(status,"assign_down")) keybd_event(0x42,0x30,2,UIntPtr.Zero);
                }
            }
            var after=DateTime.UtcNow.AddMilliseconds(-30);
            var info=new ProcessStartInfo(python,"-B \""+script+"\" \""+packet+"\"") {
                WorkingDirectory=tools,UseShellExecute=false,CreateNoWindow=true
            };
            info.EnvironmentVariables["GOTHICVR_CURSOR_OWNER_PID"]=owner.Id.ToString();
            info.EnvironmentVariables["GOTHICVR_CURSOR_OWNER_START"]=owner.StartTime.ToUniversalTime().ToFileTimeUtc().ToString();
            using(var child=Process.Start(info)) {
                var timer=Stopwatch.StartNew();
                while(timer.ElapsedMilliseconds<7000) {
                    if(File.GetLastWriteTimeUtc(report)>=after) {
                        object pid;
                        if(Status().TryGetValue("pid",out pid)) {
                            int id=Convert.ToInt32(pid);
                            if(id==child.Id && !child.HasExited) return id;
                            // The launcher may have already started the replacement.
                            var workers=Workers();
                            try { if(workers.Exists(p=>p.Id==id && !p.HasExited)) return id; }
                            finally { foreach(var p in workers) p.Dispose(); }
                        }
                    }
                    Thread.Sleep(125);
                }
            }
            throw new IOException("No heartbeat from the new mouse helper.");
        } finally { foreach(var process in old) process.Dispose(); }
    }
    static int Main(string[] args) {
        if(args.Length!=1 || !Regex.IsMatch(args[0],@"\A[0-9-]{1,48}\z")) return 2;
        string token=args[0];
        bool ready=false; int pid=0; string error=null;
        try {
            // The UEVR button starts this executable directly from the game.
            // The replacement cursor can outlive this short-lived repair process.
            using(var self=Process.GetCurrentProcess())
            using(var entry=new ManagementObject("Win32_Process.Handle='"+self.Id+"'"))
            using(var owner=Process.GetProcessById(Convert.ToInt32(entry["ParentProcessId"]))) {
                if(owner.HasExited || owner.StartTime.ToUniversalTime()>self.StartTime.ToUniversalTime())
                    throw new InvalidOperationException("The cursor host has already exited.");
                pid=Restart(owner);
                ready=true;
            }
        } catch(Exception e) { error=e.Message; }
        string dest=Path.Combine(data,"gothic_vr_cursor_repair.json");
        string temp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";
        try {
            Directory.CreateDirectory(data);
            File.WriteAllText(temp,json.Serialize(new {token,ready,pid,error}),new UTF8Encoding(false));
            if(File.Exists(dest)) File.Replace(temp,dest,null); else File.Move(temp,dest);
        } finally { if(File.Exists(temp)) File.Delete(temp); }
        return ready ? 0 : 1;
    }
}
