#define MEOW_IMPLEMENTATION
#include "vendor/meow/meow.hh"

using namespace meow;

namespace f = meow::dir_filters;

constexpr String_View artifactory = "build";
constexpr String_View editor_name = "editor";
constexpr String_View standard    = "-std=c++23";

enum class build_type {
    Debug,
    Release
};

Command &append_flags(Command &cmd, build_type bt)
{
    cmd.push(standard);

    switch (bt) {
        case build_type::Debug:
            cmd.push_many("-Og", "-ggdb", "-Wall", "-Wextra", "-Wshadow", "-DDEBUG");
            break;

        case build_type::Release:
            cmd.push_many("-s", "-Oz", "-strip", "-march=native", "-DNDEBUG");
            break;

        default: mreowssert(false, "unknown build type"); break;
    }

    return cmd;
}

String_View transform_name(String_View file)
{
    return path::concat(artifactory, file.replace_first(".cc", ".o"));
}

int main(int argc, char **argv)
{
    MEOW_REBUILD(argc, argv);

    build_type bt = build_type::Debug;

    auto executable = path::concat(artifactory, editor_name);

    if (!fs::exists(artifactory))
        fs::mkdir(artifactory);

    if (!fs::exists(editor_name))
        fs::symlink(executable, editor_name);

    Dynamic_Array<Proc> procs;

    auto filter = !f::starts_with("meow") && f::ends_with(".cc");
    for (auto &entry: Directory(".") | filter) {
        String_View file = entry.d_name;
        String_View out_file = transform_name(file);

        auto cmd = Command::from_compiler()
            .push("-c");

        append_flags(cmd, bt)
            .push(file)
            .push_many("-o", out_file);

        if (fs::tscmp(file, out_file) > 0) {
            procs.push(start_process(cmd));
        }
    }

    for (auto &proc: procs)
        utils::non_zero_quit(proc.wait(), "failed to compile");

    bool rebuild = false;
    auto cmd = Command::from_compiler();
    append_flags(cmd, bt);

    for (auto &entry: Directory(artifactory) | f::ends_with(".o")) {
        String_View file = entry.d_name;

        cmd.push(file);
        if (fs::tscmp(path::concat(artifactory, file), executable) > 0) rebuild = true;
    }

    cmd.push_many("-o", editor_name);

    int status = start_process(cmd, .cwd = artifactory).wait();
    utils::non_zero_quit(status, "failed to compile %.*s", SV_ARG(editor_name));
}
