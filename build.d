import std.file    : exists;
import std.process : spawnProcess, wait;
import std.stdio   : writeln;

void main()
{
    checkDeps();
    buildThirdParty();
}

void buildThirdParty()
{
    import std.file : mkdirRecurse;

    version (Windows)
    {
        immutable sdlLib    = "SDL3-static.lib";
        immutable cimguiLib = "cimgui_static.lib";
        immutable mainLib   = "sdl3_main.lib";
    }
    else
    {
        immutable sdlLib    = "libSDL3.a";
        immutable cimguiLib = "libcimgui_static.a";
        immutable mainLib   = "libsdl3_main.a";
    }

    immutable buildDir = "build/third_party";

    if (exists("build/" ~ sdlLib) && exists("build/" ~ cimguiLib) && exists("build/" ~ mainLib)) return;

    writeln("[build] third_party");
    mkdirRecurse(buildDir);

    run(["cmake",
         "-S", "third_party",
         "-B", buildDir,
         "-DCMAKE_BUILD_TYPE=Release"]);

    run(["cmake",
         "--build", buildDir,
         "--config", "Release"]);

    writeln("[build] third_party done");
}

void checkDeps()
{
    import std.process : execute;
    import core.stdc.stdlib : exit;

    auto r = execute(["pkg-config", "--exists", "sdl3"]);
    if (r.status != 0)
    {
        writeln("error: SDL3 not found. Install it first");
        exit(1);
    }
}

void run(string[] cmd)
{
    import std.array : join;
    writeln("[CMD] :: ", cmd.join(" "));
    auto pid = spawnProcess(cmd);
    import std.exception : enforce;
    enforce(wait(pid) == 0, "Command failed: " ~ cmd[0]);
}
