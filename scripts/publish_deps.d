#!/usr/bin/env rdmd
import std.stdio      : writeln, writefln;
import std.process    : execute, spawnProcess, wait, environment;
import std.file       : read, mkdirRecurse, exists;
import std.string     : strip, toLower;
import std.regex      : matchFirst, regex;
import std.digest     : digest, toHexString;
import std.digest.sha : SHA256;
import std.exception  : enforce;

void main(string[] args)
{
    immutable token = args.length >= 2 ? args[1]
                    : environment.get("FORGEJO_TOKEN", "");
    enforce(token.length > 0,
            "Usage: " ~ args[0] ~ " <token>  (or set FORGEJO_TOKEN env var)");

    immutable remoteUrl = gitRemoteUrl();
    string forgejo, owner;
    parseRemote(remoteUrl, forgejo, owner);

    immutable forgejoEnv = environment.get("FORGEJO_URL", "");
    if (forgejoEnv.length > 0) forgejo = forgejoEnv;

    auto raw     = cast(ubyte[]) read("third_party/CMakeLists.txt");
    immutable hash    = toHexString(digest!SHA256(raw)).idup.toLower[0 .. 12];
    immutable ver     = hash ~ "-linux";
    immutable pkgUrl  = forgejo ~ "/api/packages/" ~ owner
                      ~ "/generic/vex-third-party/" ~ ver ~ "/libs.tar.gz";

    immutable latestVer    = "latest-linux";
    immutable latestPkgUrl = forgejo ~ "/api/packages/" ~ owner
                           ~ "/generic/vex-third-party/" ~ latestVer ~ "/libs.tar.gz";
    immutable latestApiUrl = forgejo ~ "/api/v1/packages/" ~ owner
                           ~ "/generic/vex-third-party/" ~ latestVer;

    writefln("==> Remote:  %s", remoteUrl);
    writefln("==> Forgejo: %s", forgejo);
    writefln("==> Owner:   %s", owner);
    writefln("==> Version: %s", ver);

    if (packageExists(pkgUrl, token))
    {
        writeln("==> Already published, nothing to do.");
        writeln("    To force re-upload, delete the package version in Forgejo first.");
        return;
    }

    build();

    foreach (lib; ["build/libSDL3.a", "build/libcimgui_static.a", "build/libsdl3_main.a"])
        enforce(exists(lib), "ERROR: " ~ lib ~ " not found after build");

    run(["tar", "-czf", "/tmp/vex-libs.tar.gz", "-C", "build/",
         "libSDL3.a", "libcimgui_static.a", "libsdl3_main.a"]);

    writefln("==> Uploading to %s ...", pkgUrl);
    upload(pkgUrl, token, "/tmp/vex-libs.tar.gz");

    writefln("==> Updating latest (%s) ...", latestVer);
    deletePackage(latestApiUrl, token);
    upload(latestPkgUrl, token, "/tmp/vex-libs.tar.gz");

    writefln("==> Done. Published as %s and %s", ver, latestVer);
}

void build()
{
    immutable buildDir = "build/third_party";
    mkdirRecurse(buildDir);
    writeln("==> Building third-party libs...");
    run(["cmake", "-S", "third_party", "-B", buildDir, "-DCMAKE_BUILD_TYPE=Release"]);
    run(["cmake", "--build", buildDir, "--config", "Release", "--parallel"]);
    writeln("==> Build done.");
}

bool packageExists(string url, string token)
{
    auto r = execute(["curl", "-sfk", "-o", "/dev/null", "-w", "%{http_code}",
                      "-H", "Authorization: token " ~ token, url]);
    return r.status == 0 && r.output.strip() == "200";
}

void deletePackage(string apiUrl, string token)
{
    auto r = execute(["curl", "-sfk", "-X", "DELETE",
                      "-H", "Authorization: token " ~ token, apiUrl]);
    // 404 is fine, package didn't exist yet
}

void upload(string url, string token, string filepath)
{
    string[] cmd = ["curl", "-sfk", "-X", "PUT",
                    "-H", "Authorization: token " ~ token,
                    "-H", "Content-Type: application/octet-stream",
                    "-T", filepath, url];
    import std.array : join;
    writeln("[CMD] :: curl -sfk -X PUT -H 'Authorization: token ***' -H 'Content-Type: application/octet-stream' -T ", filepath, " ", url);
    auto pid = spawnProcess(cmd);
    enforce(wait(pid) == 0, "curl upload failed");
}

string gitRemoteUrl()
{
    auto r = execute(["git", "remote", "get-url", "origin"]);
    enforce(r.status == 0, "Failed to run git remote get-url origin");
    return r.output.strip();
}

void parseRemote(string url, out string forgejo, out string owner)
{
    auto m = url.matchFirst(regex(`^ssh://[^@]+@([^:/]+)(:\d+)?/([^/]+)`));
    if (m) { forgejo = "https://" ~ m[1] ~ m[2]; owner = m[3]; return; }

    m = url.matchFirst(regex(`^https?://([^/]+)/([^/]+)`));
    if (m) { forgejo = "https://" ~ m[1]; owner = m[2]; return; }

    m = url.matchFirst(regex(`^[^@]+@([^:]+):([^/]+)`));
    if (m) { forgejo = "https://" ~ m[1]; owner = m[2]; return; }

    throw new Exception("Could not parse git remote URL: " ~ url);
}

void run(string[] cmd)
{
    import std.array : join;
    writeln("[CMD] :: ", cmd.join(" "));
    auto pid = spawnProcess(cmd);
    enforce(wait(pid) == 0, "Command failed: " ~ cmd[0]);
}
