using System;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Windows.Forms;
using System.Xml;

// UEVR 01143 reads the two radio buttons through .NET 6 MainWindowSettings.
// The managed choice has its own frontend directory and thus its own user.config.
internal static class RuntimeChoice {
    const string Frontend = "UEVRInjector.exe";
    const string Revision = "4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d";
    static readonly string[] Files = { Frontend, "UEVRInjector.dll.config", "UEVRBackend.dll", "LuaVR.dll",
        "openvr_api.dll", "openxr_loader.dll", "UEVRPluginNullifier.dll", "revision.txt", "LICENSE.txt" };
    static readonly string[] Modes = {"frontend", "openvr", "openxr"};
    internal static string DisplayLanguage(string settingsPath, CultureInfo uiCulture) {
        string value = "";
        try {
            bool inGameSettings = false;
            foreach (string line in File.ReadLines(settingsPath)) {
                string text = line.Trim();
                if (text.StartsWith("[")) {
                    inGameSettings = string.Equals(text, "[/Script/G1R.GothicGameUserSettings]", StringComparison.OrdinalIgnoreCase);
                    continue;
                }
                int equals = text.IndexOf('=');
                if (inGameSettings && equals > 0 && string.Equals(text.Substring(0, equals).Trim(), "m_DisplayLanguage", StringComparison.OrdinalIgnoreCase))
                    value = text.Substring(equals + 1).Trim().Trim('"');
            }
        } catch (IOException) {
            // First launch, or the game is rewriting its settings.
        } catch (UnauthorizedAccessException) { }
        string primary = value.ToLowerInvariant().Split('-', '_')[0];
        if (primary == "" || primary == "default" || primary == "none" || primary == "system")
            primary = uiCulture.TwoLetterISOLanguageName;
        switch (primary) {
            case "ru": case "russian": return "ru";
            case "de": case "german": return "de";
            case "pl": case "polish": return "pl";
            case "es": case "spanish": return "es";
            default: return "en";
        }
    }

    sealed class Captions {
        public readonly string Title, Prompt, Frontend, Save, Cancel;
        Captions(string title, string prompt, string frontend, string save, string cancel) {
            Title = title; Prompt = prompt; Frontend = frontend; Save = save; Cancel = cancel;
        }
        public static Captions For(string language) {
            switch (language) {
                case "ru": return new Captions("Режим VR для Gothic", "Режим для следующего запуска Gothic", "Использовать выбор UEVR", "Сохранить", "Отмена");
                case "de": return new Captions("VR-Laufzeit für Gothic", "VR-Laufzeit für den nächsten Start von Gothic", "UEVR-Einstellung verwenden", "Speichern", "Abbrechen");
                case "pl": return new Captions("Tryb VR w Gothic", "Tryb VR przy następnym uruchomieniu gry", "Użyj ustawienia UEVR", "Zapisz", "Anuluj");
                case "es": return new Captions("Modo de RV de Gothic", "Modo de RV para el próximo inicio de Gothic", "Usar la selección de UEVR", "Guardar", "Cancelar");
                default: return new Captions("GothicVR runtime", "Use for Gothic on the next launch", "Use existing UEVR selection", "Save", "Cancel");
            }
        }
    }
    static string Preference {
        get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                                  @"UnrealVRMod\G1R-Win64-Shipping\data\gothic_vr_runtime.txt"); }
    }

    static string ReadMode(string path) {
        if (!File.Exists(path)) return "frontend";
        string mode = File.ReadAllText(path).Trim();
        return Array.IndexOf(Modes, mode) < 0 ? "frontend" : mode;
    }

    // Matches ClientConfigPaths and IdentityHelper in System.Configuration.ConfigurationManager 6.
    internal static string UserConfig(string frontend, string local) {
        byte[] hash;
        using (var stream = new MemoryStream())
        using (var writer = new BinaryWriter(stream))
        using (var sha = SHA1.Create()) {
            writer.Write(Path.GetFullPath(frontend).ToLowerInvariant().ToUpperInvariant());
            writer.Flush(); stream.Position = 0; hash = sha.ComputeHash(stream);
        }
        const string alphabet = "abcdefghijklmnopqrstuvwxyz012345";
        var suffix = new StringBuilder(32);
        for (int i = 0; i < hash.Length; i += 5) {
            for (int j = 0; j < 5; j++) suffix.Append(alphabet[hash[i+j] & 31]);
            suffix.Append(alphabet[(hash[i] >> 5) | ((hash[i+3] & 96) >> 2)]);
            suffix.Append(alphabet[(hash[i+1] >> 5) | ((hash[i+4] & 96) >> 2)]);
            suffix.Append(alphabet[(hash[i+2] >> 5) | ((hash[i+3] & 128) >> 4) | ((hash[i+4] & 128) >> 3)]);
        }
        return Path.Combine(local, "praydog", "UEVRInjector_Path_" + suffix, "1.0.0.0", "user.config");
    }

    static void AtomicWrite(string path, Action<string> write) {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        string part = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try {
            write(part);
            if (File.Exists(path)) File.Replace(part,path,null);
            else File.Move(part,path);
        } finally { if (File.Exists(part)) File.Delete(part); }
    }

    static string Digest(string path) {
        using (var sha = SHA256.Create())
        using (var stream = File.OpenRead(path)) return Convert.ToBase64String(sha.ComputeHash(stream));
    }

    internal static string Prepare(string source, string preference, string local) {
        string mode = ReadMode(preference);
        if (mode == "frontend") return source;
        string folder = Path.GetDirectoryName(source);
        if (Path.GetFileName(source) != Frontend || File.ReadAllText(Path.Combine(folder,"revision.txt")).Trim() != Revision)
            throw new InvalidDataException("This GothicVR runtime selector requires UEVR nightly 01143.");
        string ownFolder = Path.Combine(Path.GetDirectoryName(folder),"UEVR-GothicVR");
        string own = Path.Combine(ownFolder,Frontend);
        if (string.Equals(own, source, StringComparison.OrdinalIgnoreCase)) throw new IOException("Unexpected frontend directory.");
        foreach (string name in Files) {
            string from = Path.Combine(folder,name), to = Path.Combine(ownFolder,name);
            if (name == "LICENSE.txt" && !File.Exists(from)) continue;
            if (!File.Exists(to) || Digest(from) != Digest(to)) AtomicWrite(to, part => File.Copy(from,part));
        }
        string path = UserConfig(own,local);
        string inherited = UserConfig(source,local);
        var doc = new XmlDocument { XmlResolver=null };
        if (File.Exists(path)) doc.Load(path);
        else if (File.Exists(inherited)) doc.Load(inherited);
        else {
            const string type = ", System.Configuration.ConfigurationManager, Version=6.0.0.0, Culture=neutral, PublicKeyToken=cc7b13ffcd2ddd51";
            doc.LoadXml("<configuration><configSections><sectionGroup name='userSettings' type='System.Configuration.UserSettingsGroup" + type
                + "'><section name='UEVR.MainWindowSettings' type='System.Configuration.ClientSettingsSection" + type
                + "' allowExeDefinition='MachineToLocalUser' requirePermission='false'/></sectionGroup></configSections>"
                + "<userSettings><UEVR.MainWindowSettings/></userSettings></configuration>");
        }
        var settings = doc.SelectSingleNode("/configuration/userSettings/UEVR.MainWindowSettings");
        if (settings == null) throw new InvalidDataException("Unexpected UEVR user.config format.");
        bool changed = !File.Exists(path) || !File.ReadAllText(path).Contains("\n");
        foreach (string key in new[] {"OpenVRRadio","OpenXRRadio"}) {
            var setting = settings.SelectSingleNode("setting[@name='" + key + "']") as XmlElement;
            if (setting == null) {
                setting = doc.CreateElement("setting"); setting.SetAttribute("name",key);
                setting.SetAttribute("serializeAs","String"); settings.AppendChild(setting);
            }
            var value = setting["value"] ?? (XmlElement)setting.AppendChild(doc.CreateElement("value"));
            string wanted = ((key == "OpenVRRadio") == (mode == "openvr")).ToString();
            if (value.InnerText != wanted) { value.InnerText = wanted; changed = true; }
        }
        if (changed) AtomicWrite(path, part => {
            // .NET 6's ClientSettingsSection consumes the separator after every value.
            var format = new XmlWriterSettings { Indent=true, Encoding=new UTF8Encoding(false) };
            using (var writer=XmlWriter.Create(part,format)) doc.Save(writer);
        });
        return own;
    }

    static Form CreateDialog(string language, string preference) {
        var words = Captions.For(language);
        var form = new Form { Text=words.Title, FormBorderStyle=FormBorderStyle.FixedDialog,
            MaximizeBox=false, MinimizeBox=false, StartPosition=FormStartPosition.CenterScreen };
        var label = new Label { Text=words.Prompt, AutoSize=true };
        var modes = new ComboBox { Name="Modes", DropDownStyle=ComboBoxStyle.DropDownList, TabIndex=0 };
        modes.Items.AddRange(new[] { words.Frontend, "OpenVR (SteamVR)", "OpenXR" });
        modes.SelectedIndex = Array.IndexOf(Modes, ReadMode(preference));
        var ok = new Button { Text=words.Save, AutoSize=true, DialogResult=DialogResult.OK, TabIndex=1 };
        var cancel = new Button { Text=words.Cancel, AutoSize=true, DialogResult=DialogResult.Cancel, TabIndex=2 };
        form.Controls.AddRange(new Control[]{label, modes, ok, cancel});
        form.AcceptButton = ok;
        form.CancelButton = cancel;
        int margin = form.Font.Height;
        int width = Math.Max(304, label.PreferredWidth);
        width = Math.Max(width, ok.Width + cancel.Width + margin);
        foreach (string option in modes.Items)
            width = Math.Max(width, TextRenderer.MeasureText(option, modes.Font).Width + SystemInformation.VerticalScrollBarWidth + margin);
        label.Location = new Point(margin, margin);
        modes.SetBounds(margin, label.Bottom + margin / 2, width, modes.PreferredHeight);
        cancel.Location = new Point(modes.Right - cancel.Width, modes.Bottom + margin);
        ok.Location = new Point(cancel.Left - margin / 2 - ok.Width, cancel.Top);
        form.ClientSize = new Size(width + 2 * margin, Math.Max(ok.Bottom, cancel.Bottom) + margin);
        return form;
    }

    static void SaveSelection(Form form, string preference) {
        string selected = Modes[((ComboBox)form.Controls["Modes"]).SelectedIndex];
        if (selected == "frontend") {
            if (File.Exists(preference)) File.Delete(preference);
        } else AtomicWrite(preference, p => File.WriteAllText(p, selected, new UTF8Encoding(false)));
    }

    internal static void ShowSelection(IWin32Window owner, string language) {
        using (var form = CreateDialog(language, Preference)) {
            if (form.ShowDialog(owner) == DialogResult.OK) SaveSelection(form, Preference);
        }
    }

    static int Choose() {
        Application.EnableVisualStyles();
        string ini = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                                  @"G1R\Saved\Config\Windows\GameUserSettings.ini");
        ShowSelection(null, DisplayLanguage(ini, CultureInfo.CurrentUICulture));
        return 0;
    }

    [STAThread] static int Main(string[] args) {
        try {
            if (args.Length==0) return Choose();
            if (args.Length==2 && args[0]=="--prepare") {
                string path = Prepare(Path.GetFullPath(args[1]),Preference,
                                  Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData));
                using (var output = new StreamWriter(Console.OpenStandardOutput(),new UTF8Encoding(false)))
                    output.WriteLine(path);
                return 0;
            }
            return 2;
        } catch (Exception e) {
            if (args.Length==0) MessageBox.Show(e.Message,"GothicVR",MessageBoxButtons.OK,MessageBoxIcon.Error);
            else using (var output = new StreamWriter(Console.OpenStandardError(),new UTF8Encoding(false)))
                output.WriteLine(e.Message);
            return 1;
        }
    }
}
