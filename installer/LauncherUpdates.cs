using System;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Runtime.Serialization;
using System.Runtime.Serialization.Json;
using System.Threading.Tasks;

// Only fetch metadata. Browser destinations are always constructed locally.
internal static class LauncherUpdates {
    const string Project = "ANUNNAK7/Gothic-Remake-VR";
    internal const string Repository = "https://github.com/" + Project;
    internal const string Discord = "https://discord.gg/gy4ZkfgCB";
    const string Endpoint = "https://api.github.com/repos/" + Project + "/releases/latest";

    [DataContract]
    sealed class Release {
        [DataMember(Name="tag_name", IsRequired=true)] public string Tag { get; set; }
        [DataMember(Name="draft", IsRequired=true)] public bool Draft { get; set; }
        [DataMember(Name="prerelease", IsRequired=true)] public bool Preview { get; set; }
        [DataMember(Name="html_url", IsRequired=true)] public string Page { get; set; }
    }

    internal static string Page(Version version) {
        return Repository + "/releases/tag/v" + version.ToString(3);
    }

    // Public numbering restarted at 0.3.4. Only reserve earlier player releases,
    // not every three-digit patch number in future releases.
    static bool Legacy(Version version) {
        if (version.Major != 0 || version.Minor != 3) return false;
        switch (version.Build) {
            case 311: case 316: case 330: case 359: case 374: return true;
            default: return false;
        }
    }

    internal static int Compare(Version candidate, Version installed) {
        bool oldCandidate = Legacy(candidate);
        if (oldCandidate != Legacy(installed)) return oldCandidate ? -1 : 1;
        return candidate.CompareTo(installed);
    }

    static Version Parse(byte[] data) {
        using (var stream = new MemoryStream(data)) {
            var release = (Release)new DataContractJsonSerializer(typeof(Release)).ReadObject(stream);
            Version version;
            if (release == null || release.Draft || release.Preview ||
                string.IsNullOrEmpty(release.Tag) || release.Tag[0] != 'v' ||
                !Version.TryParse(release.Tag.Substring(1), out version) ||
                version.Build < 0 || version.Revision >= 0 ||
                release.Tag != "v" + version.ToString(3) || release.Page != Page(version))
                throw new InvalidDataException();
            return version;
        }
    }

    internal static Task<Version> Latest() {
        // Old .NET Framework defaults can predate TLS 1.2. Preserve OS defaults on newer hosts.
        if (ServicePointManager.SecurityProtocol != 0)
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        return Fetch(new HttpClientHandler { AllowAutoRedirect=false, UseCookies=false });
    }

    internal static async Task<Version> Fetch(HttpMessageHandler handler) {
        using (var client = new HttpClient(handler)) {
            client.Timeout = TimeSpan.FromSeconds(10);
            client.MaxResponseContentBufferSize = 256 * 1024;
            client.DefaultRequestHeaders.UserAgent.ParseAdd("GothicVR-Launcher");
            client.DefaultRequestHeaders.Accept.ParseAdd("application/vnd.github+json");
            using (var response = await client.GetAsync(Endpoint).ConfigureAwait(false)) {
                response.EnsureSuccessStatusCode();
                return Parse(await response.Content.ReadAsByteArrayAsync().ConfigureAwait(false));
            }
        }
    }
}
