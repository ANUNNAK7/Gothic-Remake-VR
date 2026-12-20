"""Verify the shipped selector on a disposable Gothic profile, without opening UEVR."""
import os
from pathlib import Path
import subprocess
import tempfile
import xml.etree.ElementTree as ET


VERSION = Path(__file__).resolve().parents[1]
INSTALLER = VERSION.parent / "installer"
SOURCE = INSTALLER / "RuntimeChoice.cs"


def main():
    csc = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    with tempfile.TemporaryDirectory(dir=VERSION) as tmp:
        root = Path(tmp) / "Проверка VR"
        root.mkdir()
        source = root / "version/UEVR"
        source.mkdir(parents=True)
        for name in ("UEVRInjector.exe","UEVRInjector.dll.config","UEVRBackend.dll","LuaVR.dll",
                     "openvr_api.dll","openxr_loader.dll","UEVRPluginNullifier.dll"):
            (source/name).write_bytes(name.encode())
        (source/"revision.txt").write_text("4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d", encoding="ascii")
        probe = root/"Probe.cs"
        probe.write_text("""using System;
class Probe {
    [STAThread] static int Main(string[] a) {
        Console.OutputEncoding = new System.Text.UTF8Encoding(false);
        if (a[0]=="ui") { RuntimeChoiceUI.CheckShipped(a[1], a[2]); return 0; }
        Console.WriteLine(a[0]=="config" ? RuntimeChoice.UserConfig(a[1],a[3]) : RuntimeChoice.Prepare(a[1],a[2],a[3]));
        return 0;
    }
}
""", encoding="utf-8")
        exe = root/"Probe.exe"
        subprocess.run([str(csc),"/nologo","/platform:x64","/codepage:65001","/main:Probe","/out:"+str(exe),
                        "/reference:System.Windows.Forms.dll","/reference:System.Drawing.dll",str(SOURCE),str(probe),
                        str(Path(__file__).with_name("RuntimeChoiceUI.cs"))],check=True)
        selector = VERSION / "tools/GothicVRRuntime.exe"
        if not selector.is_file():
            selector = root / "GothicVRRuntime.exe"
            subprocess.run([str(csc), "/nologo", "/target:winexe", "/platform:x64", "/codepage:65001",
                            "/reference:System.Windows.Forms.dll", "/reference:System.Drawing.dll",
                            "/out:" + str(selector), str(SOURCE)], check=True)
        subprocess.run([str(exe), "ui", str(selector), str(root)], check=True)
        original = source/"UEVRInjector.exe"
        pref = root/"preference.txt"
        def result(command, frontend=original):
            output = subprocess.check_output([str(exe),command,str(frontend),str(pref),str(root/"user")])
            return Path(output.decode("utf-8-sig").strip())
        assert result("prepare")==original and not (root/"user").exists()
        pref.write_text("invalid",encoding="ascii")
        assert result("prepare")==original and not (root/"user").exists()
        pref.write_text("openxr",encoding="ascii")
        managed=result("prepare")
        config=result("config",managed)
        def radios():
            return {s.get("name"):s.findtext("value") for s in ET.parse(config).findall(".//setting")}
        assert radios()=={"OpenXRRadio":"True","OpenVRRadio":"False"}
        assert managed!=original and managed.name==original.name and managed.read_bytes()==original.read_bytes()
        fresh_xml=config.read_bytes()
        config.unlink()
        official_config=result("config")
        official_config.parent.mkdir(parents=True)
        document=ET.fromstring(fresh_xml)
        branch=document.find("./userSettings/UEVR.MainWindowSettings")
        setting=ET.SubElement(branch,"setting",name="NullifyVRPluginsCheckbox",serializeAs="String")
        ET.SubElement(setting,"value").text="False"
        ET.ElementTree(document).write(official_config,encoding="utf-8",xml_declaration=True)
        original_xml=official_config.read_bytes()
        pref.write_text("openvr",encoding="ascii")
        assert result("prepare")==managed
        assert radios()=={"OpenXRRadio":"False","OpenVRRadio":"True","NullifyVRPluginsCheckbox":"False"}
        before=config.stat().st_mtime_ns
        assert result("prepare")==managed and config.stat().st_mtime_ns==before
        pref.write_text("openxr",encoding="ascii")
        assert result("prepare")==managed and radios()["OpenXRRadio"]=="True" and radios()["NullifyVRPluginsCheckbox"]=="False"
        pref.unlink()
        assert result("prepare")==original and original_xml==official_config.read_bytes()
        # Exercise the same .NET 6 parser used by the 01143 frontend. Its reader
        # can skip an adjacent setting if the user.config XML is minified.
        dotnet = Path(os.environ["ProgramFiles"])/"dotnet"
        core = dotnet/"shared/Microsoft.NETCore.App/6.0.36"
        desktop = dotnet/"shared/Microsoft.WindowsDesktop.App/6.0.36"
        if (desktop/"System.Configuration.ConfigurationManager.dll").is_file():
            refs = [core/(n+".dll") for n in ("System.Private.CoreLib","System.Runtime","System.Console",
                    "System.Collections.NonGeneric","System.Private.Xml","System.Xml.ReaderWriter",
                    "System.Runtime.Extensions","System.ComponentModel.TypeConverter","System.Collections","System.ObjectModel")]
            refs.append(desktop/"System.Configuration.ConfigurationManager.dll")
            probe.write_text("""using System.Configuration;
class Reader {
    static int Main(string[] a) {
        var map=new ExeConfigurationFileMap{ExeConfigFilename=a[0],LocalUserConfigFilename=a[1],RoamingUserConfigFilename=a[2]};
        var cfg=ConfigurationManager.OpenMappedExeConfiguration(map,ConfigurationUserLevel.PerUserRoamingAndLocal);
        var section=(ClientSettingsSection)cfg.GetSection("userSettings/UEVR.MainWindowSettings");
        return section.Settings.Get("OpenXRRadio").Value.ValueXml.InnerText=="True" &&
               section.Settings.Get("OpenVRRadio").Value.ValueXml.InnerText=="False" ? 0 : 1;
    }
}
""",encoding="utf-8")
            reader = root/"Reader.dll"
            subprocess.run([str(csc),"/nologo","/noconfig","/nostdlib+","/target:exe","/out:"+str(reader),
                            *("/r:"+str(f) for f in refs),str(probe)],check=True)
            (root/"Reader.runtimeconfig.json").write_text(
                '{"runtimeOptions":{"tfm":"net6.0","framework":{"name":"Microsoft.WindowsDesktop.App","version":"6.0.36"}}}',encoding="ascii")
            empty = root/"empty.config"
            empty.write_text("<configuration/>",encoding="utf-8")
            subprocess.run([str(dotnet/"dotnet.exe"),str(reader),str(empty),str(config),str(root/"unused.config")],check=True)
    print("PASS runtime choice: shipped EN/RU/DE/PL/ES dialogs, label fit, language fallbacks, "
          "three choices, persistence, scoped settings, unchanged source frontend")


if __name__=="__main__":
    main()
