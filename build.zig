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

    const sdl_dep = b.dependency("sdl", .{
        .target = target,
        .optimize = .ReleaseFast,
    });
    const sdl_include = b.path("vendor/sdl/include");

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
        .optimize = .ReleaseFast,
        .link_libc = true,
    });
    translate_c.addIncludePath(sdl_include);

    const strip_tool = b.addExecutable(.{
        .name = "strip_sdl_prefix",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/strip_prefix.zig"),
            .target = b.graph.host,
        }),
    });
    const strip_run = b.addRunArtifact(strip_tool);
    strip_run.addFileArg(translate_c.getOutput());
    strip_run.addArg("--output");
    const sdl_stripped = strip_run.addOutputFileArg("sdl.zig");
    strip_run.addArg("--import-name=sdl_c");
    strip_run.addArg("--prefix=SDL_");

    const sdl_mod = b.createModule(.{
        .root_source_file = sdl_stripped,
        .target = target,
        .optimize = .ReleaseFast,
        .imports = &.{
            .{
                .name = "sdl_c",
                .module = translate_c.createModule()
            }
        }
    });

    const freetype_dep = b.dependency("freetype", .{
        .target = target,
        .optimize = .ReleaseFast,
        .@"enable-libpng" = true,
    });
    const harfbuzz_dep = b.dependency("harfbuzz", .{
        .target = target,
        .optimize = .ReleaseFast,
    });

    const exe = b.addExecutable(.{
        .name = "vex",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
            .strip = optimize != .Debug,
            .imports = &.{
                .{ .name = "sdl", .module = sdl_mod },
                .{ .name = "freetype", .module = freetype_dep.module("freetype") },
                .{ .name = "harfbuzz", .module = harfbuzz_dep.module("harfbuzz") },
            },
        }),
    });
    exe.root_module.linkLibrary(sdl_dep.artifact("SDL3"));
    if (target.result.os.tag == .windows) {
        const sdl_system_libs = [_][]const u8{
            "kernel32", "user32",   "gdi32",    "winmm",
            "imm32",    "ole32",    "oleaut32", "version",
            "uuid",     "advapi32", "setupapi", "shell32",
            "dinput8",
        };
        for (sdl_system_libs) |lib| exe.root_module.linkSystemLibrary(lib, .{});
    }
    exe.root_module.linkLibrary(freetype_dep.artifact("freetype"));
    exe.root_module.linkLibrary(harfbuzz_dep.artifact("harfbuzz"));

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

    const vendor_tool = b.addExecutable(.{
        .name = "vendor_dep",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/vendor_dep.zig"),
            .target = b.graph.host,
        }),
    });

    const sdl_deps_step = b.step(
        "sdl-deps",
        "Re-vendor all SDL dependencies from tools/sdl_deps.zon",
    );
    const vendor_run = b.addRunArtifact(vendor_tool);
    vendor_run.setCwd(b.path("."));
    vendor_run.has_side_effects = true;
    sdl_deps_step.dependOn(&vendor_run.step);
}
