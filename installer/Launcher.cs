using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

class Launcher {
    static bool Installed(string root) {
        return File.Exists(Path.Combine(root, "installation.json")) &&
               File.Exists(Path.Combine(root, "play.pyc")) &&
               File.Exists(Path.Combine(root, @"python\pythonw.exe"));
    }

    static ProcessStartInfo Resolve(string here, string local) {
        string version = Assembly.GetExecutingAssembly().GetName().Version.ToString(3);
        string installed = Path.Combine(local, "GothicVR", version);
        string root = Installed(here) ? here : installed;
        if (Installed(root)) {
            return new ProcessStartInfo(Path.Combine(root, @"python\pythonw.exe"),
                "-B \"" + Path.Combine(root, "play.pyc") + "\"") {WorkingDirectory=root, UseShellExecute=false};
        }
        string setup = Path.Combine(here, "Setup.exe");
        if (File.Exists(setup))
            return new ProcessStartInfo(setup) {WorkingDirectory=here, UseShellExecute=false};
        throw new FileNotFoundException("Run Setup.exe from the extracted GothicVR archive first.");
    }

    [STAThread] static void Main() {
        try {
            Process.Start(Resolve(AppDomain.CurrentDomain.BaseDirectory,
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData)));
        } catch(Exception e) {MessageBox.Show(e.Message,"GothicVR");}
    }
}
