#define MEOW_IMPLEMENTATION
#include "vendor/meow/meow.hh"

using namespace meow;
namespace f = meow::dir_filters;

constexpr String_View editor      = "vex";
constexpr String_View sdl_path    = "vendor/SDL";
constexpr String_View sdlttf_path = "vendor/SDL_ttf";

String_View artifactory = "build";
String_View sdl_include = path::concat(sdl_path, "include");
String_View sdl_ttf_include = path::concat(sdlttf_path, "include");

enum class build_type {
    Debug,
    Release,
    Invalid
};

build_type bt = build_type::Invalid;

build_type to_type(const char *str)
{
    if (!str) return build_type::Debug;
    if (temp::strcmp(str, "debug")   == 0) return build_type::Debug;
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

String_View artifactory_dir(build_type bt)
{
    return path::concat("build", to_str(bt));
}

Command &append_flags(Command &cmd, build_type bt)
{
    cmd.push("-std=c++23");

#ifdef _WIN32
    cmd.push("-DWIN32_LEAN_AND_MEAN");
#endif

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

String_View transform_name(String_View file)
{
    return path::concat(artifactory, file.replace_first(".cc", ".o"));
}

struct Lib_Configs {
    String_View name;
    String_View src_path;
    String_View build_dir;
    String_View library;
};

template<typename... SV>
Proc build_library(build_type bt, Lib_Configs confs, SV... flags)
{
    static_assert((traits::is_string_view<SV>() && ...),
                  "flags need to be String_Views");
    if (fs::exists(confs.library)) return {};

    fs::mkdir(confs.build_dir);

    Command cmake{};
    cmake.push("cmake");
    (cmake.push(flags), ...);
    cmake.push_many("-B", confs.build_dir, confs.src_path);

#ifdef _WIN32
    cmake.push_many("-G", "Ninja");
    cmake.push_many(
        "-DCMAKE_SYSTEM_NAME=Windows",
        "-DCMAKE_C_COMPILER=/ucrt64/bin/x86_64-w64-mingw32-gcc",
        "-DCMAKE_CXX_COMPILER=/ucrt64/bin/x86_64-w64-mingw32-g++"
    );
#endif

    if (bt == build_type::Release)
        cmake.push("-DCMAKE_BUILD_TYPE=Release");
    else if (bt == build_type::Debug)
        cmake.push("-DCMAKE_BUILD_TYPE=Debug");
    else
        cmake.push("-DCMAKE_BUILD_TYPE=RelWithDebInfo");

    Command build{};
    build.push_many("cmake", "--build", ".", "-j");

    utils::non_zero_quit(start_process(cmake).wait(), "failed to build %s", confs.name);
    return start_process(build, .cwd = confs.build_dir);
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

    String_View sdl_build_dir    = path::concat(artifactory_dir(bt), "SDL");
    String_View sdl_lib          = path::concat(sdl_build_dir, "libSDL3.a");
    String_View sdlttf_build_dir = path::concat(artifactory_dir(bt), "SDL_ttf");
    String_View sdlttf_lib       = path::concat(sdlttf_build_dir, "libSDL3_ttf.a");

    Dynamic_Array<Proc> libs;
    libs.push(build_library(bt, {
        .name      = "sdl",
        .src_path  = "vendor/SDL",
        .build_dir = sdl_build_dir,
        .library   = sdl_lib
    }, "-DBUILD_SHARED_LIBS=OFF",
       "-DSDL_BUILD_TESTS=OFF",
       "-DSDL_BUILD_EXAMPLES=OFF",
       "-DSDL_TEST=OFF",
       "-DSDL_EXAMPLES=OFF",
       "-DSDL_INSTALL_DOCS=ON"));

    libs.push(build_library(bt, {
        .name      = "sdlttf",
        .src_path  = "vendor/SDL_ttf",
        .build_dir = sdlttf_build_dir,
        .library   = sdlttf_lib
    }, "-DBUILD_SHARED_LIBS=OFF"));

    for (auto &lib: libs) {
        lib.wait();
    }

    artifactory = artifactory_dir(bt);
    if (!fs::exists(artifactory)) fs::mkdir(artifactory);

    auto executable = path::concat(artifactory, editor);
    if (!fs::exists(artifactory)) fs::mkdir(artifactory);

    Dynamic_Array<Proc> procs;

    auto filter = !f::starts_with("meow") && f::ends_with(".cc");
    for (auto &entry: Directory("src") | filter) {
        String_View file = entry.d_name;
        String_View out_file = transform_name(file);
        auto cmd = Command::from_compiler().push("-c");

        append_flags(cmd, bt)
            .push(temp::sprintf("-I%.*s", SV_ARG(sdl_include)))
            .push(temp::sprintf("-I%.*s", SV_ARG(sdl_ttf_include)))
            .push(path::concat("src", file))
            .push_many("-o", out_file);

        if (needs_rebuild(file, bt)) {
            procs.push(start_process(cmd));
        }
    }

    for (auto &proc: procs)
        utils::non_zero_quit(proc.wait(), "failed to compile");

    bool rebuild = false;
    auto cmd = Command::from_compiler();
    append_flags(cmd, bt).push_many(
#ifndef _WIN32
        "-lm",
        "-ldl",
        "-lpthread",
#endif
        "-lSDL3",
        "-lSDL3_ttf",
        sdl_lib,
        sdlttf_lib
    );

    for (auto &entry: Directory(artifactory) | f::ends_with(".o")) {
        String_View file = entry.d_name;
        cmd.push(path::concat(artifactory, file));
        if (fs::tscmp(path::concat(artifactory, file), executable) > 0)
            rebuild = true;
    }

    cmd.push_many("-o", executable);
    if (!rebuild) return 0;

    utils::non_zero_quit(start_process(cmd).wait(), "failed to link %.*s", SV_ARG(editor));
}
