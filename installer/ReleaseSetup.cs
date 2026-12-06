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
    readonly ComboBox languages = new ComboBox {DropDownStyle=ComboBoxStyle.DropDownList};
    readonly Label languageLabel = new Label(), gameLabel = new Label(), assetsLabel = new Label();
    readonly TextBox game = new TextBox();
    readonly TextBox assets = new TextBox();
    readonly Label status = new Label();
    readonly Button install = new Button(), browse = new Button();
    readonly Button chooseAssets = new Button();
    readonly Button chooseRuntime = new Button();
    readonly string scratch = Path.Combine(Path.GetTempPath(), "GothicVR-" + Guid.NewGuid().ToString("N"));
    string version;
    string language = PlayerLanguage.Default(), state = "preparing", summary = "";
    bool busy, installed, ownsScratch;

    public ReleaseSetup() {
        ClientSize = new Size(580, 306);
        AutoScaleMode = AutoScaleMode.Dpi;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        StartPosition = FormStartPosition.CenterScreen;
        MaximizeBox = false;
        languages.Items.AddRange(PlayerLanguage.Names);
        languages.SelectedIndex = Array.IndexOf(PlayerLanguage.Codes, language);
        Put(languageLabel,16,18,115,22); Put(languages,135,14,170,26);
        Put(gameLabel, 16, 55, 548, 20);
        Put(game, 16, 77, 421, 24);
        Put(browse, 444, 75, 120, 27);
        Put(assetsLabel, 16, 115, 548, 34);
        Put(assets, 16, 151, 421, 24);
        Put(chooseAssets, 444, 149, 120, 27);
        Put(status, 16, 192, 548, 60);
        Put(install, 419, 260, 145, 30);
        Put(chooseRuntime,16,260,145,30); chooseRuntime.Visible=false;
        languages.SelectedIndexChanged += delegate { SetLanguage(PlayerLanguage.Codes[languages.SelectedIndex]); };
        SetLanguage(language);
        chooseRuntime.Click += delegate {
            try {
                string path=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                    "GothicVR",version,"GothicVRRuntime.exe");
                Process.Start(new ProcessStartInfo(path){UseShellExecute=false});
            } catch(Exception e) { MessageBox.Show(this,e.Message,Text); }
        };
        AcceptButton = install;
        SetBusy(true);
        Shown += async delegate {
            try {
                game.Text = await Task.Run(() => { Unpack(); return RunCore("detect", null).Trim(); });
                ShowState("ready");
                SetBusy(false);
            } catch (Exception e) { SetBusy(false); install.Enabled = false; status.Text = e.Message; }
        };
        FormClosing += delegate(object sender, FormClosingEventArgs e) { e.Cancel = busy; };
        browse.Click += delegate {
            using (var picker = new FolderBrowserDialog {SelectedPath=game.Text, ShowNewFolderButton=false,
                    Description=Word("pick_game")}) {
                if (picker.ShowDialog(this) == DialogResult.OK) game.Text = picker.SelectedPath;
            }
        };
        chooseAssets.Click += delegate {
            using (var picker = new FolderBrowserDialog {SelectedPath=assets.Text, ShowNewFolderButton=false,
                    Description=Word("pick_assets")}) {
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
                    ShowState("need_folder"); return;
                }
                SetBusy(true);
                ShowState("checking");
                string optional = assets.Text.Trim().Trim('"');
                string args = "install " + Quote(folder) + " --desktop --downloads " + Quote(AppDomain.CurrentDomain.BaseDirectory);
                if (optional.Length > 0) args += " --resources " + Quote(optional);
                await Task.Run(() => RunCore(args, line => {
                    // The last progress line is the verified optional-group count.
                    summary = line;
                    Invoke((Action)(() => status.Text = line));
                }));
                installed = true; install.Text = Word("play"); chooseRuntime.Visible=true;
                ShowState("installed");
            } catch (Exception e) {
                MessageBox.Show(this, e.Message, Text, MessageBoxButtons.OK, MessageBoxIcon.Error);
                ShowState(installed ? "shortcut" : "retry");
            } finally { SetBusy(false); }
        };
    }

    string Word(string key, params object[] args) { return PlayerLanguage.Get(language,key,args); }
    void SetLanguage(string code) {
        language=code;
        Text=Word("title"); languageLabel.Text=Word("language"); gameLabel.Text=Word("game");
        assetsLabel.Text=Word("optional"); browse.Text=chooseAssets.Text=Word("browse");
        install.Text=Word(installed?"play":"install"); chooseRuntime.Text=Word("runtime"); ShowState(state);
    }
    void ShowState(string key) {
        state=key; status.Text=Word(key,summary);
    }

    static string Quote(string s) {
        string path = s.EndsWith("\\", StringComparison.Ordinal) ? s + "." : s;
        return "\"" + path + "\"";
    }
    void Put(Control c, int x, int y, int w, int h) { c.SetBounds(x,y,w,h); Controls.Add(c); }
    void SetBusy(bool value) {
        busy = value; install.Enabled = !value;
        languages.Enabled = !value && !installed;
        assets.Enabled = chooseAssets.Enabled = game.Enabled = browse.Enabled = !value && !installed;
    }
    void Unpack() {
        if (Directory.Exists(scratch)) throw new IOException(Word("temp"));
        Directory.CreateDirectory(scratch); ownsScratch = true;
        string prefix = Path.GetFullPath(scratch) + Path.DirectorySeparatorChar;
        using (var resource = Assembly.GetExecutingAssembly().GetManifestResourceStream("GothicVR.Payload"))
        using (var zip = new ZipArchive(resource, ZipArchiveMode.Read)) {
            foreach (var entry in zip.Entries) {
                string path = Path.GetFullPath(Path.Combine(scratch, entry.FullName));
                if (!path.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException(Word("package"));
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
        info.EnvironmentVariables["GOTHICVR_UI_LANGUAGE"]=language;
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
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        using (var gate = new System.Threading.Mutex(false, @"Local\GothicVRSetupWizard")) {
            bool owner;
            try { owner = gate.WaitOne(0); } catch (System.Threading.AbandonedMutexException) { owner = true; }
            if (!owner) { MessageBox.Show(PlayerLanguage.Get(PlayerLanguage.Default(),"open"), "GothicVR"); return; }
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
