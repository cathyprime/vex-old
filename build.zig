const std = @import("std");
const utils = @import("tools/build_utils.zig");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const font_options = @import("tools/font.zig").addFontOptions(b);

    @import("tools/clean.zig").addCleanStep(b);
    @import("tools/vendor.zig").addVendorTool(b);

    const ci = b.option(bool, "run-ci", "Forward cmake/native build output instead of the progress display") orelse false;
    if (ci) {
        b.verbose = true;
        b.verbose_cc = true;
    }

    const strip_tool = b.addExecutable(.{
        .name = "strip_sdl_prefix",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/strip_prefix.zig"),
            .target = b.graph.host,
        }),
    });

    const sdl_dep = b.dependency("sdl", .{
        .target = target,
        .optimize = .ReleaseFast,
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

    const wf = b.addWriteFiles();
    const sdl_h = wf.add("sdl.h",
        \\#define SDL_MAIN_HANDLED 1
        \\#define SDL_MAIN_USE_CALLBACKS 1
        \\#include <SDL3/SDL.h>
        \\#include <SDL3/SDL_main.h>
        \\
    );
    const freetype_h = wf.add("freetype.h",
        \\#include <ft2build.h>
        \\#include <freetype/freetype.h>
        \\#include <freetype/ftglyph.h>
        \\#include <freetype/ftoutln.h>
        \\#include <freetype/ftmodapi.h>
        \\
    );

    const sdl_mod = utils.c_binding(b, strip_tool, target, .{
        .name = "sdl",
        .header = sdl_h,
        .include = b.path("vendor/sdl/include"),
        .prefix = "SDL_",
    });
    const freetype_mod = utils.c_binding(b, strip_tool, target, .{
        .name = "freetype",
        .header = freetype_h,
        .include = b.path("vendor/freetype/include"),
        .prefix = "FT_",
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
                .{ .name = "sdl",      .module = sdl_mod },
                .{ .name = "freetype", .module = freetype_mod },
                .{ .name = "harfbuzz", .module = harfbuzz_dep.module("harfbuzz") },
                .{ .name = "font",     .module = font_options },
            },
        }),
    });
    exe.root_module.linkLibrary(sdl_dep.artifact("SDL3"));
    exe.root_module.linkLibrary(freetype_dep.artifact("freetype"));
    exe.root_module.linkLibrary(harfbuzz_dep.artifact("harfbuzz"));
    if (target.result.os.tag == .windows) {
        const sdl_system_libs = [_][]const u8{
            "kernel32", "user32",   "gdi32",    "winmm",
            "imm32",    "ole32",    "oleaut32", "version",
            "uuid",     "advapi32", "setupapi", "shell32",
            "dinput8",
        };
        for (sdl_system_libs) |lib| exe.root_module.linkSystemLibrary(lib, .{});
    }

    b.installArtifact(exe);

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_exe_tests = b.addRunArtifact(exe_tests);
    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_exe_tests.step);
}
