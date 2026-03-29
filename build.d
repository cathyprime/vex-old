import std.file    : exists, remove;
import std.process : spawnProcess, wait;
import std.stdio   : writeln;

struct Dep {
    string url;
    string dest;
    string pin;
}

immutable Dep[] deps = [
    Dep(
        url:  "https://github.com/cimgui/cimgui",
        dest: "vendor/cimgui",
        pin:  "1.92.6",
    ),
];

void main()
{
    checkDeps();

    foreach (dep; deps)
        fetch(dep);

    buildSdlMain();
    buildCimgui();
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

void fetch(Dep dep)
{
    if (exists(dep.dest)) return;
    writeln("[fetch] ", dep.dest, " @ ", dep.pin);
    run(["git", "clone", "--depth=1", "--shallow-submodules",
         "--recurse-submodules", "--branch", dep.pin, dep.url, dep.dest]);
}

void buildSdlMain()
{
    import std.file : mkdirRecurse;
    immutable obj = "build/sdl3_main.o";
    if (exists(obj)) return;
    mkdirRecurse("build");
    writeln("[build] sdl3_main");
    run(["gcc", "-c", "source/sdl3_main.c", "-o", obj]);
    writeln("[build] sdl3_main done -> ", obj);
}

void buildCimgui()
{
    version (Windows)
        immutable lib = "build/cimgui.lib";
    else
        immutable lib = "build/cimgui.a";

    if (exists(lib)) return;
    writeln("[build] cimgui");

    immutable string[] sources = [
        "vendor/cimgui/cimgui.cpp",
        "vendor/cimgui/imgui/imgui.cpp",
        "vendor/cimgui/imgui/imgui_draw.cpp",
        "vendor/cimgui/imgui/imgui_tables.cpp",
        "vendor/cimgui/imgui/imgui_widgets.cpp",
        "vendor/cimgui/imgui/backends/imgui_impl_sdl3.cpp",
        "vendor/cimgui/imgui/backends/imgui_impl_opengl3.cpp",
    ];

    string[] objs;
    foreach (src; sources)
    {
        version (Windows)
        {
            auto obj = src ~ ".obj";
            run(["cl.exe", "/c", "/std:c++17", "/O2",
                 "/DCIMGUI_USE_SDL3", "/DCIMGUI_USE_OPENGL3",
                 "/I", "vendor/cimgui",
                 "/I", "vendor/cimgui/imgui",
                 "/I", "vendor/cimgui/imgui/backends",
                 src, "/Fo:" ~ obj]);
        }
        else
        {
            auto obj = src ~ ".o";
            run(["c++", "-c", "-std=c++17", "-O2",
                 "-DCIMGUI_USE_SDL3", "-DCIMGUI_USE_OPENGL3",
                 "-I", "vendor/cimgui",
                 "-I", "vendor/cimgui/imgui",
                 "-I", "vendor/cimgui/imgui/backends",
                 src, "-o", obj]);
        }
        objs ~= obj;
    }

    version (Windows)
        run(["lib.exe", "/OUT:" ~ lib] ~ objs);
    else
        run(["ar", "rcs", lib] ~ objs);

    foreach (obj; objs) remove(obj);
    writeln("[build] cimgui done -> ", lib);
}

void run(string[] cmd)
{
    import std.array : join;
    writeln("  $ ", cmd.join(" "));
    auto pid = spawnProcess(cmd);
    import std.exception : enforce;
    enforce(wait(pid) == 0, "Command failed: " ~ cmd[0]);
}
