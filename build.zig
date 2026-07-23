const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    @import("tools/clean.zig").addCleanStep(b);

    const ci = b.option(bool, "run-ci", "Forward cmake/native build output instead of the progress display") orelse false;
    if (ci) {
        b.verbose = true;
        b.verbose_cc = true;
    }

    const sdl = @import("sdl.zig").prepare(b, ci);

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
    translate_c.addIncludePath(sdl.include);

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
    exe.root_module.addObjectFile(sdl.lib);
    exe.root_module.addIncludePath(sdl.include);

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

    const run_exe_tests = b.addRunArtifact(exe_tests);
    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_exe_tests.step);
}
