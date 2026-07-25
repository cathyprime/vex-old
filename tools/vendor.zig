const std = @import("std");

pub fn addVendorTool(b: *std.Build) void {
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
