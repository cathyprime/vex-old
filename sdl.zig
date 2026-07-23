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
    })
    .toolchainFile(b.path("tools/zig-toolchain.cmake"))
    .configure(&.{
        "cmake", "-S", source_dir, "-B", build_dir,
        "-DCMAKE_BUILD_TYPE=Release",
        "-DSDL_STATIC=ON",
        "-DSDL_SHARED=OFF",
        "-DSDL_TEST_LIBRARY=OFF",
    })
    .build(&.{ "cmake", "--build", build_dir, "--parallel" })
    .create(b, ci);

    return .{
        .lib = step.lazyPath(),
        .include = b.path(source_dir ++ "/include"),
    };
}
