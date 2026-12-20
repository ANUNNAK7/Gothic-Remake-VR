using System;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Windows.Forms;

// Inspect the controls and saved selection from the private executable, without displaying a window.
static class RuntimeChoiceUI {
    static Type selector;
    static object Call(string method, params object[] args) {
        return selector.GetMethod(method, BindingFlags.Static | BindingFlags.NonPublic).Invoke(null, args);
    }

    static void Check(bool condition, string message) {
        if (!condition) throw new Exception(message);
    }

    static string Language(string ini, string windows) {
        return (string)Call("DisplayLanguage", ini, CultureInfo.GetCultureInfo(windows));
    }

    public static void CheckShipped(string binary, string root) {
        Application.EnableVisualStyles();
        selector = Assembly.LoadFile(binary).GetType("RuntimeChoice", true);
        string ini = Path.Combine(root, "GameUserSettings.ini");
        string pref = Path.Combine(root, "private", "preference.txt");
        const string section = "[/Script/G1R.GothicGameUserSettings]\r\n";
        Check(Language(ini, "pl-PL") == "pl", "Missing file must use Windows UI language");
        Check(Language(ini, "ja-JP") == "en", "Unsupported Windows UI language");
        File.WriteAllText(ini, section + "m_VoiceOverLanguage=Russian\r\n[Other]\r\nm_DisplayLanguage=English");
        Check(Language(ini, "es-MX") == "es", "Voice and unrelated sections must be ignored");
        File.WriteAllText(ini, section + "m_DisplayLanguage=French");
        Check(Language(ini, "de-DE") == "en", "Explicit unsupported game language");
        File.WriteAllText(ini, section + "m_DisplayLanguage=\"es-MX\"");
        Check(Language(ini, "ru-RU") == "es", "Game locale");
        string[][] cases = {
            new[] { "English", "en", "GothicVR runtime", "Use for Gothic on the next launch", "Use existing UEVR selection", "Save", "Cancel" },
            new[] { "Russian", "ru", "Режим VR для Gothic", "Режим для следующего запуска Gothic", "Использовать выбор UEVR", "Сохранить", "Отмена" },
            new[] { "German", "de", "VR-Laufzeit für Gothic", "VR-Laufzeit für den nächsten Start von Gothic", "UEVR-Einstellung verwenden", "Speichern", "Abbrechen" },
            new[] { "Polish", "pl", "Tryb VR w Gothic", "Tryb VR przy następnym uruchomieniu gry", "Użyj ustawienia UEVR", "Zapisz", "Anuluj" },
            new[] { "Spanish", "es", "Modo de RV de Gothic", "Modo de RV para el próximo inicio de Gothic", "Usar la selección de UEVR", "Guardar", "Cancelar" }
        };
        foreach (var row in cases) {
            File.WriteAllText(ini, section + "m_DisplayLanguage=" + row[0] +
                "\r\nm_VoiceOverLanguage=German\r\n[Other]\r\nm_DisplayLanguage=Polish", Encoding.Unicode);
            string language = Language(ini, "fr-FR");
            Check(language == row[1], "Game language " + row[0]);
            int previous = 0;
            foreach (int wanted in new[] {1, 2, 0}) {
                using (var form = (Form)Call("CreateDialog", language, pref)) {
                    var label = form.Controls.OfType<Label>().Single();
                    var box = form.Controls.OfType<ComboBox>().Single();
                    var ok = (Button)form.AcceptButton;
                    var cancel = (Button)form.CancelButton;
                    Check(form.Text == row[2] && label.Text == row[3] && ok.Text == row[5] && cancel.Text == row[6], "Captions " + language);
                    Check(box.Items.Cast<string>().SequenceEqual(new[] {row[4], "OpenVR (SteamVR)", "OpenXR"}), "Runtime choices " + language);
                    Check(ok.DialogResult == DialogResult.OK && cancel.DialogResult == DialogResult.Cancel, "Dialog actions");
                    Check(box.SelectedIndex == previous, "Restored choice");
                    foreach (Control control in form.Controls)
                        Check(form.ClientRectangle.Contains(control.Bounds), "Clipped control " + control.Text);
                    Check(label.Bottom <= box.Top && box.Bottom <= ok.Top && ok.Right < cancel.Left, "Overlapping controls " + language);
                    Check(label.Width >= label.PreferredWidth && label.Height >= label.PreferredHeight, "Prompt overflow");
                    foreach (string option in box.Items)
                        Check(TextRenderer.MeasureText(option, box.Font).Width + SystemInformation.VerticalScrollBarWidth < box.Width, "Clipped option " + option);
                    foreach (Button button in new[] {ok, cancel})
                        Check(TextRenderer.MeasureText(button.Text, button.Font).Width < button.Width, "Clipped button " + button.Text);
                    box.SelectedIndex = wanted;
                    Call("SaveSelection", form, pref);
                    Check(wanted == 0 ? !File.Exists(pref) : File.ReadAllText(pref) == (wanted == 1 ? "openvr" : "openxr"), "Saved mode");
                    previous = wanted;
                }
            }
        }
    }
}
