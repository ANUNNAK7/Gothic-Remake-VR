using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net.Http;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Windows.Forms;

sealed class Launcher : Form {
    static readonly Version Current = new Version(Assembly.GetExecutingAssembly().GetName().Version.ToString(3));
    readonly Color gold = Color.FromArgb(239, 197, 125);
    readonly Color surface = Color.FromArgb(41, 47, 53);
    readonly Color line = Color.FromArgb(92, 96, 95);
    readonly string language;
    readonly Action<ProcessStartInfo> start;
    readonly Func<Task<Version>> latest;
    readonly LinkLabel status = new LinkLabel();
    readonly Button check;

    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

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
        throw new FileNotFoundException(PlayerLanguage.Get(PlayerLanguage.Default(),"launcher"));
    }

    string Word(string key, params object[] args) {
        return PlayerLanguage.Get(language, key, args);
    }

    Button MakeButton(string key, int index, bool primary = false) {
        var button = new Button { Name=key, Text=Word(key), TabIndex=index, Dock=DockStyle.Fill,
            FlatStyle=FlatStyle.Flat, BackColor=primary ? gold : surface,
            ForeColor=primary ? BackColor : ForeColor, Margin=Padding.Empty };
        button.FlatAppearance.BorderColor = primary ? gold : line;
        if (primary) button.Font = new Font(Font, FontStyle.Bold);
        return button;
    }

    void Open(string url) {
        try { start(new ProcessStartInfo(url) { UseShellExecute=true }); }
        catch (Exception) { MessageBox.Show(this, Word("browser_error", url), Text); }
    }

    LinkLabel ProjectLink(string name, string url, int index) {
        var link = new LinkLabel { Name=name, Text=name, LinkColor=gold, ActiveLinkColor=Color.White,
            TabIndex=index, Dock=DockStyle.Fill, TextAlign=ContentAlignment.MiddleCenter,
            AccessibleDescription=url, Margin=Padding.Empty };
        link.LinkClicked += delegate { Open(url); };
        return link;
    }

    void ShowState(string key, Version version = null) {
        status.Text = Word(key, version);
        status.Links.Clear();
        if (key == "update_available" && LauncherUpdates.Compare(version, Current) > 0)
            status.Links.Add(0, status.Text.Length, LauncherUpdates.Page(version));
        status.TabStop = status.Links.Count > 0;
        status.AccessibleName = status.Text;
    }

    async void CheckUpdates(object sender, EventArgs e) {
        check.Enabled = false;
        ShowState("update_busy");
        try {
            var version = await latest();
            int order = LauncherUpdates.Compare(version, Current);
            if (!IsDisposed) ShowState(order > 0 ? "update_available" :
                                      order == 0 ? "update_current" : "update_older", version);
        } catch (Exception error) {
            if (!IsDisposed)
                ShowState(error is HttpRequestException || error is OperationCanceledException
                          ? "update_offline" : "update_invalid");
        } finally {
            if (!IsDisposed) check.Enabled = true;
        }
    }

    internal Launcher(string language, ProcessStartInfo play, Action<ProcessStartInfo> start,
                      Func<Task<Version>> latest, float points) {
        this.language = language;
        this.start = start;
        this.latest = latest;
        Text = "Gothic Remake VR";
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        ShowIcon = false;
        AutoScaleMode = AutoScaleMode.None;
        Font = new Font("Segoe UI", points);
        ForeColor = Color.FromArgb(242, 240, 233);
        BackColor = Color.FromArgb(24, 28, 32);
        // All lengths scale with the actual UI font at the system DPI.
        int unit = Font.Height;
        var panel = new TableLayoutPanel { Dock=DockStyle.Fill, Padding=new Padding(unit),
            ColumnCount=2, RowCount=7, Margin=Padding.Empty };
        panel.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
        panel.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
        int height = 2 * unit;
        foreach (int row in new[] {2*unit, unit, 3*unit, unit*5/2, 3*unit, 1, 2*unit}) {
            panel.RowStyles.Add(new RowStyle(SizeType.Absolute, row));
            height += row;
        }
        ClientSize = new Size(26 * unit, height);
        Controls.Add(panel);
        var title = new Label { Text=Text, Dock=DockStyle.Fill, TextAlign=ContentAlignment.MiddleLeft,
            Font=new Font("Cambria", points*1.65f, FontStyle.Bold), Margin=Padding.Empty };
        var version = new Label { Text="v" + Current, AutoSize=true, Anchor=AnchorStyles.Right,
            ForeColor=gold, Margin=Padding.Empty, MinimumSize=new Size(unit * 4, unit),
            TextAlign=ContentAlignment.MiddleRight };
        var header = new TableLayoutPanel { Dock=DockStyle.Fill, ColumnCount=2, Margin=Padding.Empty };
        header.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        header.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        header.Controls.Add(title, 0, 0);
        header.Controls.Add(version, 1, 0);
        panel.Controls.Add(header, 0, 0);
        panel.SetColumnSpan(header, 2);
        var launch = MakeButton("play", 0, true);
        launch.Margin = new Padding(0, 0, unit/3, unit/2);
        launch.Click += delegate {
            try { start(play); Close(); }
            catch (Exception error) { MessageBox.Show(this, error.Message, Text); }
        };
        var runtime = MakeButton("runtime", 1);
        runtime.Margin = new Padding(unit/3, 0, 0, unit/2);
        runtime.Click += delegate {
            try { RuntimeChoice.ShowSelection(this, language); }
            catch (Exception error) { MessageBox.Show(this, error.Message, Text); }
        };
        panel.Controls.Add(launch, 0, 2);
        panel.Controls.Add(runtime, 1, 2);
        check = MakeButton("update_check", 2);
        check.Click += CheckUpdates;
        panel.Controls.Add(check, 0, 3);
        panel.SetColumnSpan(check, 2);
        status.Name = "status";
        status.TabIndex = 3;
        status.Dock = DockStyle.Fill;
        status.TextAlign = ContentAlignment.MiddleCenter;
        status.ForeColor = Color.FromArgb(203, 207, 212);
        status.LinkColor = gold;
        status.ActiveLinkColor = Color.White;
        status.LinkClicked += (sender, e) => Open((string)e.Link.LinkData);
        ShowState("update_idle");
        panel.Controls.Add(status, 0, 4);
        panel.SetColumnSpan(status, 2);
        var divider = new Panel { Dock=DockStyle.Fill, Margin=Padding.Empty, BackColor=line };
        panel.Controls.Add(divider, 0, 5);
        panel.SetColumnSpan(divider, 2);
        panel.Controls.Add(ProjectLink("GitHub", LauncherUpdates.Repository, 4), 0, 6);
        panel.Controls.Add(ProjectLink("Discord", LauncherUpdates.Discord, 5), 1, 6);
        AcceptButton = launch;
        Shown += delegate { launch.Select(); };
    }

    protected override bool ProcessDialogKey(Keys keyData) {
        if (keyData != Keys.Escape) return base.ProcessDialogKey(keyData);
        Close();
        return true;
    }

    internal static void Run(Func<ProcessStartInfo> resolve) {
        try {
            SetProcessDPIAware();
            Application.EnableVisualStyles();
            var target = resolve();
            if (Path.GetFileName(target.FileName).Equals("Setup.exe", StringComparison.OrdinalIgnoreCase)) {
                Process.Start(target);
                return;
            }
            using (var form = new Launcher(PlayerLanguage.Default(), target, info => Process.Start(info),
                                           LauncherUpdates.Latest, 11f)) Application.Run(form);
        } catch(Exception e) {MessageBox.Show(e.Message,"GothicVR");}
    }

    [STAThread] static void Main() {
        Run(() => Resolve(AppDomain.CurrentDomain.BaseDirectory,
                          Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData)));
    }
}
