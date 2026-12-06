using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Text;

internal static class PlayerLanguage {
    internal static readonly string[] Codes = { "en", "ru", "de", "pl", "es" };
    internal static readonly string[] Names = { "English", "Русский", "Deutsch", "Polski", "Español" };
    static readonly Dictionary<string,string[]> Rows = Load();
    static Dictionary<string,string[]> Load() {
        var rows = new Dictionary<string,string[]>();
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("GothicVR.Languages"))
        using (var reader = new StreamReader(stream, Encoding.UTF8)) {
            string line;
            while ((line = reader.ReadLine()) != null) {
                var cells = line.Split('\t');
                if (cells.Length != Codes.Length + 1) throw new InvalidDataException("GothicVR.Languages");
                rows.Add(cells[0], cells);
            }
        }
        return rows;
    }
    internal static string Default() {
        string ini = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                                  @"G1R\Saved\Config\Windows\GameUserSettings.ini");
        return RuntimeChoice.DisplayLanguage(ini, CultureInfo.CurrentUICulture);
    }
    internal static string Get(string code, string key, params object[] args) {
        int index = Math.Max(0, Array.IndexOf(Codes, code));
        return string.Format(CultureInfo.GetCultureInfo(Codes[index]), Rows[key][index+1], args);
    }
}
