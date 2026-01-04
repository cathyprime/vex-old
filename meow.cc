#define MEOW_IMPLEMENTATION
#include "vendor/meow/meow.hh"

using namespace meow;
namespace f = meow::dir_filters;

constexpr String_View editor_name = "vex";
constexpr String_View sdl_path    = "vendor/SDL";
constexpr String_View sdlttf_path = "vendor/SDL_ttf";
String_View artifactory = "build";

String_View sdl_source_include = path::concat(sdl_path, "include");
String_View sdl_ttf_source_include = path::concat(sdlttf_path, "include");

enum class build_type {
    Debug,
    Release,
    Invalid
};

build_type bt = build_type::Invalid;

Command &append_flags(Command &cmd, build_type bt)
{
    cmd.push("-std=c++23");

    switch (bt) {
        case build_type::Debug:
            cmd.push_many("-Og", "-ggdb", "-Wall", "-Wextra", "-Wshadow", "-DDEBUG");
            break;

        case build_type::Release:
            cmd.push_many("-Oz", "-march=native", "-DNDEBUG");
            break;

        case build_type::Invalid:
        default: mreowssert(false, "unknown build type"); break;
    }

    return cmd;
}

build_type to_type(const char *str)
{
    if (!str) return build_type::Debug;
    if (temp::strcmp(str, "debug") == 0)   return build_type::Debug;
    if (temp::strcmp(str, "release") == 0) return build_type::Release;
    return build_type::Invalid;
}

const char *to_str(build_type bt)
{
    switch (bt) {
        case build_type::Release: return "release";
        case build_type::Debug:   return "debug";
        case build_type::Invalid:
        default: return nullptr;
    }
}

String_View transform_name(String_View file)
{
    return path::concat(artifactory, file.replace_first(".cc", ".o"));
}

String_View artifactory_dir(build_type bt)
{
    return path::concat("build", to_str(bt));
}

String_View sdl_build_dir(build_type bt)
{
    return path::concat(artifactory_dir(bt), "SDL");
}

String_View sdl_lib(build_type bt)
{
    return path::concat(sdl_build_dir(bt), "libSDL3.a");
}

String_View sdlttf_build_dir(build_type bt)
{
    return path::concat(artifactory_dir(bt), "SDL_ttf");
}

String_View sdlttf_lib(build_type bt)
{
    return path::concat(sdlttf_build_dir(bt), "libSDL3_ttf.a");
}

String_View sdl_include = sdl_source_include;
String_View sdl_ttf_include = sdl_ttf_source_include;

Proc build_sdlttf(build_type bt)
{
    auto dir = sdlttf_build_dir(bt);
    auto lib = sdlttf_lib(bt);

    if (fs::exists(lib)) return {};

    fs::mkdir(dir);

    Command cmake{};
    cmake.push_many(
        "cmake",
        "-DBUILD_SHARED_LIBS=OFF",
        "-B", dir,
        sdlttf_path
    );

    if (bt == build_type::Release)
        cmake.push("-DCMAKE_BUILD_TYPE=Release");
    else if (bt == build_type::Debug)
        cmake.push("-DCMAKE_BUILD_TYPE=Debug");
    else
        cmake.push("-DCMAKE_BUILD_TYPE=RelWithDebInfo");

    Command make{};
    make.push_many("make", "-j");

    utils::non_zero_quit(start_process(cmake).wait(), "failed to run cmake for SDL_ttf");
    return start_process(make, .cwd = dir);
}

Proc build_sdl(build_type bt)
{
    auto dir = sdl_build_dir(bt);
    auto lib = sdl_lib(bt);

    if (fs::exists(lib)) return {};

    fs::mkdir(dir);

    Command cmake{};
    cmake.push_many(
        "cmake",
        "-DBUILD_SHARED_LIBS=OFF",
        "-DSDL_BUILD_TESTS=OFF",
        "-DSDL_BUILD_EXAMPLES=OFF",
        "-DSDL_TEST=OFF",
        "-DSDL_EXAMPLES=OFF",
        "-DSDL_INSTALL_DOCS=ON",
        "-B", dir,
        sdl_path
    );

    if (bt == build_type::Release)
        cmake.push("-DCMAKE_BUILD_TYPE=Release");
    else if (bt == build_type::Debug)
        cmake.push("-DCMAKE_BUILD_TYPE=Debug");
    else
        cmake.push("-DCMAKE_BUILD_TYPE=RelWithDebInfo");

    Command make{};
    make.push_many("make", "-j");

    utils::non_zero_quit(start_process(cmake).wait(), "failed to run cmake for SDL");
    return start_process(make, .cwd = dir);
}

bool needs_rebuild(meow::String_View file, build_type bt)
{
    using namespace meow;

    defer_mem_restore(tmp_buffer);

    auto buf = tmp_buffer.make_buf(1 << 10);

    Command cmd = Command::from_compiler();
    append_flags(cmd, bt);
    cmd.push_many("-MM", file);

    Proc proc = start_process(cmd, .buffer = &buf, .silent = true);
    utils::non_zero_quit(proc.wait(), "failed to scan deps for %.*s", SV_ARG(file));

    auto deps_line = String_View { buf.data }.trim();

    String_View o_file = deps_line.chop(':').trim();

    String_View quantified_o = path::concat(artifactory_dir(bt), o_file);

    if (!fs::exists(quantified_o))
        return true;

    while (deps_line.len > 0)
    {
        String_View dep = deps_line.chop(' ').trim();

        if (dep.len == 0) continue;

        if (!fs::exists(dep) || fs::tscmp(dep, quantified_o) > 0) {
            return true;
        }
    }

    return false;
}

int main(int argc, char **argv)
{
    MEOW_REBUILD(argc, argv);

    if (argc == 0) bt = build_type::Debug;
    else {
        (void) shift(argv, argc);
        auto arg = shift(argv, argc);
        auto t = to_type(arg);
        if (t == build_type::Invalid) {
            meow::log(meow::log_level::error, "Invalid build type");
            return 1;
        }
        bt = t;
    }

    Dynamic_Array<Proc> libs;
    libs.push(build_sdl(bt));
    libs.push(build_sdlttf(bt));

    for (auto &lib: libs) {
        lib.wait();
    }

    artifactory = artifactory_dir(bt);
    if (!fs::exists(artifactory)) fs::mkdir(artifactory);

    auto executable = path::concat(artifactory, editor_name);

    if (!fs::exists(artifactory)) fs::mkdir(artifactory);

    Dynamic_Array<Proc> procs;

    auto filter = !f::starts_with("meow") && f::ends_with(".cc");
    for (auto &entry: Directory(".") | filter) {
        String_View file = entry.d_name;
        String_View out_file = transform_name(file);

        auto cmd = Command::from_compiler().push("-c");

        append_flags(cmd, bt)
            .push(String_Builder{}.push("-I").push(sdl_include).to_sv())
            .push(String_Builder{}.push("-I").push(sdl_ttf_include).to_sv())
            .push(file)
            .push_many("-o", out_file);

        if (needs_rebuild(file, bt)) {
            procs.push(start_process(cmd));
        }
    }

    for (auto &proc: procs)
        utils::non_zero_quit(proc.wait(), "failed to compile");

    bool rebuild = false;
    auto cmd = Command::from_compiler();
    append_flags(cmd, bt);
    cmd.push_many(
        "-lm",
        "-ldl",
        "-lpthread",
        "-lSDL3",
        "-lSDL3_ttf",
        sdl_lib(bt),
        sdlttf_lib(bt)
    );

    for (auto &entry: Directory(artifactory) | f::ends_with(".o")) {
        String_View file = entry.d_name;
        cmd.push(path::concat(artifactory, file));
        if (fs::tscmp(path::concat(artifactory, file), executable) > 0)
            rebuild = true;
    }

    cmd.push_many("-o", executable);

    if (!rebuild) return 0;

    utils::non_zero_quit(start_process(cmd).wait(), "failed to link %.*s", SV_ARG(editor_name));
}
