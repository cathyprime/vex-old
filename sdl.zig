const std = @import("std");
const cmake = @import("tools/cmake.zig");

pub const Sdl = struct {
    lib: std.Build.LazyPath,
    include: std.Build.LazyPath,
};

const source_dir = "vendor/sdl";
const build_dir = ".cmake/sdl";

pub fn prepare(b: *std.Build, ci: bool) Sdl {
    const step = cmake.Cmake(.{
        .name = "cmake build SDL3",
        .build_dir = build_dir,
        .artifact = "libSDL3.a",
        .configure_argv = &.{
            "cmake", "-S", source_dir, "-B", build_dir,
            "-DCMAKE_C_COMPILER=zig;cc",
            "-DCMAKE_C_COMPILER_ID=Clang",
            "-DCMAKE_C_COMPILER_WORKS=ON",
            "-DCMAKE_BUILD_TYPE=Release",
            "-DSDL_STATIC=ON",
            "-DSDL_SHARED=OFF",
            "-DSDL_TEST_LIBRARY=OFF",
        },
        .build_argv = &.{ "cmake", "--build", build_dir, "--parallel" },
    }).create(b, ci);

    return .{
        .lib = step.lazyPath(),
        .include = b.path(source_dir ++ "/include"),
    };
}
