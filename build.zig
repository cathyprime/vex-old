const std = @import("std");
const sdl_lib_path = ".cmake/sdl/libSDL3.a";

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const sdl_lib = b.path(sdl_lib_path);
    const sdl_step: ?*std.Build.Step = blk: {
        if (b.build_root.handle.access(b.graph.io, sdl_lib_path, .{})) |_| {
            break :blk null;
        } else |_| {}

        const sdl_build = b.addSystemCommand(&.{ "cmake", "--build", ".cmake/sdl", "--parallel" });

        b.build_root.handle.access(b.graph.io, ".cmake/sdl/CMakeCache.txt", .{}) catch {
            const sdl_configure = b.addSystemCommand(&.{
                "cmake", "-S", "vendor/sdl", "-B", ".cmake/sdl",
                "-DCMAKE_C_COMPILER=zig;cc",
                "-DCMAKE_CXX_COMPILER=zig;c++",
                "-DCMAKE_C_COMPILER_ID=Clang",
                "-DCMAKE_CXX_COMPILER_ID=Clang",
                "-DCMAKE_C_COMPILER_WORKS=ON",
                "-DCMAKE_CXX_COMPILER_WORKS=ON",
                "-DCMAKE_BUILD_TYPE=Release",
                "-DSDL_STATIC=ON",
                "-DSDL_SHARED=OFF",
                "-DSDL_TEST_LIBRARY=OFF"
            });
            sdl_build.step.dependOn(&sdl_configure.step);
        };

        break :blk &sdl_build.step;
    };

    const wf = b.addWriteFiles();
    const sdl_h = wf.add("sdl.h",
        \\#define SDL_MAIN_HANDLED 1
        \\#define SDL_MAIN_USE_CALLBACKS 1
        \\#include <SDL3/SDL.h>
        \\#include <SDL3/SDL_main.h>
        \\
    );

    const translate_c = b.addTranslateC(.{
        .root_source_file = sdl_h,
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    translate_c.addIncludePath(b.path("vendor/sdl/include"));

    const strip_tool = b.addExecutable(.{
        .name = "strip_sdl_prefix",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/strip_prefix.zig"),
            .target = b.graph.host,
        }),
    });
    const strip_run = b.addRunArtifact(strip_tool);
    strip_run.addFileArg(translate_c.getOutput());
    const sdl_stripped = strip_run.addOutputFileArg("sdl.zig");
    strip_run.addArg("sdl_c");

    const sdl_mod = b.createModule(.{
        .root_source_file = sdl_stripped,
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{
                .name = "sdl_c",
                .module = translate_c.createModule()
            }
        }
    });

    const exe = b.addExecutable(.{
        .name = "vex",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
            .imports = &.{
                .{ .name = "sdl", .module = sdl_mod }
            },
        }),
    });
    exe.root_module.addObjectFile(sdl_lib);
    exe.root_module.addIncludePath(b.path("vendor/sdl/include"));
    if (sdl_step) |s| exe.step.dependOn(s);

    b.installArtifact(exe);

    const run_step = b.step("run", "Run the app");
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });
    if (sdl_step) |s| exe_tests.step.dependOn(s);

    const run_exe_tests = b.addRunArtifact(exe_tests);
    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_exe_tests.step);
}
