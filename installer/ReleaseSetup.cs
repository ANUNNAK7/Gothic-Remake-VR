using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

sealed class ReleaseSetup : Form {
    readonly TextBox game = new TextBox();
    readonly TextBox assets = new TextBox();
    readonly Label status = new Label();
    readonly Button install = new Button(), browse = new Button();
    readonly Button chooseAssets = new Button();
    readonly string scratch = Path.Combine(Path.GetTempPath(), "GothicVR-" + Guid.NewGuid().ToString("N"));
    string version;
    bool busy, installed, ownsScratch;

    public ReleaseSetup() {
        Text = "Gothic Remake VR Setup";
        ClientSize = new Size(490, 235);
        AutoScaleMode = AutoScaleMode.Dpi;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        StartPosition = FormStartPosition.CenterScreen;
        MaximizeBox = false;
        Put(new Label {Text="Gothic 1 Remake folder"}, 16, 15, 445, 20);
        Put(game, 16, 40, 363, 24);
        browse.Text = "Browse…"; Put(browse, 388, 38, 85, 26);
        Put(new Label {Text="Optional assets folder (prepared files or another local Gothic install)"}, 16, 76, 458, 20);
        Put(assets, 16, 99, 363, 24);
        chooseAssets.Text = "Browse…"; Put(chooseAssets, 388, 97, 85, 26);
        status.Text = "Preparing setup…"; Put(status, 16, 136, 458, 49);
        install.Text = "Install"; Put(install, 358, 190, 115, 29);
        AcceptButton = install;
        SetBusy(true);
        Shown += async delegate {
            try {
                game.Text = await Task.Run(() => { Unpack(); return RunCore("detect", null).Trim(); });
                status.Text = "Close Gothic, then click Install. Setup obtains UEVR from the official praydog release.";
                SetBusy(false);
            } catch (Exception e) { SetBusy(false); install.Enabled = false; status.Text = e.Message; }
        };
        FormClosing += delegate(object sender, FormClosingEventArgs e) { e.Cancel = busy; };
        browse.Click += delegate {
            using (var picker = new FolderBrowserDialog {SelectedPath=game.Text, ShowNewFolderButton=false,
                    Description="Select the folder containing Gothic 1 Remake"}) {
                if (picker.ShowDialog(this) == DialogResult.OK) game.Text = picker.SelectedPath;
            }
        };
        chooseAssets.Click += delegate {
            using (var picker = new FolderBrowserDialog {SelectedPath=assets.Text, ShowNewFolderButton=false,
                    Description="Select prepared assets or your other Gothic 1 Remake folder"}) {
                if (picker.ShowDialog(this) == DialogResult.OK) assets.Text = picker.SelectedPath;
            }
        };
        install.Click += async delegate {
            try {
                if (installed) {
                    string link = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),
                                               "GothicVR " + version + ".lnk");
                    Process.Start(new ProcessStartInfo(link) {UseShellExecute=true}); Close(); return;
                }
                string folder = game.Text.Trim().Trim('"');
                if (!File.Exists(Path.Combine(folder, @"G1R\Binaries\Win64\G1R-Win64-Shipping.exe"))) {
                    status.Text = "Choose the game folder using Browse."; return;
                }
                SetBusy(true);
                status.Text = "Checking your game…";
                string optional = assets.Text.Trim().Trim('"');
                string args = "install " + Quote(folder) + " --desktop --downloads " + Quote(AppDomain.CurrentDomain.BaseDirectory);
                if (optional.Length > 0) args += " --resources " + Quote(optional);
                string summary = "";
                await Task.Run(() => RunCore(args, line => {
                    if (line.StartsWith("Optional asset groups complete:")) summary = line;
                    BeginInvoke((Action)(() => status.Text = line));
                }));
                installed = true; install.Text = "Play in VR";
                status.Text = "Installed. " + summary + " Connect your headset and choose Play in VR.";
            } catch (Exception e) {
                MessageBox.Show(this, e.Message, Text, MessageBoxButtons.OK, MessageBoxIcon.Error);
                status.Text = installed ? "Use the GothicVR shortcut to play." : "Check the message and retry.";
            } finally { SetBusy(false); }
        };
    }

    static string Quote(string s) {
        string path = s.EndsWith("\\", StringComparison.Ordinal) ? s + "." : s;
        return "\"" + path + "\"";
    }
    void Put(Control c, int x, int y, int w, int h) { c.SetBounds(x,y,w,h); Controls.Add(c); }
    void SetBusy(bool value) {
        busy = value; install.Enabled = !value;
        assets.Enabled = chooseAssets.Enabled = game.Enabled = browse.Enabled = !value && !installed;
    }
    void Unpack() {
        if (Directory.Exists(scratch)) throw new IOException("Setup could not create a temporary folder.");
        Directory.CreateDirectory(scratch); ownsScratch = true;
        string prefix = Path.GetFullPath(scratch) + Path.DirectorySeparatorChar;
        using (var resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("GothicVR.Payload"))
        using (var zip = new ZipArchive(resource, ZipArchiveMode.Read)) {
            foreach (var entry in zip.Entries) {
                string path = Path.GetFullPath(Path.Combine(scratch, entry.FullName));
                if (!path.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException("Invalid package.");
                Directory.CreateDirectory(Path.GetDirectoryName(path));
                using (var input = entry.Open())
                using (var output = new FileStream(path, FileMode.CreateNew, FileAccess.Write)) input.CopyTo(output);
            }
        }
        version = File.ReadAllText(Path.Combine(scratch,"release.txt")).Trim();
    }
    string RunCore(string args, Action<string> report) {
        var info = new ProcessStartInfo(Path.Combine(scratch, @"python\python.exe"),
            "-B " + Quote(Path.Combine(scratch, "setup_core.pyc")) + " " + args) {
            WorkingDirectory=scratch, UseShellExecute=false, CreateNoWindow=true, RedirectStandardOutput=true,
            RedirectStandardError=true, StandardOutputEncoding=Encoding.UTF8, StandardErrorEncoding=Encoding.UTF8
        };
        using (var process = Process.Start(info)) {
            var errors = process.StandardError.ReadToEndAsync();
            var lines = new StringBuilder();
            string line;
            while ((line = process.StandardOutput.ReadLine()) != null) {
                if (report == null) lines.AppendLine(line); else report(line);
            }
            process.WaitForExit();
            if (process.ExitCode != 0) throw new IOException(errors.Result.Trim());
            return lines.ToString();
        }
    }
    [STAThread] static void Main() {
        var english = System.Globalization.CultureInfo.GetCultureInfo("en-US");
        System.Globalization.CultureInfo.DefaultThreadCurrentUICulture = english;
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        using (var gate = new System.Threading.Mutex(false, @"Local\GothicVRSetupWizard")) {
            bool owner;
            try { owner = gate.WaitOne(0); } catch (System.Threading.AbandonedMutexException) { owner = true; }
            if (!owner) { MessageBox.Show("Setup is already open.", "GothicVR"); return; }
            try {
                using (var form = new ReleaseSetup()) {
                    try { Application.Run(form); }
                    finally { if (form.ownsScratch) {
                        try { Directory.Delete(form.scratch, true); } catch (IOException) {} catch (UnauthorizedAccessException) {}
                    }}
                }
            } finally { gate.ReleaseMutex(); }
        }
    }
}
